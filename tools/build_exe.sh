#!/usr/bin/env bash
# 生成 Windows 安装程序 dist/CSMP-Setup-<版本>-<日期>.exe（含小狼毫）
# 需要：makensis（brew install makensis）、vendor/weasel/weasel-*-installer.exe
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(grep -m1 -oE '^## [0-9]+\.[0-9]+(\.[0-9]+)?' "$ROOT/CHANGELOG.md" | cut -c4-)"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+$ ]] && VERSION="$VERSION.0"
WEASEL="$(ls "$ROOT"/vendor/weasel/weasel-*-installer.exe 2>/dev/null | sort | tail -1 || true)"
[ -n "$WEASEL" ] || { echo "找不到 vendor/weasel/weasel-*-installer.exe，请先从 https://github.com/rime/weasel/releases 下载" >&2; exit 1; }
mkdir -p "$ROOT/dist"
OUT="$ROOT/dist/CSMP-Setup-$VERSION-$(date +%Y%m%d).exe"
makensis -V2 -INPUTCHARSET UTF8 \
  -DVERSION="$VERSION" -DRIME_DIR="$ROOT/rime" -DWEASEL_INSTALLER="$WEASEL" -DOUTFILE="$OUT" \
  "$ROOT/installer/csmp.nsi"
ls -lh "$OUT"
