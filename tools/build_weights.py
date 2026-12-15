#!/usr/bin/env python3
"""把经文引用权重（verse_weights.json）转成输入法读取的 rime/bible/verse_weights.txt

用法：python3 -I tools/build_weights.py [verse_weights.json] [rime/bible/verse_weights.txt]
JSON 格式：{"verses": [{"b": 书卷1-66, "c": 章, "v": 节, "w": 引用次数}, ...]}
输出每行：书卷<TAB>章<TAB>节<TAB>权重，按权重从高到低。
"""
import json, os, sys

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = sys.argv[1] if len(sys.argv) > 1 else os.path.join(root, "verse_weights.json")
dst = sys.argv[2] if len(sys.argv) > 2 else os.path.join(root, "rime", "bible", "verse_weights.txt")

with open(src, encoding="utf-8") as f:
    data = json.load(f)
rows = {}
for x in data["verses"]:
    b, c, v, w = int(x["b"]), int(x["c"]), int(x["v"]), int(x["w"])
    if 1 <= b <= 66 and w > 0:
        rows[(b, c, v)] = rows.get((b, c, v), 0) + w
with open(dst, "w", encoding="utf-8", newline="\n") as f:
    f.write("# 经文引用权重：%s（%s）\n" % (data.get("source", ""), data.get("generated", "")))
    for (b, c, v), w in sorted(rows.items(), key=lambda kv: (-kv[1], kv[0])):
        f.write("%d\t%d\t%d\t%d\n" % (b, c, v, w))
print("%d 节 -> %s" % (len(rows), dst))
