#!/usr/bin/env python3
"""把 eBible.org 的 VPL SQL 导出（如 cmn-cu89s_vpl.sql）转换为 CSMP 使用的经文数据。

用 .sql 而不是 .txt：只有 .sql 记录了合并经节的起止（如创世记 24:29-30 在和合本中是一节）。

输出格式（UTF-8，每行一条）：卷序号<Tab>章<Tab>起始节<Tab>结束节<Tab>经文
  - 卷序号 1-66，按新教正典顺序
  - 删除经文中的半角空格（诗歌分行留下的），保留全角空格与 [ ]，由输入法按设置处理
用法：python3 tools/build_bible.py cmn-cu89s_vpl.sql rime/bible/cuv_s.txt
"""
import re
import sys

ORDER = ("GEN EXO LEV NUM DEU JOS JDG RUT 1SA 2SA 1KI 2KI 1CH 2CH EZR NEH EST JOB "
         "PSA PRO ECC SNG ISA JER LAM EZK DAN HOS JOL AMO OBA JON MIC NAM HAB ZEP "
         "HAG ZEC MAL MAT MRK LUK JHN ACT ROM 1CO 2CO GAL EPH PHP COL 1TH 2TH 1TI "
         "2TI TIT PHM HEB JAS 1PE 2PE 1JN 2JN 3JN JUD REV").split()
INDEX = {code: i + 1 for i, code in enumerate(ORDER)}
# 源数据中的个别错误
FIXES = [
    ("ⶍ", "墩"),          # 赛 6:13「树墩子」、44:19「木墩子」的乱码
    ("......", "……"),     # 出 32:32
]
LINE = re.compile(r'^INSERT INTO \S+ VALUES \("[^"]*","[^"]*","(\w{3})","(\d+)","(\d+)","(\d+)","(.*)"\);\s*$')


def main(src, dst):
    seen = set()
    rows = []
    with open(src, encoding="utf-8-sig") as f:
        for n, line in enumerate(f, 1):
            if not line.startswith("INSERT"):
                continue
            m = LINE.match(line.rstrip("\r\n"))
            if not m:
                sys.exit(f"第 {n} 行格式无法识别：{line[:60]}")
            code, ch, vs, ve, text = m.groups()
            if code not in INDEX:
                sys.exit(f"第 {n} 行未知书卷代码：{code}")
            text = text.replace(" ", "").strip()
            for a, b in FIXES:
                text = text.replace(a, b)
            text = text.lstrip("-")                   # 徒 24:6 开头多余的 -
            key = (INDEX[code], int(ch), int(vs), int(ve))
            if key in seen:
                sys.exit(f"第 {n} 行重复经节：{code} {ch}:{vs}")
            seen.add(key)
            rows.append((*key, text))
    rows.sort()
    with open(dst, "w", encoding="utf-8", newline="\n") as f:
        for b, c, v, e, t in rows:
            f.write(f"{b}\t{c}\t{v}\t{e}\t{t}\n")
    books = len({r[0] for r in rows})
    merged = sum(1 for r in rows if r[3] != r[2])
    print(f"{dst}: {books} 卷，{len(rows)} 条（其中 {merged} 条为合并经节）")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
