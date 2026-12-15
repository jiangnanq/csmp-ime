# CSMP 安装脚本（Windows 小狼毫）
# 用法：双击同目录的 install.bat；或在 PowerShell 中运行：
#   powershell -ExecutionPolicy Bypass -File install.ps1 [-Dest 目标目录]
param([string]$Dest = "")
$ErrorActionPreference = "Stop"

function Find-WeaselRoot {
  foreach ($key in "HKLM:\SOFTWARE\Rime\Weasel", "HKLM:\SOFTWARE\WOW6432Node\Rime\Weasel") {
    $v = (Get-ItemProperty -Path $key -Name WeaselRoot -ErrorAction SilentlyContinue).WeaselRoot
    if ($v -and (Test-Path $v)) { return $v }
  }
  $exe = Get-ChildItem "$env:ProgramFiles\Rime", "${env:ProgramFiles(x86)}\Rime" -Recurse `
           -Filter WeaselDeployer.exe -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($exe) { return $exe.DirectoryName }
  return $null
}

# 1. 找配置来源：安装包里 rime 文件夹在脚本旁边；源码仓库里在上一级
$Src = $null
foreach ($c in (Join-Path $PSScriptRoot "rime"), (Join-Path $PSScriptRoot "..\rime")) {
  if (Test-Path (Join-Path $c "csmp.schema.yaml")) { $Src = (Resolve-Path $c).Path; break }
}
if (-not $Src) { throw "找不到 rime 文件夹，请先完整解压安装包。" }

# 2. 找小狼毫
$WeaselRoot = Find-WeaselRoot
if (-not $WeaselRoot) {
  Write-Host "没有找到小狼毫输入法。请先安装小狼毫（https://rime.im），再运行本脚本。" -ForegroundColor Yellow
  exit 1
}

# 3. 用户目录：可在小狼毫设置里改过（注册表 RimeUserDir），否则为 %APPDATA%\Rime
if (-not $Dest) {
  $Dest = (Get-ItemProperty -Path "HKCU:\Software\Rime\Weasel" -Name RimeUserDir -ErrorAction SilentlyContinue).RimeUserDir
  if (-not $Dest) { $Dest = Join-Path $env:APPDATA "Rime" }
}
New-Item -ItemType Directory -Force -Path $Dest | Out-Null
$Backup = Join-Path $Dest ("csmp_backup_" + (Get-Date -Format "yyyyMMdd_HHmmss"))

# 4. 复制；内容不同的同名文件先备份
$copied = 0
Get-ChildItem -Path $Src -Recurse -File | Where-Object { $_.Name -ne ".DS_Store" } | ForEach-Object {
  $rel = $_.FullName.Substring($Src.Length).TrimStart('\', '/')
  $target = Join-Path $Dest $rel
  if (Test-Path $target) {
    if ((Get-FileHash $target).Hash -ne (Get-FileHash $_.FullName).Hash) {
      $b = Join-Path $Backup $rel
      New-Item -ItemType Directory -Force -Path (Split-Path $b) | Out-Null
      Copy-Item $target $b
    }
  }
  New-Item -ItemType Directory -Force -Path (Split-Path $target) | Out-Null
  Copy-Item $_.FullName $target -Force
  $copied++
}
Write-Host "已安装 $copied 个文件到：$Dest"
if (Test-Path $Backup) { Write-Host "原有同名文件已备份到：$Backup" }

# 5. 重新部署（首次编译词库需要一两分钟）
$deployer = Join-Path $WeaselRoot "WeaselDeployer.exe"
if (Test-Path $deployer) {
  Write-Host "正在重新部署，首次需要一两分钟，完成前输入法可能暂时没有候选……"
  Start-Process -FilePath $deployer -ArgumentList "/deploy" -Wait
  Write-Host "部署完成。按 Ctrl+`` 或 F4 可在「CSMP双拼」「CSMP全拼」之间切换。" -ForegroundColor Green
} else {
  Write-Host "请在任务栏小狼毫图标上右键，点「重新部署」。"
}
