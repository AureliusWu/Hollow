# PowerShell 7 on Windows. Run package_windows.ps1 first. No installation is performed.
param([Parameter(Mandatory)][string] $WixBin)
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$wix = (Resolve-Path -LiteralPath $WixBin).Path
$version = (Select-String -LiteralPath (Join-Path $project 'project.godot') -Pattern '^config/version="([0-9.]+)"$').Matches.Groups[1].Value
if (-not ($version -match '^\d+\.\d+\.\d+$')) { throw 'A numeric three-part project version is required' }
$portable = Join-Path $project "dist/Hollow-$version-Windows-x64"
$app = Get-Item -LiteralPath (Join-Path $portable 'Hollow.exe')
if ($app.VersionInfo.ProductVersion -ne "$version.0") { throw 'Incorrect portable build version' }
$work = Join-Path $project 'build/installer'
New-Item -ItemType Directory -Path $work -Force | Out-Null
$ico = Join-Path $work 'Hollow.ico'
$obj = Join-Path $work 'Hollow.wixobj'
$msi = "$portable.msi"
Add-Type -AssemblyName System.Drawing
$icon = [System.Drawing.Icon]::ExtractAssociatedIcon($app.FullName)
$stream = [System.IO.File]::Create($ico)
try { $icon.Save($stream) } finally { $stream.Dispose(); $icon.Dispose() }
& (Join-Path $wix 'candle.exe') -nologo -arch x64 "-dVersion=$version" "-dContent=$portable" "-dIcon=$ico" -out $obj (Join-Path $PSScriptRoot 'installer/Hollow.wxs')
if ($LASTEXITCODE -ne 0) { throw 'WiX compiler failed' }
& (Join-Path $wix 'light.exe') -nologo -ext (Join-Path $wix 'WixUIExtension.dll') -cultures:zh-cn -spdb -out $msi $obj
if ($LASTEXITCODE -ne 0) { throw 'WiX linker failed' }
Get-FileHash -LiteralPath $msi -Algorithm SHA256 | Format-List Path,Hash
