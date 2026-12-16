# CSMP 安装脚本（Windows 小狼毫）
# 用法：双击同目录的 install.bat；或在 PowerShell 中运行：
#   powershell -ExecutionPolicy Bypass -File install.ps1 [-Dest 目标目录]
param([string]$Dest = "")
$ErrorActionPreference = "Stop"

# 安装过程记录到桌面，出问题时把这个文件发给维护者
$Desktop = [Environment]::GetFolderPath("Desktop")
$LogFile = Join-Path $Desktop "CSMP安装记录.txt"
try { Start-Transcript -Path $LogFile -Force | Out-Null } catch { }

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

# 2. 找小狼毫；没装且安装包里带了小狼毫安装程序，就先运行它
$WeaselRoot = Find-WeaselRoot
if (-not $WeaselRoot) {
  $setup = Get-ChildItem -Path $PSScriptRoot -Filter "weasel-*-installer.exe" -File -ErrorAction SilentlyContinue |
             Sort-Object Name -Descending | Select-Object -First 1
  if ($setup) {
    Write-Host "没有找到小狼毫输入法，现在自动安装：$($setup.Name)"
    Write-Host "请在弹出的窗口里点「是」允许安装（需要管理员权限），之后不用再点别的。" -ForegroundColor Yellow
    # /S 静默安装：不弹「方案选单」，免得它把方案列表改掉
    Start-Process -FilePath $setup.FullName -ArgumentList "/S" -Wait
    # 安装程序可能还在收尾，最多再等一分钟
    for ($i = 0; $i -lt 30 -and -not $WeaselRoot; $i++) {
      $WeaselRoot = Find-WeaselRoot
      if (-not $WeaselRoot) { Start-Sleep -Seconds 2 }
    }
  }
}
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
  # 小狼毫设定窗口（如「方案选单」）开着时部署会立即失败，先关掉它
  Get-Process WeaselDeployer -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
  Write-Host "正在部署，首次需要一两分钟，请等这个窗口提示完成……"
  $p = Start-Process -FilePath $deployer -ArgumentList "/deploy" -Wait -PassThru
  if ($p.ExitCode -ne 0) {
    Write-Host "部署没有成功（返回 $($p.ExitCode)），关闭小狼毫设定窗口后重试……" -ForegroundColor Yellow
    Get-Process WeaselDeployer -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    Start-Process -FilePath $deployer -ArgumentList "/deploy" -Wait | Out-Null
  }
} else {
  Write-Host "找不到 WeaselDeployer.exe，请在任务栏小狼毫图标上右键，点「重新部署」。" -ForegroundColor Yellow
}

# 6. 检查部署结果
$Build = Join-Path $Dest "build"
$problems = @()
foreach ($f in "csmp_sp.schema.yaml", "csmp.schema.yaml", "csmp.table.bin", "default.yaml") {
  if (-not (Test-Path (Join-Path $Build $f))) { $problems += "缺少 build\$f" }
}
$defaultYaml = Join-Path $Build "default.yaml"
if ((Test-Path $defaultYaml) -and -not (Select-String -Path $defaultYaml -Pattern "csmp_sp" -SimpleMatch -Quiet)) {
  $problems += "方案列表里没有 CSMP（build\default.yaml）"
}

if ($problems.Count -eq 0) {
  Write-Host ""
  Write-Host "部署完成，CSMP 已是默认方案。" -ForegroundColor Green
  Write-Host "  · 按 Win+空格 切换到「小狼毫」输入法"
  Write-Host "  · 按 ~ 打开设置菜单，可选 CSMP双拼 / CSMP全拼、简繁、标点"
  Write-Host '  · 按两下 `` 引用经文，如 ``yfs3:1；按一下 ` 搜索经文'
} else {
  Write-Host ""
  Write-Host "部署没有成功：" -ForegroundColor Red
  $problems | ForEach-Object { Write-Host "  · $_" -ForegroundColor Red }
  # 收集诊断信息
  $diag = Join-Path $Desktop "CSMP诊断.txt"
  $lines = @("CSMP 诊断  $(Get-Date)", "小狼毫：$WeaselRoot", "用户目录：$Dest", "") + $problems + @("", "== 用户目录文件 ==")
  $lines += Get-ChildItem $Dest -File -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Name)  $($_.Length)" }
  $lines += @("", "== build ==")
  $lines += Get-ChildItem $Build -File -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Name)  $($_.Length)" }
  $logs = Get-ChildItem $env:TEMP -Recurse -File -Filter "rime.weasel*" -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match "WARNING|ERROR" } | Sort-Object LastWriteTime -Descending | Select-Object -First 3
  foreach ($l in $logs) {
    $lines += @("", "== $($l.FullName) ==")
    $lines += Get-Content $l.FullName -Tail 60 -ErrorAction SilentlyContinue
  }
  $lines | Out-File -FilePath $diag -Encoding utf8
  Write-Host "已把诊断信息存到桌面的「CSMP诊断.txt」，请把它发给维护者。" -ForegroundColor Yellow
}
try { Stop-Transcript | Out-Null } catch { }
