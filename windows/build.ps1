param([string]$OutputDirectory = (Join-Path $PSScriptRoot 'bin'))
$ErrorActionPreference = 'Stop'
$fw = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319'
$csc = Join-Path $fw 'csc.exe'
if (-not (Test-Path -LiteralPath $csc)) { throw '.NET Framework 4.x x64 compiler is required.' }
[void][IO.Directory]::CreateDirectory($OutputDirectory)
$exe = Join-Path $OutputDirectory 'Nour Volume.exe'
$icon = Join-Path $OutputDirectory 'Nour Volume.ico'
$refs = @('System.dll','System.Core.dll','System.Xaml.dll','System.Xml.dll','System.Drawing.dll','System.Windows.Forms.dll','WPF\WindowsBase.dll','WPF\PresentationCore.dll','WPF\PresentationFramework.dll')
$arguments = @('/nologo','/target:winexe','/platform:x64','/optimize+','/codepage:65001',"/out:$exe")
$arguments += $refs | ForEach-Object { "/reference:$(Join-Path $fw $_)" }
$arguments += (Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.cs').FullName
& $csc @arguments
if ($LASTEXITCODE -ne 0) { throw 'Build failed.' }
$p = Start-Process -FilePath $exe -ArgumentList @('--icon', ('"' + $icon + '"')) -Wait -PassThru -WindowStyle Hidden
if ($p.ExitCode -ne 0 -or !(Test-Path -LiteralPath $icon)) { throw 'Icon generation failed.' }
& $csc @arguments "/win32icon:$icon"
if ($LASTEXITCODE -ne 0) { throw 'Icon build failed.' }
Write-Host "Built $exe"
