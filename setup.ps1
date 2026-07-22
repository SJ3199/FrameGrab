<#
  FrameGrab Setup v3.0
  Right-click context menu installer
#>

$Host.UI.RawUI.WindowTitle = "FrameGrab Setup"

# Auto-elevate
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "Requesting administrator permissions..." -ForegroundColor Yellow
    $myPath = $MyInvocation.MyCommand.Path
    if (-not $myPath) { $myPath = Join-Path $PSScriptRoot $MyInvocation.MyCommand.Name }
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$myPath`""
    exit
}

$ErrorActionPreference = "Continue"
Add-Type -AssemblyName System.Windows.Forms

$APP_NAME    = "FrameGrab"
$APP_VERSION = "3.0"
$APP_PUBLISHER = "MajorSam"
$APP_URL     = "https://sj3199.github.io/"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  $APP_NAME v$APP_VERSION Setup" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

$srcDir = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$appDir = "$env:ProgramFiles\$APP_NAME"

$srcExe = "$srcDir\$APP_NAME.exe"
$srcIco = "$srcDir\framegrab.ico"
if (-not (Test-Path $srcExe)) {
    Write-Host "[FATAL] $APP_NAME.exe not found" -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}
Write-Host "[OK] $APP_NAME.exe" -ForegroundColor Green

Get-Process -Name FrameGrab -ErrorAction SilentlyContinue | Stop-Process -Force

Write-Host "[1/7] Installing to $appDir ..." -ForegroundColor Yellow
New-Item -ItemType Directory -Path $appDir -Force | Out-Null
Copy-Item $srcExe "$appDir\$APP_NAME.exe" -Force
if (Test-Path $srcIco) { Copy-Item $srcIco "$appDir\framegrab.ico" -Force }
$uninstallPs1 = Join-Path $srcDir "uninstall.ps1"
if (Test-Path $uninstallPs1) { Copy-Item $uninstallPs1 "$appDir\uninstall.ps1" -Force }
$readmeTxt = Join-Path $srcDir "README.txt"
if (Test-Path $readmeTxt) { Copy-Item $readmeTxt "$appDir\README.txt" -Force }

$exe  = "$appDir\$APP_NAME.exe"
$ico  = "$appDir\framegrab.ico"
$cmd1 = "`"$exe`" first `"%1`""
$cmd2 = "`"$exe`" last  `"%1`""

$allExts = @(".mp4",".mov",".avi",".mkv",".webm",".wmv",".flv",".m4v",".3gp",".ts",".mts",".m2ts",".ogv",".asf",".rm",".rmvb",".vob",".divx",".m2v",".mpg",".mpeg",".f4v",".mxf")

Write-Host "[2/7] Cleaning old entries..." -ForegroundColor Yellow
function Remove-FGKeys($basePath) {
    foreach ($name in @("FrameGrabFirst","FrameGrabLast","ExportFirstFrame","ExportLastFrame")) {
        $p = "$basePath\$name"
        if (Test-Path $p) { try { Remove-Item $p -Force -Recurse } catch {} }
    }
}
foreach ($ext in $allExts) {
    Remove-FGKeys "Registry::HKEY_CLASSES_ROOT\$ext\shell"
    Remove-FGKeys "Registry::HKEY_CLASSES_ROOT\SystemFileAssociations\$ext\shell"
    Remove-FGKeys "Registry::HKEY_CURRENT_USER\Software\Classes\$ext\shell"
}
Remove-Item -Recurse -Force "$env:LocalAppData\$APP_NAME" -ErrorAction SilentlyContinue

Write-Host "[3/7] Registering context menu..." -ForegroundColor Yellow
$total=0; $progIdWrites=0; $extWrites=0; $sfaWrites=0; $hkcuWrites=0

function Write-FGMenu($basePath) {
    try {
        $k1 = "$basePath\FrameGrabFirst"
        New-Item $k1 -Force -ErrorAction Stop | Out-Null
        Set-ItemProperty $k1 -Name "(Default)" -Value "导出视频首帧" -Type String -ErrorAction Stop
        Set-ItemProperty $k1 -Name "Icon" -Value $ico -Type String -ErrorAction SilentlyContinue
        New-Item "$k1\command" -Force -ErrorAction Stop | Out-Null
        Set-ItemProperty "$k1\command" -Name "(Default)" -Value $cmd1 -Type String -ErrorAction Stop

        $k2 = "$basePath\FrameGrabLast"
        New-Item $k2 -Force -ErrorAction Stop | Out-Null
        Set-ItemProperty $k2 -Name "(Default)" -Value "导出视频尾帧" -Type String -ErrorAction Stop
        Set-ItemProperty $k2 -Name "Icon" -Value $ico -Type String -ErrorAction SilentlyContinue
        New-Item "$k2\command" -Force -ErrorAction Stop | Out-Null
        Set-ItemProperty "$k2\command" -Name "(Default)" -Value $cmd2 -Type String -ErrorAction Stop
        return $true
    } catch { return $false }
}

foreach ($ext in $allExts) {
    $written = $false
    if (Write-FGMenu "Registry::HKEY_CLASSES_ROOT\$ext\shell") { $extWrites++; $written = $true }
    try {
        $progId = (Get-ItemProperty "Registry::HKEY_CLASSES_ROOT\$ext" -Name "(Default)" -ErrorAction Stop)."(Default)"
        if ($progId -and $progId -ne "" -and (Test-Path "Registry::HKEY_CLASSES_ROOT\$progId")) {
            if (Write-FGMenu "Registry::HKEY_CLASSES_ROOT\$progId\shell") { $progIdWrites++; $written = $true }
        }
    } catch {}
    if (Write-FGMenu "Registry::HKEY_CLASSES_ROOT\SystemFileAssociations\$ext\shell") { $sfaWrites++; $written = $true }
    if (Write-FGMenu "Registry::HKEY_CURRENT_USER\Software\Classes\$ext\shell") { $hkcuWrites++; $written = $true }
    if ($written) { $total++ }
}

Write-Host "[4/7] Programs and Features..." -ForegroundColor Yellow
$uk = "Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$APP_NAME"
New-Item $uk -Force | Out-Null
Set-ItemProperty $uk -Name "DisplayName" -Value "$APP_NAME" -Type String
Set-ItemProperty $uk -Name "DisplayVersion" -Value $APP_VERSION -Type String
Set-ItemProperty $uk -Name "Publisher" -Value $APP_PUBLISHER -Type String
Set-ItemProperty $uk -Name "DisplayIcon" -Value $ico -Type String
Set-ItemProperty $uk -Name "InstallDate" -Value (Get-Date -Format "yyyyMMdd") -Type String
Set-ItemProperty $uk -Name "InstallLocation" -Value $appDir -Type String
Set-ItemProperty $uk -Name "UninstallString" -Value "powershell -NoProfile -ExecutionPolicy Bypass -File `"$appDir\uninstall.ps1`"" -Type String
Set-ItemProperty $uk -Name "QuietUninstallString" -Value "powershell -NoProfile -ExecutionPolicy Bypass -File `"$appDir\uninstall.ps1`"" -Type String
Set-ItemProperty $uk -Name "NoModify" -Value 1 -Type DWord
Set-ItemProperty $uk -Name "NoRepair" -Value 1 -Type DWord
Set-ItemProperty $uk -Name "URLInfoAbout" -Value $APP_URL -Type String
Set-ItemProperty $uk -Name "EstimatedSize" -Value [math]::Round((Get-Item $exe).Length/1024) -Type DWord

Write-Host "[5/7] Start Menu..." -ForegroundColor Yellow
$sm = [Environment]::GetFolderPath("CommonPrograms")
$sd = Join-Path $sm $APP_NAME
New-Item -ItemType Directory -Path $sd -Force | Out-Null
$ws = New-Object -ComObject WScript.Shell
$sc = $ws.CreateShortcut((Join-Path $sd "$APP_NAME.lnk"))
$sc.TargetPath = $exe; $sc.IconLocation = $ico; $sc.Save()
$sc2 = $ws.CreateShortcut((Join-Path $sd "Uninstall $APP_NAME.lnk"))
$sc2.TargetPath = "powershell.exe"
$sc2.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$appDir\uninstall.ps1`""
$sc2.IconLocation = $ico; $sc2.Save()

Write-Host "[6/7] Report: $total/$($allExts.Count) ext | Ext:$extWrites ProgID:$progIdWrites SFA:$sfaWrites HKCU:$hkcuWrites"
Write-Host "[7/7] Restarting Explorer..." -ForegroundColor Yellow
Stop-Process -Name explorer -Force; Start-Sleep 2

Write-Host "========================================" -ForegroundColor Green
Write-Host "  $APP_NAME v$APP_VERSION installed!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Read-Host "Press Enter to close"
