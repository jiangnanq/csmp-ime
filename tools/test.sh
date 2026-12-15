#!/usr/bin/env bash
# 在临时目录里编译 rime/ 并模拟输入，不影响已安装的输入法。
# 用法：tools/test.sh <方案> [--opt 选项]... <按键序列>...
#   例：tools/test.sh csmp nihao '`yhfy3:16'
# 需要 macOS + 鼠须管（借用它的 librime 和 rime_deployer）。
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SQ="/Library/Input Methods/Squirrel.app/Contents"
WORK="${CSMP_TEST_DIR:-${TMPDIR:-/tmp}/csmp-test}"
mkdir -p "$WORK"
if [[ ! -x "$WORK/rtest" || "$ROOT/tools/rtest.c" -nt "$WORK/rtest" ]]; then
  cc -I"$ROOT/tools/include" "$ROOT/tools/rtest.c" -o "$WORK/rtest" \
    "$SQ/Frameworks/librime.1.dylib" -Wl,-rpath,"$SQ/Frameworks"
fi
# 共享目录：只放各平台都会自带的基础文件，模拟最小环境
mkdir -p "$WORK/shared"
cp "$SQ/SharedSupport"/{default,key_bindings,punctuation,symbols}.yaml "$WORK/shared/"
# 用户目录：每次与 rime/ 同步（保留 build 以便增量编译）
rsync -a --delete --exclude build --exclude '*.userdb' --exclude user.yaml "$ROOT/rime/" "$WORK/user/"
"$SQ/MacOS/rime_deployer" --build "$WORK/user" "$WORK/shared" "$WORK/user/build" >/dev/null 2>&1
"$WORK/rtest" "$WORK/user" "$WORK/shared" "$@" 2>"$WORK/rtest.log"
grep -E "^E|lua" "$WORK/rtest.log" | grep -v "registering components" | cut -c1-300 || true
