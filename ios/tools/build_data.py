#!/usr/bin/env python3
"""把电脑版的词库和经文编译成 iPhone 键盘用的数据文件（只读取 rime/，不修改）。

输出到 ios/CSMPKeyboard/Data/：
  main.lex      主词库（csmp.dict.yaml 的全部 import_tables）
  bible.lex     经文关键字词典（csmp_bible.dict.yaml）
  bible.dat     和合本经文、逐字读音、引用权重
  spelling.txt  各拼音方案的拼写表（由 csmp_spelling.yaml 的规则展开）
  s2t.txt       简繁转换表（来自 ios/tools/s2t.txt）
  symbols.txt   符号表

键盘扩展的内存上限很低，所以 .lex / .dat 都是可以直接 mmap 的定长数组，不需要解析。

用法：python3 ios/tools/build_data.py [main|bible|rest]...   不带参数时三部分并行生成
"""
import array
import math
import os
import re
import shutil
import struct
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
RIME = os.path.join(ROOT, "rime")
OUT = os.path.join(ROOT, "ios", "CSMPKeyboard", "Data")
TABLES = ["csmp_custom", "cn_dicts/8105", "cn_dicts/base", "cn_dicts/ext", "cn_dicts/tencent", "cn_dicts/others"]
MIN_READING = 0.05      # 与 Rime 相同：占比不到 5% 的读音不用来给无拼音的词注音
MAX_COMBOS = 4


def rows(name):
    body = False
    with open(os.path.join(RIME, name + ".dict.yaml"), encoding="utf-8") as f:
        for line in f:
            if not body:
                body = line.startswith("...")
                continue
            if line[0] == "#" or line == "\n":
                continue
            p = line.rstrip("\n").split("\t")
            code, weight = "", 0.0
            for x in p[1:]:
                if re.fullmatch(r"[0-9.]+", x):
                    weight = float(x)
                elif x:
                    code = x
            yield p[0], code, weight


def syllables():
    """全部音节（两个词典共用编号；0 保留给未知读音）。"""
    s = set()
    for t in TABLES + ["csmp_bible"]:
        if t.endswith("tencent"):
            continue
        for _, code, _ in rows(t):
            s.update(code.split())
    return ["?"] + sorted(s)


def write_sections(path, sections):
    """文件头：魔数、段数、每段 (偏移, 字节数)；各段 8 字节对齐。小端。"""
    blobs = [s.tobytes() if isinstance(s, array.array) else s for s in sections]
    off = 8 + 16 * len(blobs)
    head = [struct.pack("<4sI", b"CSMP", len(blobs))]
    body = []
    for b in blobs:
        off = (off + 7) & ~7
        head.append(struct.pack("<QQ", off, len(b)))
        body.append((off, b))
        off += len(b)
    with open(path + ".tmp", "wb") as f:
        f.write(b"".join(head))
        for o, b in body:
            f.write(b"\0" * (o - f.tell()))
            f.write(b)
    os.replace(path + ".tmp", path)
    print(f"{os.path.basename(path)}: {os.path.getsize(path) / 1e6:.1f} MB")


def load_entries(tables, sid):
    """-> { (音节编号...): {词: 权重} }，同词同音取较大的权重（Rime 会两条都留、显示时去重）。"""
    trie, pending, readings = {}, [], {}
    for t in tables:
        for word, code, w in rows(t):
            if not code:
                pending.append((word, w))
                continue
            key = tuple(sid[x] for x in code.split())
            d = trie.setdefault(key, {})
            if word not in d:
                readings.setdefault(word, []).append((w, key))
            d[word] = max(w, d.get(word, w))
    for word, rs in readings.items():
        if len(rs) > 1:
            total = sum(w for w, _ in rs)
            rs.sort(key=lambda r: -r[0])
            readings[word] = [r for r in rs if r[0] >= total * MIN_READING] or rs[:1]
    # 腾讯词库没有拼音：从左到右取最长的已知词拼出读音，多音字给出几种组合
    skipped = 0
    for word, w in pending:
        combos, i, n = [()], 0, len(word)
        while i < n:
            for k in range(min(8, n - i), 0, -1):
                rs = readings.get(word[i:i + k]) if k < n or i else readings.get(word)
                if rs:
                    combos = [c + r[1] for c in combos for r in rs][:MAX_COMBOS]
                    i += k
                    break
            else:
                combos = []
                break
        if not combos:
            skipped += 1
        for key in combos:
            trie.setdefault(key, {}).setdefault(word, w)
    if skipped:
        print(f"  {skipped} 个词含没有读音的字，略过")
    return trie


def build_lex(name, tables, sid):
    trie = load_entries(tables, sid)
    # 按层展开成前缀树：同一父节点的子节点连续存放，按音节编号升序
    codes = set(trie)
    for key in trie:
        for k in range(len(key) - 1, 0, -1):
            if key[:k] in codes:
                break
            codes.add(key[:k])
    order = sorted(codes, key=lambda c: (len(c), c))
    index = {c: i + 1 for i, c in enumerate(order)}
    n = len(order) + 1
    syl = array.array("H", [0]) * n
    count = array.array("I", [0]) * (n + 1)
    for c, i in index.items():
        syl[i] = c[-1]
        count[index[c[:-1]] if len(c) > 1 else 0] += 1
    child = array.array("I", [0]) * (n + 1)
    pos = 1
    for i in range(n):
        child[i] = pos
        pos += count[i]
    child[n] = pos
    entry = array.array("I", [0]) * (n + 1)
    text_off, weight, text = array.array("I"), array.array("h"), []
    off = 0
    for i, c in enumerate(order, 1):
        entry[i] = len(weight)
        for word, w in sorted(trie.get(c, {}).items(), key=lambda x: -x[1]):
            u = word.encode("utf-16-le")
            text_off.append(off)
            weight.append(max(-32000, round(math.log(w) * 1000)) if w > 0 else -32000)
            text.append(u)
            off += len(u) // 2
    entry[n] = len(weight)
    text_off.append(off)
    write_sections(os.path.join(OUT, name + ".lex"), [syl, child, entry, text_off, weight, b"".join(text)])
    print(f"  {n} 个节点，{len(weight)} 个词条")


def build_bible(sid):
    punct = re.compile(r"[^㐀-鿿]")
    weights = {}
    with open(os.path.join(RIME, "bible", "verse_weights.txt"), encoding="utf-8") as f:
        for line in f:
            if line[0] != "#":
                b, c, v, n = map(int, line.split()[:4])
                weights[b, c, v] = n
    head, wt = array.array("B"), array.array("H")
    toff, hoff, text, han, syl = array.array("I"), array.array("I"), [], [], array.array("H")
    off = 0
    with open(os.path.join(RIME, "bible", "cuv_s.txt"), encoding="utf-8") as f, \
         open(os.path.join(RIME, "bible", "cuv_s_pinyin.txt"), encoding="utf-8") as g:
        for line, py in zip(f, g, strict=True):
            b, c, v1, v2, t = line.rstrip("\n").split("\t", 4)
            b, c, v1, v2 = int(b), int(c), int(v1), int(v2)
            h, ss = punct.sub("", t), py.split()
            assert len(h) == len(ss), (b, c, v1, len(h), len(ss))
            head.extend((b, c, v1, v2))
            wt.append(min(65535, max((weights.get((b, c, v), 0) for v in range(v1, v2 + 1)), default=0)))
            toff.append(off)
            text.append(t)
            off += len(t)
            hoff.append(len(syl))
            han.append(h)
            syl.extend(sid.get(x, 0) for x in ss)
    toff.append(off)
    hoff.append(len(syl))
    enc = lambda parts: "".join(parts).encode("utf-16-le")
    write_sections(os.path.join(OUT, "bible.dat"), [head, wt, toff, hoff, enc(text), enc(han), syl])


# ---------------------------------------------------------------- 拼写运算（同 Rime 的 algebra）
def load_presets():
    presets, cur, in_algebra = {}, None, False
    with open(os.path.join(RIME, "csmp_spelling.yaml"), encoding="utf-8") as f:
        for line in f:
            if m := re.match(r"(\w+):\s*$", line):
                cur, in_algebra = {"alphabet": "", "algebra": []}, False
                presets[m[1]] = cur
            elif m := re.match(r"  alphabet:\s*(\S+)", line):
                cur["alphabet"] = m[1]
            elif re.match(r"  algebra:", line):
                in_algebra = True
            elif in_algebra and (m := re.match(r"    - (\S+)", line)):
                cur["algebra"].append(m[1])
    return presets


def apply_algebra(script, rules):
    """script: { 拼写: { 音节: (类型, 可信度) } }；类型 0 正常、2 简拼。"""
    def merge(dst, key, syls, typ=0, cred=0.0):
        d = dst.setdefault(key, {})
        for s, (t, c) in syls.items():
            t, c = max(t, typ), c + cred
            if s in d:
                t, c = min(t, d[s][0]), max(c, d[s][1])
            d[s] = (t, c)

    for rule in rules:
        op, a, b = (rule.split("/") + ["", ""])[:3]
        rep = re.sub(r"\$(\d)", r"\\g<\1>", b)
        out = {}
        for key, syls in script.items():
            if op == "xlit":
                new = key.translate(str.maketrans(a, b))
            elif op == "erase":
                new = "" if re.fullmatch(a, key) else key
            else:
                new = re.sub(a, rep, key)
            if new == key:
                merge(out, key, syls)
                continue
            if op in ("derive", "abbrev"):
                merge(out, key, syls)
            if new:
                merge(out, new, syls, *((2, math.log(0.5)) if op == "abbrev" else ()))
        script = out
    return script


def build_rest(syls, sid):
    with open(os.path.join(OUT, "spelling.txt"), "w", encoding="utf-8") as f:
        f.write("S\t" + " ".join(syls) + "\n")
        for name, p in load_presets().items():
            if name == "custom":
                continue
            script = apply_algebra({s: {s: (0, 0.0)} for s in syls[1:]}, p["algebra"])
            f.write(f"P\t{name}\t{p['alphabet']}\n")
            for key in sorted(script):
                f.write(key + "\t" + ",".join(f"{sid[s]}:{t}:{c:.3f}" for s, (t, c) in sorted(script[key].items())) + "\n")
    shutil.copy(os.path.join(HERE, "s2t.txt"), OUT)
    shutil.copy(os.path.join(HERE, "symbols.txt"), OUT)
    print("spelling.txt, s2t.txt, symbols.txt")


def main():
    parts = sys.argv[1:]
    os.makedirs(OUT, exist_ok=True)
    if not parts:
        jobs = [subprocess.Popen([sys.executable, "-I", os.path.abspath(__file__), p]) for p in ("main", "bible", "rest")]
        sys.exit(max(j.wait() for j in jobs))
    syls = syllables()
    sid = {s: i for i, s in enumerate(syls)}
    if "main" in parts:
        build_lex("main", TABLES, sid)
    if "bible" in parts:
        build_lex("bible", ["csmp_bible"], sid)
        build_bible(sid)
    if "rest" in parts:
        build_rest(syls, sid)


if __name__ == "__main__":
    main()
