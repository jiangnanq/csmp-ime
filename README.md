# CSMP 中文输入法

基于 [Rime 中州韵](https://rime.im) 引擎的一套输入方案，以鼠须管（macOS）为主要开发平台，
同一份配置可用于所有 Rime 前端。**完全离线**：词库（雾凇拼音）、圣经全文（和合本）、繁简转换数据都随包附带，不联网。

## 下载安装（傻瓜包）

到 [下载页](https://jiangnanq.github.io/csmp-ime/) 或 [Releases](https://github.com/jiangnanq/csmp-ime/releases/latest) 下载，双击安装即可，默认 **CSMP全拼**：

| 系统 | 文件 | 说明 |
|---|---|---|
| macOS | `CSMP-Mac-<版本>.pkg` | 没装鼠须管会自动装上（第一次装完需注销一次） |
| Windows | `CSMP-Setup-<版本>.exe` | 没装小狼毫会自动装上，只需点一次「是」 |

安装包没有付费签名，第一次打开时系统会拦一下：

- **macOS**：提示「无法验证开发者」时，打开「系统设置 → 隐私与安全性」，在下方点「仍要打开」。
  也可以在「终端」里一行命令安装（不会被拦）：`curl -fsSL https://jiangnanq.github.io/csmp-ime/install.sh | bash`，详见 [macOS 安装说明](https://jiangnanq.github.io/csmp-ime/mac.html)。
- **Windows**：出现「Windows 已保护你的电脑」时，点「更多信息」→「仍要运行」。

装好后：按 `~` 打开设置菜单，按两下 `` ` `` 引用经文，按一下 `` ` `` 搜索经文。

## 功能

| 功能 | 说明 |
|---|---|
| **经文输入** | 按两下 ``` `` ``` 输入书卷章节，按一下 `` ` `` 输入关键字，直接出和合本经文并带出处，详见下文 |
| 两套方案 | **CSMP全拼**（默认）、**CSMP双拼**（微软双拼）；按 `~`、`` Ctrl+` `` 或 `F4` 切换，二者共用词库与学习记录 |
| 拼音方案可自定义 | 所有按键规则集中在 `rime/csmp_spelling.yaml`，内置 全拼 / 微软 / 小鹤 / 自然码 / 自定义模板 |
| 大词库 | [雾凇拼音](https://github.com/iDvel/rime-ice)简体词库（字表+基础+扩展+腾讯词向量，约 190 万条），随包附带、离线使用 |
| 简繁切换 | 默认简体；方案菜单（F4）可切繁体，经 OpenCC 转换 |
| 简拼、容错 | `srf` → 输入法；`zhonguo`、`tain` 等常见错误自动纠正 |
| 日期时间 | `rq` 日期、`sj` 时间、`xq` 星期、`dt` 日期时间、`ts` 时间戳（需 librime-lua） |
| **设置菜单** | 按 `~`（或 F4）弹出：切换双拼 / 全拼、中文 / 英文、半角 / 全角、简体 / 繁体、中文 / 英文标点。用 ↑↓ 选中按空格，或直接按数字 |
| 符号 | `/fh` 符号、`/jt` 箭头、`/sx` 数学…（Rime 自带 symbols 表） |
| 自定义词库 | `rime/csmp_custom.dict.yaml`（参与整句组词）和 `rime/csmp_phrase.txt`（固定快捷短语） |
| 皮肤 | 鼠须管、小狼毫各一套浅色/深色配色，跟随系统 |

## 经文输入

两个引导键：

- ``` `` ```（连按两下数字 1 左边的键）：**引用经文**，书卷 + 章节
- `` ` ``（按一下）：**关键字搜索**

要打出 `` ` `` 符号本身：按 `` ` `` 后直接按空格或回车。要打出 `~`：按 Shift 切到英文模式再按 `~`。

### 按章节（``` `` ```）

书卷 + 章 + `:` 或 `.` + 节（用 `.` 不必按 Shift）：

| 输入 | 结果 |
|---|---|
| ``` ``yhfy3:16 ``` | 约翰福音 3:16 |
| ``` ``chuang3.1-3 ``` | 创世记 3:1-3 |
| ``` ``yhfy3:16-4:2 ``` | 跨章 |
| ``` ``shi23 ``` | 诗篇第 23 章，逐节列出，选哪节出哪节 |
| ``` ``jud5 ``` | 只有一章的书卷（犹大书等）直接写节 |

书卷有四种写法，任选一种：

- **拼音首字母**：`csj` 创世记、`yhfy` 约翰福音、`lms` 罗马书、`gldqs` 哥林多前书
- **全拼**：`chuangshiji`、`yuehanfuyin`
- **和合本简称的拼音**：`chuang` 创、`yue` 约、`luo` 罗、`linqian` 林前、`shi` 诗/士
- **英文缩写**：`gen`、`john`、`rom`、`1cor`、`ps`
- **用当前方案打书名**：双拼方案下直接打双拼，如微软双拼 `yifusouu`（以弗所书）、`yt`（约）；也认「以弗所」「约翰」这类省略写法

书卷不必打全：打几个字母就会列出可能的书卷，输入框显示排第一的书名（如 ``` ``yfs ``` 显示「以弗所书」），**直接接着打数字**就是这卷书的章节（``` ``yfs3:1 ```）。想要别的书卷，先按 ↓ 选中它再打数字。

一段经文会给出几种格式的候选，**空格或 Enter** 选第一个，**↑↓ 或 Tab** 换别的再按空格或 Enter：

```
1. 「神爱世人，……反得永生。（约翰福音 3:16）
2. 约翰福音 3:16 「神爱世人，……反得永生。        ← 多节时带上标节号 ¹⁶ ¹⁷
3. 「神爱世人，……反得永生。
4. 约翰福音 3:16                                ← 只要出处
```

章节模式下数字键用来输入章节，所以不能用数字选候选。

### 按关键字（`` ` ``）

`` ` `` 后直接打关键字的拼音（双拼方案下打双拼），列出含这句话的经文，可以用**数字键**选：

| 输入 | 找到 |
|---|---|
| `` `shenaishiren `` | 神爱世人……（约翰福音 3:16） |
| `` `aishihengjiurennai `` | 爱是恒久忍耐……（哥林多前书 13:4） |
| `` `fanshidounengzuo `` | 我靠着那加给我力量的，凡事都能做。（腓立比书 4:13） |
| `` `yhhswdmz `` | 首字母也行：耶和华是我的牧者……（诗篇 23:1） |

查找按读音进行，不受同音字干扰，也会忽略经文里的标点。至少要打两个字。
同一个词的经文按**讲道中被引用的次数**排序（`rime/bible/verse_weights.txt`），常被引用的排前面。
同音的词（如 `` `nanren `` 的「男人」和「迦南人」里的「南人」）会分开列，按在圣经里出现的次数排，常用的排前面。输入框显示当前的词，如「〔男人〕 1/2 ←→换词」，按 **← →** 换成别的词。

### 设置

在 `rime/csmp_common.yaml` 末尾的 `bible:` 一节可以调整：

- `formats`：候选格式和顺序，可用 `{text}` `{ntext}`（带节号）`{ref}`（约翰福音 3:16）`{sref}`（约3:16）等
- `keep_shen_space`：保留和合本「　神」前的空格（默认去掉）
- `keep_brackets`：保留 `[ ]` 括起来的译者补字（默认去掉括号、保留字）
- `max_results`：关键字搜索最多列出的经节数

繁体开关（F4）对经文同样有效。

### 经文数据

- 《新标点和合本》简体（Chinese Union Version, Simplified），取自 [eBible.org](https://ebible.org/find/details.php?id=cmn-cu89s)，标注为 Public Domain
- 66 卷，31,021 条；和合本合并的经节（如创世记 24:29-30）按合并后的样子显示
- 和合本省略的经节（如马太福音 18:11）没有内容

## 安装

先装好对应平台的 Rime 前端，再把 `rime/` 目录的内容放进它的用户目录，然后「重新部署」。
安装脚本会把用户目录中**内容不同的同名文件**先备份到 `csmp_backup_<时间>/`。

| 平台 | 前端 | 用户目录 | 安装方式 |
|---|---|---|---|
| macOS | 鼠须管 Squirrel | `~/Library/Rime` | `scripts/install.sh` |
| Windows | 小狼毫 Weasel | `%APPDATA%\Rime` | 双击 `CSMP-Setup-<版本>-<日期>.exe`（自动安装小狼毫）；或解压 `CSMP-Windows-<日期>.zip` 双击 `install.bat` |
| Linux | fcitx5-rime | `~/.local/share/fcitx5/rime` | `scripts/install.sh` |
| Linux | ibus-rime | `~/.config/ibus/rime` | `scripts/install.sh` |
| Android | 同文 Trime | `/sdcard/rime` | 解压 `CSMP-手机-<日期>.zip` 到该目录，在 App 内部署 |
| iOS | 仓输入法 Hamster | App 内 | 在 App 里导入 `CSMP-手机-<日期>.zip`，重新部署 |

安装程序用 `tools/build_pkg.sh`（macOS .pkg，需 `vendor/squirrel/Squirrel-*.pkg`）和 `tools/build_exe.sh`（Windows .exe）生成。zip 安装包用 `scripts/pack.sh [windows] [windows-full] [mobile]` 生成到 `dist/`，每个包里都附有中文《安装说明.txt》。
Windows 安装程序（exe）用 `tools/build_exe.sh` 生成，需要 `brew install makensis`，并把小狼毫官方安装程序放在 `vendor/weasel/`。

首次部署要编译约 190 万条词，需要几十秒，期间输入法可能暂时没有候选。

## 自定义拼音方案

打开 `rime/csmp_sp.schema.yaml`，改一个词：

```yaml
speller:
  __include: csmp_spelling:/mspy   # 换成 xiaohe / ziranma / quanpin / custom
```

想要自己的键位：编辑 `rime/csmp_spelling.yaml` 末尾的 `custom` 段（已附微软双拼作为模板与语法说明），
然后在上面选用 `custom`。
**模糊音**：在对应方案 `algebra` 开头的注释行中去掉 `#`。

也可以不改原文件，而是新建 `csmp_sp.custom.yaml` 用补丁覆盖（升级时不会被冲掉）：

```yaml
patch:
  speller:
    __include: csmp_spelling:/xiaohe
```

## 加词

- `rime/csmp_custom.dict.yaml`：`词语<Tab>拼音<Tab>权重`，例如 `鼠须管	shu xu guan	100`（它排在雾凇词库之前，重复的词以这里的权重为准）
- `rime/csmp_phrase.txt`：`短语<Tab>按键<Tab>权重`，例如 `me@example.com	yx	1`，任何方案下输入 `yx` 都出这条
- 想再挂更多词库：新建 `xxx.dict.yaml`，把 `xxx` 加进 `rime/csmp.dict.yaml` 的 `import_tables`

改完都要「重新部署」。

## 文件结构

```
rime/
  csmp.schema.yaml         全拼方案（入口）
  csmp_sp.schema.yaml      双拼方案（入口）
  csmp_common.yaml         两个方案共用的引擎配置
  csmp_spelling.yaml       拼音方案库（全拼/各种双拼/自定义）
  csmp.dict.yaml           主词库入口（导入下面的词库）
  csmp_custom.dict.yaml    你的词库
  csmp_phrase.txt          快捷短语
  cn_dicts/                雾凇拼音词库（GPL-3.0，来源与版本见 cn_dicts/README.txt）
  opencc/                  简→繁转换数据（OpenCC，Apache-2.0）
  lua/csmp_date.lua        日期时间
  lua/csmp_bible.lua       经文输入
  bible/cuv_s.txt          和合本经文（卷<Tab>章<Tab>起始节<Tab>结束节<Tab>经文）
  bible/cuv_s_pinyin.txt   每节经文的读音，用于按拼音搜索
  csmp_bible.dict.yaml     经文关键字词典（圣经词频）
  bible/verse_weights.txt  经文引用权重（由根目录 verse_weights.json 生成：python3 -I tools/build_weights.py）
  csmp_bible.schema.yaml / csmp_sp_bible.schema.yaml   仅用于编译上面的词典
  rime.lua                 旧版 librime-lua 兼容入口
  default.custom.yaml      方案列表、候选数、Shift 切换中英
  squirrel.custom.yaml     鼠须管皮肤
  weasel.custom.yaml       小狼毫皮肤
scripts/
  install.sh               macOS / Linux 安装
  install.ps1 / install.bat   Windows 安装（双击 bat）
  pack.sh                  生成 Windows 和手机安装包到 dist/
installer/
  csmp.nsi                 Windows 安装程序（NSIS）源文件
  macos/                   macOS 安装包的 Distribution、安装后脚本、欢迎页
tools/
  test.sh                  在临时目录编译并模拟输入（macOS，借用鼠须管的 librime）
  build_exe.sh             生成 Windows 安装程序 dist/CSMP-Setup-*.exe
  build_pkg.sh             生成 macOS 安装包 dist/CSMP-Mac-*.pkg
  build_bible.py           从 eBible.org 的 VPL SQL 生成 bible/cuv_s.txt
  build_bible_dict.py      生成 csmp_bible.dict.yaml 和 bible/cuv_s_pinyin.txt
  pack.py                  打包脚本（pack.sh 调用）
```

## 说明

- ibus-rime 等少数发行版可能未带 librime-lua，此时日期时间和经文输入不可用，其余功能正常。
- 更新雾凇词库后，运行 `python3 tools/build_bible_dict.py` 重新生成经文关键字词典。
- 词库更新：词库不会自动更新。想要新词时，从雾凇拼音仓库下载新的 `cn_dicts/*.dict.yaml` 覆盖到 `rime/cn_dicts/`，然后重新部署。
- 想减小体积、加快部署：在 `rime/csmp.dict.yaml` 里注释掉 `cn_dicts/tencent`。
- 雾凇拼音词库采用 GPL-3.0 许可；自用没有限制，对外分发本输入法时需遵守其条款。
