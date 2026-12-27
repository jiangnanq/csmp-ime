#!/usr/bin/env python3
"""把 raw/ 里的模拟器截图配上标题，生成 App Store 用的 screenshots/（1320×2868，6.9 英寸档，无透明通道）。
用法：python3 ios/appstore/make_screenshots.py    需要装有 Google Chrome
重拍：iPhone 18 Pro Max 模拟器，系统语言简体中文，xcrun simctl io <设备> screenshot raw/N.png
"""
import os, subprocess, tempfile
from concurrent.futures import ThreadPoolExecutor
HERE = os.path.dirname(os.path.abspath(__file__))
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
SHOTS = [  # 原图, 输出名, 标题, 说明, 深色
    ("1", "1-章节", "打章节，出经文", "yhfy3:16 就是约翰福音 3:16", False),
    ("2", "2-搜经文", "记得几个字就能找到", "打拼音搜经文，常引用的排在前面", False),
    ("3", "3-打字", "平时就是拼音输入法", "全拼、双拼都可以，完全离线", False),
    ("5", "4-设置", "简体繁体，随手切换", "经文格式、双拼方案都在键盘上改", False),
    ("6", "5-深色", "夜里读经也舒服", "跟随系统的深色模式", True),
]
HTML = """<!doctype html><meta charset=utf-8><style>
*{margin:0;box-sizing:border-box}body{width:1320px;height:2868px;overflow:hidden;background:%s;color:%s;
font-family:"PingFang SC","Hiragino Sans GB",sans-serif;text-align:center}
h1{font-size:104px;line-height:1.2;font-weight:600;padding-top:130px;letter-spacing:2px}
p{font-size:52px;line-height:1.4;margin-top:22px;opacity:.78}
img{display:block;width:1092px;margin:84px auto 0;border-radius:120px;border:10px solid %s}
</style><h1>%s</h1><p>%s</p><img src="file://%s">"""


def make(s):
    raw, name, title, sub, dark = s
    colors = ("#2a1711", "#fbeee6", "#5a3a2e") if dark else ("#f3e4da", "#4a1c10", "#2b2320")
    with tempfile.TemporaryDirectory() as d:
        page = os.path.join(d, "p.html")
        with open(page, "w", encoding="utf-8") as f:
            f.write(HTML % (*colors, title, sub, os.path.join(HERE, "raw", raw + ".png")))
        jpg = os.path.join(HERE, "screenshots", name + ".jpg")
        png = os.path.join(d, "o.png")
        subprocess.run([CHROME, "--headless=new", f"--user-data-dir={d}/c", "--hide-scrollbars", "--force-device-scale-factor=1",
                        "--window-size=1320,2868", "--allow-file-access-from-files", "--virtual-time-budget=3000",
                        f"--screenshot={png}", "file://" + page], check=True, capture_output=True, timeout=50)
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "95", png, "--out", jpg], check=True, capture_output=True)


if __name__ == "__main__":
    with ThreadPoolExecutor(3) as ex:
        list(ex.map(make, SHOTS))
