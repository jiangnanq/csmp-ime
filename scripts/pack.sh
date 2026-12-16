#!/usr/bin/env bash
# 生成安装包到 dist/。用法：pack.sh [windows] [windows-full] [mobile]
# 不带参数打包 windows 和 mobile；windows-full 附带小狼毫安装程序（vendor/weasel/）
set -euo pipefail
exec python3 -I "$(cd "$(dirname "$0")/.." && pwd)/tools/pack.py" "$@"
