#!/usr/bin/env bash
# CSMP 安装脚本（macOS 鼠须管 / Linux fcitx5-rime / ibus-rime）
# 用法：scripts/install.sh [目标目录]
# 不联网；会把目标目录里同名文件先备份到 csmp_backup_<时间>/
set -euo pipefail

SRC="$(cd "$(dirname "$0")/../rime" && pwd)"

if [[ $# -ge 1 ]]; then
  DEST="$1"
elif [[ "$(uname)" == "Darwin" ]]; then
  DEST="$HOME/Library/Rime"
elif [[ -d "$HOME/.local/share/fcitx5" ]] || command -v fcitx5 >/dev/null 2>&1; then
  DEST="$HOME/.local/share/fcitx5/rime"
elif [[ -d "$HOME/.config/ibus" ]] || command -v ibus >/dev/null 2>&1; then
  DEST="$HOME/.config/ibus/rime"
else
  echo "无法识别 Rime 前端，请手动指定目标目录：$0 <Rime用户目录>" >&2
  exit 1
fi

mkdir -p "$DEST"
BACKUP="$DEST/csmp_backup_$(date +%Y%m%d_%H%M%S)"

# 逐个复制，已存在且内容不同的文件先备份
( cd "$SRC" && find . -type f ! -name '.DS_Store' ) | while read -r f; do
  f="${f#./}"
  if [[ -f "$DEST/$f" ]] && ! cmp -s "$SRC/$f" "$DEST/$f"; then
    mkdir -p "$BACKUP/$(dirname "$f")"
    cp -p "$DEST/$f" "$BACKUP/$f"
  fi
  mkdir -p "$DEST/$(dirname "$f")"
  cp "$SRC/$f" "$DEST/$f"
done

echo "已安装到：$DEST"
[[ -d "$BACKUP" ]] && echo "原有同名文件已备份到：$BACKUP"

# 触发重新部署
if [[ "$(uname)" == "Darwin" ]]; then
  SQUIRREL="/Library/Input Methods/Squirrel.app/Contents/MacOS/Squirrel"
  if [[ -x "$SQUIRREL" ]]; then
    "$SQUIRREL" --reload && echo "已通知鼠须管重新部署（首次编译词库约需十几秒）。"
  else
    echo "未找到鼠须管，请先安装：https://rime.im"
  fi
elif command -v fcitx5-remote >/dev/null 2>&1 && [[ "$DEST" == *fcitx5* ]]; then
  fcitx5-remote -r && echo "已通知 fcitx5 重新加载。"
else
  echo "请在输入法菜单中点击「重新部署」。"
fi
