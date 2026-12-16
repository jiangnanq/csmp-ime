; CSMP 中文输入法 · Windows 安装程序（NSIS）
; 构建：tools/build_exe.sh（在 macOS / Linux 上用 makensis 交叉编译）
; 需要的定义：
;   VERSION           版本号，如 1.2.1
;   RIME_DIR          rime 配置文件夹
;   WEASEL_INSTALLER  小狼毫官方安装程序（可选；不定义则要求先装好小狼毫）
;   OUTFILE           输出的 exe

Unicode true
SetCompressor /SOLID lzma
RequestExecutionLevel admin

!include MUI2.nsh
!include LogicLib.nsh
!include x64.nsh
!include FileFunc.nsh
!include StrFunc.nsh
!include TextFunc.nsh
${StrStr}

Name "CSMP 中文输入法 ${VERSION}"
Caption "CSMP 中文输入法 ${VERSION} 安装"
OutFile "${OUTFILE}"
BrandingText "CSMP 中文输入法 · 基于小狼毫（Rime）"
ShowInstDetails show

VIProductVersion "${VERSION}.0"
VIAddVersionKey /LANG=2052 "ProductName" "CSMP 中文输入法"
VIAddVersionKey /LANG=2052 "FileDescription" "CSMP 中文输入法安装程序"
VIAddVersionKey /LANG=2052 "FileVersion" "${VERSION}"
VIAddVersionKey /LANG=2052 "ProductVersion" "${VERSION}"
VIAddVersionKey /LANG=2052 "LegalCopyright" "CSMP；小狼毫 © Rime 开发者，GPL-3.0"

Var WeaselRoot
Var UserDir
Var Backup

!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TITLE "安装 CSMP 中文输入法"
!define MUI_WELCOMEPAGE_TEXT "CSMP 是基于小狼毫（Rime）的离线拼音输入法，带和合本经文输入。$\r$\n$\r$\n\
本程序会：$\r$\n\
  · 如果还没有小狼毫，先自动安装小狼毫$\r$\n\
  · 安装 CSMP 方案（双拼 / 全拼、雾凇词库、经文数据）$\r$\n\
  · 部署并设为默认方案$\r$\n$\r$\n\
首次部署要编译词库，需要一两分钟。$\r$\n$\r$\n\
点「下一步」开始。"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_TITLE "CSMP 安装完成"
!define MUI_FINISHPAGE_TEXT "按 Win+空格 切换到「小狼毫」就可以打字了。$\r$\n$\r$\n\
  ~      设置菜单（双拼 / 全拼、简繁、标点）$\r$\n\
  ``     引用经文，如 ``yfs3:1$\r$\n\
  `      搜索经文，如 `shenaishiren$\r$\n$\r$\n\
要打出 ` 本身：按 ` 后直接按空格。"
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_LANGUAGE "SimpChinese"

; 找小狼毫的程序目录（含 WeaselDeployer.exe），结果放在 $WeaselRoot，找不到为空
Function FindWeasel
  StrCpy $WeaselRoot ""
  ${If} ${RunningX64}
    SetRegView 64
    ReadRegStr $0 HKLM "Software\Rime\Weasel" "WeaselRoot"
    SetRegView 32
    ${If} ${FileExists} "$0\WeaselDeployer.exe"
      StrCpy $WeaselRoot $0
      Return
    ${EndIf}
  ${EndIf}
  ReadRegStr $0 HKLM "Software\Rime\Weasel" "WeaselRoot"
  ${If} ${FileExists} "$0\WeaselDeployer.exe"
    StrCpy $WeaselRoot $0
    Return
  ${EndIf}
  ; 退而求其次：InstallDir 或默认位置下的 weasel-* 文件夹
  ReadRegStr $1 HKLM "Software\Rime\Weasel" "InstallDir"
  ${If} $1 == ""
    StrCpy $1 "$PROGRAMFILES\Rime"
  ${EndIf}
  FindFirst $2 $3 "$1\weasel-*"
  ${DoWhile} $3 != ""
    ${If} ${FileExists} "$1\$3\WeaselDeployer.exe"
      StrCpy $WeaselRoot "$1\$3"
    ${EndIf}
    FindNext $2 $3
  ${Loop}
  FindClose $2
FunctionEnd

; 检查 $UserDir\build\default.yaml 里是否有 csmp_sp，结果：$0 = 1 / 0
Function CheckSchemaList
  StrCpy $0 0
  ClearErrors
  FileOpen $1 "$UserDir\build\default.yaml" r
  ${If} ${Errors}
    Return
  ${EndIf}
  ${Do}
    ClearErrors
    FileRead $1 $2
    ${If} ${Errors}
      ${Break}
    ${EndIf}
    ${StrStr} $3 $2 "csmp_sp"
    ${If} $3 != ""
      StrCpy $0 1
      ${Break}
    ${EndIf}
  ${Loop}
  FileClose $1
FunctionEnd

;关闭正在运行的 WeaselDeployer（设定窗口、方案选单），否则无法部署
Function CloseWeaselDeployer
  nsExec::ExecToLog '"$SYSDIR\taskkill.exe" /F /IM WeaselDeployer.exe'
  Pop $0
  ${If} $0 == 0
    DetailPrint "已关闭未关的小狼毫设定窗口。"
    Sleep 1000
  ${EndIf}
FunctionEnd

Section "CSMP"
  SetShellVarContext current

  ; 1. 小狼毫
  Call FindWeasel
  ${If} $WeaselRoot == ""
!ifdef WEASEL_INSTALLER
    DetailPrint "没有找到小狼毫，正在安装小狼毫……"
    InitPluginsDir
    SetOutPath "$PLUGINSDIR"
    File "/oname=weasel-installer.exe" "${WEASEL_INSTALLER}"
    ; /S 静默安装：不弹「方案选单」，免得它把方案列表改掉
    ExecWait '"$PLUGINSDIR\weasel-installer.exe" /S' $0
    DetailPrint "小狼毫安装程序结束（返回 $0）"
    Delete "$PLUGINSDIR\weasel-installer.exe"
    ; 安装程序可能还在收尾，最多等 30 秒
    StrCpy $4 0
    ${Do}
      Call FindWeasel
      ${If} $WeaselRoot != ""
      ${OrIf} $4 >= 15
        ${Break}
      ${EndIf}
      Sleep 2000
      IntOp $4 $4 + 1
    ${Loop}
!endif
  ${EndIf}
  ${If} $WeaselRoot == ""
    MessageBox MB_ICONSTOP "没有找到小狼毫输入法。$\r$\n请先到 https://rime.im 安装小狼毫，再运行本程序。"
    Abort "没有找到小狼毫"
  ${EndIf}
  DetailPrint "小狼毫：$WeaselRoot"

  ; 2. 用户目录：小狼毫设置里改过的（RimeUserDir），否则 %APPDATA%\Rime
  ReadRegStr $UserDir HKCU "Software\Rime\Weasel" "RimeUserDir"
  ${If} $UserDir == ""
    StrCpy $UserDir "$APPDATA\Rime"
  ${EndIf}
  DetailPrint "用户目录：$UserDir"
  CreateDirectory "$UserDir"

  ; 3. 备份可能被用户改过的设置文件
  ${GetTime} "" "L" $0 $1 $2 $3 $4 $5 $6
  StrCpy $Backup "$UserDir\csmp_backup_$2$1$0_$4$5$6"
  ${If} ${FileExists} "$UserDir\default.custom.yaml"
  ${OrIf} ${FileExists} "$UserDir\weasel.custom.yaml"
    CreateDirectory "$Backup"
    CopyFiles /SILENT "$UserDir\default.custom.yaml" "$Backup"
    CopyFiles /SILENT "$UserDir\weasel.custom.yaml" "$Backup"
    DetailPrint "原有设置已备份到：$Backup"
  ${EndIf}

  ; 4. 复制 CSMP 配置
  DetailPrint "正在复制 CSMP 配置……"
  SetOutPath "$UserDir"
  SetOverwrite on
  File /r /x squirrel.custom.yaml /x .DS_Store /x build "${RIME_DIR}\*.*"

  ; 默认方案设为全拼：user.yaml 记着上次用的方案，有的话改成 csmp
  ${If} ${FileExists} "$UserDir\user.yaml"
    ClearErrors
    ${ConfigRead} "$UserDir\user.yaml" "  previously_selected_schema:" $R0
    ${IfNot} ${Errors}
      ${ConfigWrite} "$UserDir\user.yaml" "  previously_selected_schema:" " csmp" $R0
      DetailPrint "已把默认方案设为 CSMP全拼"
    ${EndIf}
  ${EndIf}

  ; 5. 部署
  ; 小狼毫的设定窗口（如首次安装弹出的「方案选单」）开着时，部署会立即失败（返回 1），先关掉它
  Call CloseWeaselDeployer
  DetailPrint "正在部署（编译词库），首次需要一两分钟，请稍候……"
  ExecWait '"$WeaselRoot\WeaselDeployer.exe" /deploy' $0
  DetailPrint "部署结束（返回 $0）"
  ${If} $0 != 0
    DetailPrint "部署没有成功，关闭小狼毫设定窗口后重试一次……"
    Call CloseWeaselDeployer
    Sleep 2000
    ExecWait '"$WeaselRoot\WeaselDeployer.exe" /deploy' $0
    DetailPrint "部署结束（返回 $0）"
  ${EndIf}
  StrCpy $5 $0

  ; 6. 检查
  Call CheckSchemaList
  ${If} ${FileExists} "$UserDir\build\csmp_sp.schema.yaml"
  ${AndIf} ${FileExists} "$UserDir\build\csmp.table.bin"
  ${AndIf} $0 == 1
    DetailPrint "检查通过：CSMP 已是默认方案。"
  ${Else}
    StrCpy $1 "$DESKTOP\CSMP诊断"
    CreateDirectory "$1"
    CopyFiles /SILENT "$UserDir\build\default.yaml" "$1"
    CopyFiles /SILENT "$TEMP\rime.weasel\*.*" "$1"
    CopyFiles /SILENT "$TEMP\rime.weasel.*" "$1"
    FileOpen $2 "$1\info.txt" w
    FileWrite $2 "WeaselRoot=$WeaselRoot$\r$\nUserDir=$UserDir$\r$\nDeployExit=$5$\r$\nVersion=${VERSION}$\r$\n"
    FileClose $2
    MessageBox MB_ICONEXCLAMATION "部署好像没有成功：CSMP 没有出现在方案列表里。$\r$\n$\r$\n\
已把诊断信息放到桌面的「CSMP诊断」文件夹，请把它压缩后发给维护者。$\r$\n$\r$\n\
也可以先试试：右键任务栏小狼毫图标 →「重新部署」。"
  ${EndIf}
SectionEnd
