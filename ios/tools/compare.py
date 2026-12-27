#!/usr/bin/env python3
"""把 iPhone 版引擎和电脑版（鼠须管的 librime + rime/ 配置）逐条对照。

用法：python3 ios/tools/compare.py [-v]
电脑版在单独的临时目录里编译运行（首次约一分钟），不影响已安装的输入法和学习记录。
"""
import os
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

IOS = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOT = os.path.dirname(IOS)
WORK = os.path.join(tempfile.gettempdir(), "csmp-ios-compare")
VERBOSE = "-v" in sys.argv


def parse(out):
    """-> [(首行, [候选...])]"""
    res = []
    for line in out.split("\n"):
        if re.match(r"\[\w+\] ", line):
            res.append((line, []))
        elif m := re.match(r"  \d+\. (.*)", line):
            res[-1][1].append(m[1].split("    // ")[0].replace("\u0332", ""))
    return res


def main():
    os.makedirs(WORK, exist_ok=True)
    groups, cur = [], None
    for line in open(os.path.join(IOS, "tools", "cases.txt"), encoding="utf-8"):
        line = line.strip()
        if m := re.match(r"\[(\w+)( trad)?\]$", line):
            cur = (m[1], bool(m[2]), [])
            groups.append(cur)
        elif line and line[0] != "#":
            cur[2].extend(line.split())
    cli = os.path.join(WORK, "cli")
    engine = os.path.join(IOS, "CSMPKeyboard", "Engine")
    src = [os.path.join(engine, f) for f in sorted(os.listdir(engine))]
    env = dict(os.environ, CSMP_TEST_DIR=os.path.join(WORK, "desktop"))
    test = os.path.join(ROOT, "tools", "test.sh")

    def run(cmd):
        r = subprocess.run(cmd, capture_output=True, text=True, env=env)
        if r.returncode:
            sys.exit(f"{cmd[0]} 失败：{r.stderr[-2000:]}{r.stdout[-2000:]}")
        return r.stdout

    with ThreadPoolExecutor() as pool:      # 编译本引擎和部署电脑版同时进行
        src.append(os.path.join(IOS, "tools", "cli", "main.swift"))
        rime = [os.path.join(d, f) for d, _, fs in os.walk(os.path.join(ROOT, "rime")) for f in fs]
        stamp = os.path.join(WORK, "deployed")
        newer = lambda out, deps: not os.path.exists(out) or os.path.getmtime(out) < max(map(os.path.getmtime, deps))
        a = pool.submit(run, ["swiftc", "-O", *src, "-o", cli]) if newer(cli, src) else None
        b = pool.submit(run, [test, "csmp", "a"]) if newer(stamp, rime + [test]) else None
        if a:
            a.result()
        if b:
            b.result()
            open(stamp, "w").close()
        # 部署只做一次，之后直接并行调用 rtest
        d = env["CSMP_TEST_DIR"]
        bad = 0
        jobs = []
        for i, (schema, trad, keys) in enumerate(groups):
            user = os.path.join(WORK, f"user{i}")
            subprocess.run(["rsync", "-a", "--delete", d + "/user/", user], check=True)
            jobs.append((schema, trad, keys,
                         pool.submit(run, [d + "/rtest", user, d + "/shared", schema]
                                     + (["--opt", "traditionalization"] if trad else []) + keys),
                         pool.submit(run, [cli, os.path.join(IOS, "CSMPKeyboard", "Data"), schema]
                                     + (["--trad"] if trad else []) + keys)))
        for schema, trad, keys, x, y in jobs:
            want, got = parse(x.result()), parse(y.result())
            assert len(want) == len(got) == len(keys)
            first = same = 0
            for k, (_, w), (_, g) in zip(keys, want, got):
                exact = k.startswith("`")           # 经文：整页一致；普通拼音：首选一致
                ok = w == g if exact else w[:1] == g[:1]
                first += ok
                same += w == g
                if not ok or VERBOSE and w != g:
                    print(f"  {'不同' if not ok else '次序'} {k}\n    电脑 {' | '.join(t[:24] for t in w)}\n    手机 {' | '.join(t[:24] for t in g)}")
                bad += exact and not ok
            print(f"[{schema}{' 繁体' if trad else ''}] {len(keys)} 条，首选（经文为整页）一致 {first}，整页完全一致 {same}")
    sys.exit(1 if bad else 0)


main()
