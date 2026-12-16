#!/bin/bash
# 圣经中文输入法（CSMP）· macOS 一键安装
# 用法：在「终端」里运行
#   curl -fsSL https://jiangnanq.github.io/csmp-ime/install.sh | bash
# 会从 GitHub 下载最新的安装包并安装（需要输入开机密码）。
set -euo pipefail

REPO="jiangnanq/csmp-ime"
FALLBACK="https://github.com/$REPO/releases/download/v1.2.1/CSMP-Mac-1.2.1-20261216.pkg"

if [[ "$(uname)" != "Darwin" ]]; then
  echo "这个脚本只用于 macOS。Windows 请到 https://jiangnanq.github.io/csmp-ime/ 下载 .exe。" >&2
  exit 1
fi

echo "== 圣经中文输入法 · macOS 安装 =="

# 找最新版本的 .pkg 下载地址
URL="$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" 2>/dev/null \
  | grep -o '"browser_download_url": *"[^"]*\.pkg"' | head -1 | sed -E 's/.*"(https[^"]*)"/\1/' || true)"
[[ -n "$URL" ]] || URL="$FALLBACK"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
PKG="$TMP/$(basename "$URL")"

echo "正在下载：$(basename "$URL")"
curl -fL --progress-bar -o "$PKG" "$URL"

# 鼠须管是不是已经装了（决定装完要不要注销）
had_squirrel=0
[[ -d "/Library/Input Methods/Squirrel.app" ]] && had_squirrel=1

echo ""
echo "正在安装，请输入开机密码（输入时屏幕上不显示，输完按回车）："
sudo /usr/sbin/installer -pkg "$PKG" -target /

echo ""
echo "安装完成！"
if [[ $had_squirrel -eq 0 ]]; then
  echo "  · 这是第一次安装鼠须管，请先「注销」再登录（苹果菜单 → 退出登录）。"
  echo "  · 登录后到「系统设置 → 键盘 → 输入法」确认已添加「鼠须管」。"
fi
echo "  · 在菜单栏切换到「鼠须管」就可以打字了，默认全拼。"
echo "  · 按两下 \` 引用经文（如 \`\`yfs3:1），按一下 \` 搜索经文，按 ~ 打开设置菜单。"
