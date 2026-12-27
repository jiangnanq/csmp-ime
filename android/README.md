# 圣经经文输入法 安卓版

系统输入法，在微信、备忘录等任何 App 里直接用；另有一个承载 App（启用步骤、试用、用法说明）。
功能、经文、词库和候选规则与 [iPhone 版](../ios/README.md) 相同，不联网，也不申请任何权限。安卓 8.0 及以上。

## 编译和安装

1. 数据与 iPhone 版共用一份（`ios/CSMPKeyboard/Data/`）。没有这个目录，或 `rime/` 里的词库、经文变了，先运行 `python3 ios/tools/build_data.py`
2. 用 Android Studio 打开 `android/`，接上手机，按运行；或者在 `android/` 里运行 `./gradlew :app:assembleRelease`，
   APK 在 `~/Library/Caches/csmp-android/app/outputs/apk/release/app-release.apk`
   （编译中间文件放在缓存目录，不占 Dropbox / MEGA 的同步）
3. 手机上打开「圣经经文输入法」，按页面上的两步启用

安装包用这台 Mac 的调试签名（`~/.android/debug.keystore`）。换电脑编译会因签名不同而无法覆盖安装；上架前要换成正式签名。

## 与 iPhone 版的不同

- 多了「按键振动」开关（默认开），按键音默认关
- 密码框、网址、邮箱自动用英文；密码框和无痕输入不记输入习惯
- 系统已在键盘下方提供切换按钮时，不再显示地球键；长按地球键可以选输入法

## 结构

```
engine/   引擎，由 ios/CSMPKeyboard/Engine 逐个移植成 Kotlin，不依赖安卓
app/      键盘界面和承载 App
cli/      在电脑上跑引擎的命令行程序和操作流程测试
tools/compare.py   与 iPhone 版引擎逐条对照（用例在 ios/tools/cases.txt）
```

改了引擎以后：

```
python3 android/tools/compare.py
~/Library/Caches/csmp-android/cli/install/cli/bin/cli ios/CSMPKeyboard/Data --session-test
```

词库来自雾凇拼音（GPL-3.0），经文为《新标点和合本》。自用没有限制；上架或分发前的许可问题同 iPhone 版。
