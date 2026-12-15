#!/usr/bin/env python3
"""打包 CSMP：生成 Windows 安装包和手机安装包（zip，带中文说明）。
用法：python3 tools/pack.py   （输出到 dist/）
"""
import datetime
import os
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RIME = os.path.join(ROOT, "rime")
DIST = os.path.join(ROOT, "dist")
DATE = datetime.date.today().strftime("%Y%m%d")
SKIP_DIRS = {"build"}
SKIP_FILES = {".DS_Store"}

WIN_README = """CSMP 中文输入法 · Windows 安装说明
====================================

一、先安装小狼毫（Weasel）
    到 https://rime.im 下载「小狼毫」并安装（0.15 或更新版本）。
    已经装过可跳过。

二、安装 CSMP
    1. 把本压缩包完整解压（不要在压缩软件里直接运行）。
    2. 双击 install.bat。
    3. 等窗口提示「部署完成」，按任意键关闭。首次部署要一两分钟。

    你原来的小狼毫配置里如有同名文件，会先备份到
    %APPDATA%\\Rime\\csmp_backup_<时间>\\ 文件夹。

三、使用
    · 按 Ctrl+` 或 F4 选择「CSMP双拼」或「CSMP全拼」。
    · 引用经文：连按两下 ` 键（数字 1 左边），再输入书卷和章节
        ``yhfy3:16        约翰福音 3:16
        ``yfs3:1          书卷不必打全，以弗所书 3:1
    · 搜索经文：先按 ` 键（数字 1 左边），再输入关键字拼音
        `shenaishiren     含「神爱世人」的经文（← → 切换同音词）
      空格或回车上屏第一个候选，↑↓ 或 Tab 选其他格式。
    · 设置菜单：按 ~ 键（或 F4），可切换双拼/全拼、简体/繁体、全角/半角、中英文标点。
    · 要打出 ` 本身：按 ` 后直接按空格。
    · 日期时间：rq 日期，sj 时间，xq 星期。

四、如果 install.bat 不能运行
    手动把 rime 文件夹里的全部内容复制到 %APPDATA%\\Rime\\
    （在资源管理器地址栏输入 %APPDATA%\\Rime 回车即可打开），
    然后在任务栏小狼毫图标上右键 →「重新部署」。

五、已知限制
    · 如果 Windows 用户名含中文，经文输入可能没有反应（Lua 读不了中文路径）。
      解决办法：在小狼毫「用户文件夹」设置里把用户目录改到纯英文路径（如 D:\\Rime），
      再运行 install.bat。
"""

MOBILE_README = """CSMP 中文输入法 · 手机安装说明
====================================

本压缩包里的文件就是 Rime 的配置，安卓和苹果手机都用这一个包。

安卓：同文输入法（Trime）
    1. 安装「同文输入法」（GitHub osfans/trime 或 F-Droid），按提示授予存储权限。
    2. 把本压缩包解压，把里面的全部文件放进手机内部存储的 rime 文件夹
       （通常是 /sdcard/rime，同文设置里「用户文件夹」可查看）。
    3. 打开同文 →「部署」。首次编译词库需要几分钟，请耐心等待。
    4. 在键盘上切换方案，选「CSMP全拼」或「CSMP双拼」。

苹果：仓输入法（Hamster）
    1. 在 App Store 安装「仓输入法」，在系统设置里添加键盘并允许「完全访问」。
    2. 把本压缩包（不要解压）存到「文件」App，或用电脑通过仓输入法的
       「Wi-Fi 上传」传到手机。
    3. 在仓输入法里找到「RIME」→ 导入方案（选择本 zip）→「重新部署」。
    4. 在输入方案里启用「CSMP全拼」或「CSMP双拼」。

使用
    · 引用经文：输入两个 `（在符号键盘里），再输入书卷和章节
        ``yhfy3.16        约翰福音 3:16（用 . 代替 : 更方便）
        ``chuang3.1-3     创世记 3:1-3
    · 搜索经文：先输入 `（在符号键盘里），再输入关键字拼音
        `shenaishiren     含「神爱世人」的经文
    · 第一次使用经文要加载一两秒，之后就快了。
"""


def add_tree(z, src, prefix, exclude=()):
    for dirpath, dirnames, filenames in os.walk(src):
        dirnames[:] = sorted(d for d in dirnames if d not in SKIP_DIRS)
        for name in sorted(filenames):
            rel = os.path.relpath(os.path.join(dirpath, name), src)
            if name in SKIP_FILES or rel in exclude:
                continue
            z.write(os.path.join(dirpath, name), prefix + rel.replace(os.sep, "/"))


def readme_bytes(text, windows):
    if windows:
        return ("\ufeff" + text.replace("\n", "\r\n")).encode("utf-8")
    return text.encode("utf-8")


def main():
    os.makedirs(DIST, exist_ok=True)
    out = []

    win = os.path.join(DIST, f"CSMP-Windows-{DATE}.zip")
    with zipfile.ZipFile(win, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        add_tree(z, RIME, "CSMP/rime/", exclude={"squirrel.custom.yaml"})
        z.write(os.path.join(ROOT, "scripts", "install.ps1"), "CSMP/install.ps1")
        z.write(os.path.join(ROOT, "scripts", "install.bat"), "CSMP/install.bat")
        z.writestr("CSMP/安装说明.txt", readme_bytes(WIN_README, True))
    out.append(win)

    mob = os.path.join(DIST, f"CSMP-手机-{DATE}.zip")
    with zipfile.ZipFile(mob, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        add_tree(z, RIME, "", exclude={"squirrel.custom.yaml", "weasel.custom.yaml"})
        z.writestr("安装说明.txt", readme_bytes(MOBILE_README, False))
    out.append(mob)

    for p in out:
        print(f"{p}  {os.path.getsize(p) / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
