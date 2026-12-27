# 圣经经文输入法 iPhone 版

系统键盘（在微信、备忘录等 App 里直接用）加一个承载 App（添加键盘、试用、用法说明）。
经文、词库、候选规则与电脑版相同，数据直接由上一级的 `rime/` 编译而来，不改动电脑版文件。

## 装到手机

1. `python3 ios/tools/build_data.py`（约 20 秒；`rime/` 里的词库或经文变了才需要重跑）
2. 用 Xcode 打开 `ios/CSMP.xcodeproj`，接上 iPhone，选中它，按运行。
   签名团队写在 `ios/Config/Local.xcconfig`：`DEVELOPMENT_TEAM = 你的团队编号`
3. 手机上：设置 → 通用 → 键盘 → 键盘 → 添加新键盘 → 圣经经文输入法。不需要「允许完全访问」。

## 用法

| 操作 | 结果 |
|---|---|
| 点「章节」，打 `yhfy3:16`、`chuang3:1-3`、`shi23` | 引用经文，上方可换格式 |
| 点「搜经文」，打 `shenaishiren` 或首字母 `yhhswdmz` | 按读音找经文，同音词在上方点选 |
| 先打拼音，再点候选条右边的放大镜 | 直接拿这些拼音搜经文 |
| 齿轮 | 全拼 / 微软双拼 / 小鹤 / 自然码、简繁、标点、全半角、经文默认格式 |
| `` ` ``、` `` `（在 `#+=` 页） | 同电脑版的引导键 |
| 空格左右滑 | 移动光标 |

## 与电脑版的不同

- 不含 librime，引擎用 Swift 重写：键盘扩展的内存上限很低，词库改为按需映射，不整体读入。
- `rime/csmp_phrase.txt` 固定短语、自定义双拼方案和模糊音没有搬过来；`csmp_custom.dict.yaml` 的词会编进词库。
- `jud5-7` 是犹大书 5 到 7 节；电脑版目前把这里的 `-` 当成翻页。

## 结构

```
CSMPKeyboard/Engine/   引擎：拼音切分、造句、学习记录、经文引用与搜索（不依赖 UIKit）
CSMPKeyboard/UI/       键盘界面
CSMPKeyboard/Data/     编译出的数据，不进 git
CSMP/                  承载 App
tools/build_data.py    编译数据        tools/build_s2t.sh   重新生成简繁表（需要鼠须管）
tools/compare.py       与电脑版逐条对照（用例在 cases.txt，需要鼠须管）
tools/session_test/    操作流程测试：
                       swiftc -O CSMPKeyboard/Engine/*.swift tools/session_test/main.swift -o /tmp/t && /tmp/t CSMPKeyboard/Data
```

词库来自雾凇拼音（GPL-3.0）。自用没有限制；上架或分发前要先处理许可问题。
