#!/usr/bin/env python3
"""生成经文关键字搜索用的词典 rime/csmp_bible.dict.yaml。

做法：
  1. 取雾凇拼音（rime/cn_dicts 里带拼音的词库）中所有在和合本里出现过的字词，
     以其在经文中的出现次数作为权重；
  2. 再补充经文中出现至少 NGRAM_MIN_COUNT 次的 2-4 字片段（如“牧者”“我的牧者”），
     读音由单字常用读音组合（多音字列出各种组合）。
这样关键字拼音会优先转换成圣经里的说法，
例如 shenjiushiai → 神就是爱（而不是通用词库的“深究是爱”）。

同时生成 rime/bible/cuv_s_pinyin.txt：与 cuv_s.txt 逐行对应，是每节经文中每个汉字的读音
（按词切分后取词的读音，多音字较准确），供输入法按拼音搜索经文，避免同音字转换错误造成漏检。

用法：python3 tools/build_bible_dict.py   （在项目根目录运行，离线）
"""
import os
import re
from collections import defaultdict

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RIME = os.path.join(ROOT, "rime")
SOURCES = ["8105", "base", "ext"]          # tencent 词库没有拼音，不用
MAX_LEN = 8
NGRAM_LENS = (2, 3, 4)
NGRAM_MIN_COUNT = 2
MAX_COMBOS = 4          # 多音字组合上限


def read_dict(name):
    path = os.path.join(RIME, "cn_dicts", name + ".dict.yaml")
    body = False
    with open(path, encoding="utf-8") as f:
        for line in f:
            if not body:
                body = line.startswith("...")
                continue
            if line.startswith("#") or "\t" not in line:
                continue
            parts = line.rstrip("\n").split("\t")
            if len(parts) < 2:
                continue
            word, code = parts[0], parts[1]
            weight = int(parts[2]) if len(parts) > 2 and parts[2].isdigit() else 0
            if 1 <= len(word) <= MAX_LEN and re.fullmatch(r"[a-z ]+", code):
                yield word, code, weight


def main():
    # 经文：去掉全角空格和 [ ]，按标点切成片段
    text = []
    with open(os.path.join(RIME, "bible", "cuv_s.txt"), encoding="utf-8") as f:
        for line in f:
            t = line.rstrip("\n").split("\t", 4)[4]
            text.append(t.replace("　", "").replace("[", "").replace("]", ""))
    pieces = re.split(r"[^㐀-鿿\U00020000-\U0003134f]+", "\n".join(text))

    readings = defaultdict(list)                # word -> [(code, weight)]
    for name in SOURCES:
        for word, code, weight in read_dict(name):
            readings[word].append((code, weight))

    readings_orig = {w: list(rs) for w, rs in readings.items()}

    counts = defaultdict(int)
    for p in pieces:
        n = len(p)
        for i in range(n):
            for L in range(1, min(MAX_LEN, n - i) + 1):
                w = p[i:i + L]
                if w in readings:
                    counts[w] += 1

    # 单字读音（按雾凇字表权重，去掉权重不到最常用读音 5% 的冷僻读音）
    char_readings = {}
    for ch, rs in readings.items():
        if len(ch) != 1:
            continue
        top = max(w for _, w in rs) or 1
        char_readings[ch] = [c for c, w in sorted(rs, key=lambda x: -x[1]) if w >= top * 0.05] or [rs[0][0]]

    from itertools import product
    ngram_counts = defaultdict(int)
    for p in pieces:
        for L in NGRAM_LENS:
            for i in range(len(p) - L + 1):
                ngram_counts[p[i:i + L]] += 1
    extra = 0
    for g, c in ngram_counts.items():
        if c < NGRAM_MIN_COUNT or g in readings:
            continue
        options = [char_readings.get(ch) for ch in g]
        if not all(options):
            continue
        codes = [" ".join(x) for x in product(*options)][:MAX_COMBOS]
        readings[g] = [(code, 1) for code in codes]
        counts[g] = c
        extra += 1

    out = os.path.join(RIME, "csmp_bible.dict.yaml")
    rows = 0
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write("# Rime dictionary\n# encoding: utf-8\n#\n"
                "# 经文关键字搜索专用词典，由 tools/build_bible_dict.py 生成，请勿手改。\n"
                "# 字词与读音取自雾凇拼音（GPL-3.0），权重为在和合本中的出现次数。\n\n"
                "---\nname: csmp_bible\nversion: \"1.0\"\nsort: by_weight\n...\n\n")
        for word in sorted(counts, key=lambda w: (-counts[w], w)):
            rs = readings[word]
            total = sum(max(w, 1) for _, w in rs)
            seen = set()
            for code, w in rs:
                if code in seen:
                    continue
                seen.add(code)
                weight = max(1, round(counts[word] * max(w, 1) / total))
                f.write(f"{word}\t{code}\t{weight}\n")
                rows += 1
    print(f"{out}: {len(counts)} 个字词（其中经文片段 {extra} 个），{rows} 条读音")

    write_pinyin(readings_orig, char_readings)


def write_pinyin(readings, char_readings):
    """为每节经文标注读音：动态规划，切分成尽量少的词，同样词数时取总权重高者。"""
    best = {}
    for word, rs in readings.items():
        code, w = max(rs, key=lambda x: x[1])
        best[word] = (code.split(), w)
    out = os.path.join(RIME, "bible", "cuv_s_pinyin.txt")
    han = re.compile(r"[\u3400-\u9fff\U00020000-\U0003134f]")
    with open(os.path.join(RIME, "bible", "cuv_s.txt"), encoding="utf-8") as f, \
         open(out, "w", encoding="utf-8", newline="\n") as g:
        for line in f:
            t = line.rstrip("\n").split("\t", 4)[4]
            syls = []
            for piece in re.findall(r"[\u3400-\u9fff\U00020000-\U0003134f]+", t):
                syls.extend(segment(piece, best, char_readings))
            g.write(" ".join(syls) + "\n")
    print(f"{out}: 已标注读音")


def segment(piece, best, char_readings):
    n = len(piece)
    INF = (10 ** 9, 0)
    dp = [INF] * (n + 1)          # (词数, -权重)
    back = [None] * (n + 1)
    dp[0] = (0, 0)
    for i in range(n):
        if dp[i] == INF:
            continue
        for L in range(1, min(MAX_LEN, n - i) + 1):
            w = piece[i:i + L]
            if w in best:
                syls, weight = best[w]
                if len(syls) != L:
                    continue
                cand = (dp[i][0] + 1, dp[i][1] - weight)
            elif L == 1:
                syls = [char_readings.get(w, ["?"])[0]]
                cand = (dp[i][0] + 1, dp[i][1])
            else:
                continue
            if cand < dp[i + L]:
                dp[i + L] = cand
                back[i + L] = (i, syls)
    out, j = [], n
    while j > 0:
        i, syls = back[j]
        out[:0] = syls
        j = i
    return out


if __name__ == "__main__":
    main()
