param([switch]$StartWithWindows)
$ErrorActionPreference = 'Stop'
$source = Join-Path $PSScriptRoot 'bin\Nour Volume.exe'
if (!(Test-Path -LiteralPath $source)) { & (Join-Path $PSScriptRoot 'build.ps1') }
$dir = Join-Path $env:LOCALAPPDATA 'Programs\Nour Volume'
$target = Join-Path $dir 'Nour Volume.exe'
[void][IO.Directory]::CreateDirectory($dir)
$running = Get-Process -Name 'Nour Volume' -ErrorAction SilentlyContinue
if ($running) { $running | Stop-Process -Force; Start-Sleep -Seconds 2 }
Copy-Item -LiteralPath $source -Destination $target -Force
$shell = New-Object -ComObject WScript.Shell
$programs = [Environment]::GetFolderPath('Programs')
$shortcut = $shell.CreateShortcut((Join-Path $programs 'Nour Volume.lnk'))
$shortcut.TargetPath = $target
$shortcut.WorkingDirectory = $dir
$shortcut.IconLocation = "$target,0"
$shortcut.Description = 'Nour Volume desktop audio widget'
$shortcut.Save()
if ($StartWithWindows) {
    $startup = [Environment]::GetFolderPath('Startup')
    $auto = $shell.CreateShortcut((Join-Path $startup 'Nour Volume.lnk'))
    $auto.TargetPath = $target
    $auto.WorkingDirectory = $dir
    $auto.Save()
}
Start-Process -FilePath $target
Write-Host "Installed Nour Volume $((Get-Item -LiteralPath $target).VersionInfo.FileVersion)" -ForegroundColor Green
