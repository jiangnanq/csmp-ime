#!/usr/bin/env bash
# 生成 macOS 安装包 dist/CSMP-Mac-<版本>-<日期>.pkg（含鼠须管）
# 需要：vendor/squirrel/Squirrel-*.pkg（https://github.com/rime/squirrel/releases）
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(grep -m1 -oE '^## [0-9]+\.[0-9]+(\.[0-9]+)?' "$ROOT/CHANGELOG.md" | cut -c4-)"
SQ="$(ls "$ROOT"/vendor/squirrel/Squirrel-*.pkg 2>/dev/null | sort -V | tail -1 || true)"
[ -n "$SQ" ] || { echo "找不到 vendor/squirrel/Squirrel-*.pkg，请先从 https://github.com/rime/squirrel/releases 下载" >&2; exit 1; }
SQ_NAME="$(basename "$SQ")"
SQ_VER="$(echo "$SQ_NAME" | sed -E 's/^Squirrel-(.*)\.pkg$/\1/')"

WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
# CSMP 组件：配置和安装脚本放到 /Library/Application Support/CSMP，postinstall 再装进用户目录
mkdir -p "$WORK/root/rime" "$WORK/root/scripts" "$WORK/pkgs" "$WORK/res"
rsync -a --exclude .DS_Store --exclude build --exclude weasel.custom.yaml "$ROOT/rime/" "$WORK/root/rime/"
cp "$ROOT/scripts/install.sh" "$WORK/root/scripts/"
pkgbuild --quiet --root "$WORK/root" --install-location "/Library/Application Support/CSMP" \
  --scripts "$ROOT/installer/macos/scripts" --identifier org.csmp.ime --version "$VERSION" \
  "$WORK/pkgs/csmp.pkg"
cp "$SQ" "$WORK/pkgs/$SQ_NAME"

subst() { sed -e "s/__VERSION__/$VERSION/g" -e "s/__SQUIRREL_VERSION__/$SQ_VER/g" -e "s/__SQUIRREL_PKG__/$SQ_NAME/g" "$1" > "$2"; }
subst "$ROOT/installer/macos/Distribution.xml" "$WORK/Distribution.xml"
for f in welcome.html conclusion.html; do subst "$ROOT/installer/macos/resources/$f" "$WORK/res/$f"; done

mkdir -p "$ROOT/dist"
OUT="$ROOT/dist/CSMP-Mac-$VERSION-$(date +%Y%m%d).pkg"
productbuild --quiet --distribution "$WORK/Distribution.xml" --resources "$WORK/res" \
  --package-path "$WORK/pkgs" "$OUT"
ls -lh "$OUT"
