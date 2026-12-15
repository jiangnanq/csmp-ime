#!/usr/bin/env bash
# 生成 Windows 安装包和手机安装包到 dist/
set -euo pipefail
exec python3 -I "$(cd "$(dirname "$0")/.." && pwd)/tools/pack.py"
