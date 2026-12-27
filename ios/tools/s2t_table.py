"""build_s2t.sh 的辅助脚本：collect 收集待转换文本；table 由转换结果推出精简的简繁表。"""
import glob
import sys


def collect(rime, out):
    words = set()
    for f in glob.glob(rime + "/cn_dicts/*.dict.yaml") + [rime + "/csmp_bible.dict.yaml"]:
        body = False
        for line in open(f, encoding="utf-8"):
            if not body:
                body = line.startswith("...")
            elif line[0] != "#" and "\t" in line:
                words.add(line.split("\t")[0])
    verses = [l.rstrip("\n").split("\t")[4] for l in open(rime + "/bible/cuv_s.txt", encoding="utf-8")]
    words |= set("".join(words)) | set("".join(verses))
    with open(out, "w", encoding="utf-8") as f:
        f.write("\n".join(sorted(words) + verses) + "\n")


def convert(s, table, maxlen):
    out, i, n = [], 0, len(s)
    while i < n:
        for k in range(min(maxlen, n - i), 0, -1):
            t = table.get(s[i:i + k])
            if t is not None or k == 1:
                out.append(t if t is not None else s[i])
                i += k
                break
    return "".join(out)


def fix(s, t, tab, maxlen):
    """在第一处不同的字附近找最短的片段加进表里，直到整句一致。"""
    if len(s) != len(t):
        return
    for _ in range(8):
        r = convert(s, tab, maxlen)
        d = next((i for i in range(len(s)) if r[i] != t[i]), None)
        if d is None:
            return
        best = None
        for k in range(2, 6):
            for i in range(max(0, d - k + 1), min(d, len(s) - k) + 1):
                key = s[i:i + k]
                if key in tab:
                    continue
                trial = convert(s, {**tab, key: t[i:i + k]}, max(maxlen, k))
                n = next((j for j in range(len(s)) if trial[j] != t[j]), len(s))
                if n > d and (best is None or n > best[0]):
                    best = (n, key, t[i:i + k])
            if best:
                break
        if not best:
            return
        tab[best[1]] = best[2]


def table(fin, fout, out):
    a = open(fin, encoding="utf-8").read().split("\n")
    b = open(fout, encoding="utf-8").read().split("\n")
    pairs = sorted(set(zip(a, b)), key=lambda p: (len(p[0]), p[0]))
    tab, maxlen, pending = {}, 1, []
    for s, t in pairs:
        if s and convert(s, tab, maxlen) != t:
            if len(s) > 12:            # 整节经文：补出词库里没有的词组
                pending.append((s, t))
                continue
            tab[s] = t
            maxlen = max(maxlen, len(s))
    bad = 0
    for s, t in pending:
        fix(s, t, tab, maxlen)
    for s, t in pending:
        if convert(s, tab, maxlen) != t:
            bad += 1
            print("仍与电脑版不同：", s)
    print(f"按经文补充 {len(pending)} 处，剩余不同 {bad} 处")
    with open(out, "w", encoding="utf-8") as f:
        for s in sorted(tab, key=lambda w: (len(w), w)):
            f.write(f"{s}\t{tab[s]}\n")
    print(f"{out}: {len(tab)} 条，最长 {maxlen} 字")


{"collect": collect, "table": table}[sys.argv[1]](*sys.argv[2:])
