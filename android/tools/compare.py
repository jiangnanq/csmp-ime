#!/usr/bin/env python3
"""把安卓版引擎和 iPhone 版引擎逐条对照（用例在 ios/tools/cases.txt，输出要求完全相同）。

用法：python3 android/tools/compare.py
"""
import os
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

ANDROID = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IOS = os.path.join(os.path.dirname(ANDROID), "ios")
DATA = os.path.join(IOS, "CSMPKeyboard", "Data")
CLI = os.path.expanduser("~/Library/Caches/csmp-android/cli/install/cli/bin/cli")
EXTRA = ("``jud5-7 ``yhfy3.16 ``shi119 ``yhfy3:16-18 ``1 ``zzz3 `yesujidu `aaa `shenai `mushi "
         "rq' zhe'ge ni'hao zhonghuarenmin zhonghuarenmingong wmdtf qqqq vvv xianzaishijian "
         "womenzaitianshangdefu nimenyaoqudeshengling jj shsh zhch").split()


def run(cmd):
    return subprocess.run(cmd, capture_output=True, text=True, check=True).stdout


def main():
    groups = []
    for line in open(os.path.join(IOS, "tools", "cases.txt"), encoding="utf-8"):
        line = line.strip()
        if m := re.match(r"\[(\w+)( trad)?\]$", line):
            groups.append(([m[1]] + (["--trad"] if m[2] else []), []))
        elif line and line[0] != "#":
            groups[-1][1].extend(line.split())
    groups[0][1].extend(EXTRA)
    engine = os.path.join(IOS, "CSMPKeyboard", "Engine")
    bad = total = 0
    with tempfile.TemporaryDirectory() as tmp, ThreadPoolExecutor() as pool:
        swift = os.path.join(tmp, "swift-cli")
        a = pool.submit(run, ["swiftc", "-O", *[os.path.join(engine, f) for f in sorted(os.listdir(engine)) if f.endswith(".swift")],
                              os.path.join(IOS, "tools", "cli", "main.swift"), "-o", swift])
        b = pool.submit(run, [os.path.join(ANDROID, "gradlew"), "-q", "-p", ANDROID, ":cli:installDist"])
        a.result(), b.result()
        jobs = [(keys, pool.submit(run, [swift, DATA, *opt, *keys]), pool.submit(run, [CLI, DATA, *opt, *keys])) for opt, keys in groups]
        for keys, x, y in jobs:
            want, got = (re.split(r"\n(?=\[)", j.result().strip()) for j in (x, y))
            assert len(want) == len(got) == len(keys)
            total += len(keys)
            for w, g in zip(want, got):
                if w != g:
                    bad += 1
                    print(f"不同\n--- iPhone\n{w}\n--- 安卓\n{g}")
    print(f"{total} 条，{total - bad} 条完全一致")
    sys.exit(bad > 0)


main()
