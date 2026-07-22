<# FrameGrab Uninstall v3.0 #>

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$($MyInvocation.MyCommand.Path)`""
    exit
}

$APP_NAME = "FrameGrab"
Write-Host "$APP_NAME Uninstall" -ForegroundColor Cyan

Get-Process -Name FrameGrab -ErrorAction SilentlyContinue | Stop-Process -Force

Write-Host "[1/4] Removing context menu..." -ForegroundColor Yellow
$allExts = @(".mp4",".mov",".avi",".mkv",".webm",".wmv",".flv",".m4v",".3gp",".ts",".mts",".m2ts",".ogv",".asf",".rm",".rmvb",".vob",".divx",".m2v",".mpg",".mpeg",".f4v",".mxf")
$removed = 0
foreach ($ext in $allExts) {
    $locations = @("Registry::HKEY_CLASSES_ROOT\$ext\shell","Registry::HKEY_CLASSES_ROOT\SystemFileAssociations\$ext\shell","Registry::HKEY_CURRENT_USER\Software\Classes\$ext\shell")
    try {
        $progId = (Get-ItemProperty "Registry::HKEY_CLASSES_ROOT\$ext" -Name "(Default)" -ErrorAction Stop)."(Default)"
        if ($progId) { $locations += "Registry::HKEY_CLASSES_ROOT\$progId\shell" }
    } catch {}
    foreach ($loc in $locations) {
        foreach ($name in @("FrameGrabFirst","FrameGrabLast","ExportFirstFrame","ExportLastFrame")) {
            $p = "$loc\$name"
            if (Test-Path $p) { Remove-Item $p -Force -Recurse; $removed++ }
        }
    }
}
Write-Host "        Removed $removed registry entries"

Write-Host "[2/4] Removing Programs and Features..." -ForegroundColor Yellow
Remove-Item "Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$APP_NAME" -Force -ErrorAction SilentlyContinue

Write-Host "[3/4] Removing Start Menu..." -ForegroundColor Yellow
$d = Join-Path ([Environment]::GetFolderPath("CommonPrograms")) $APP_NAME
if (Test-Path $d) { Remove-Item -Recurse -Force $d }

Write-Host "[4/4] Removing files..." -ForegroundColor Yellow
$appDir = "$env:ProgramFiles\$APP_NAME"
if (Test-Path $appDir) { Remove-Item -Recurse -Force $appDir }
$oldDir = "$env:LocalAppData\$APP_NAME"
if (Test-Path $oldDir) { Remove-Item -Recurse -Force $oldDir }

Stop-Process -Name explorer -Force; Start-Sleep 2
Write-Host "$APP_NAME removed." -ForegroundColor Green
Read-Host "Press Enter to close"
