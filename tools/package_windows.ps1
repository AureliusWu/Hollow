# Run with PowerShell 7 after exporting build/package/Game2.exe and its PCK.
param([Parameter(Mandatory)][string] $Godot)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
$version = (Select-String -LiteralPath project.godot -Pattern '^config/version="([0-9.]+)"$').Matches.Groups[1].Value
if (-not $version) { throw 'Expected a numeric project version' }
$source = Join-Path (Get-Location) 'build/package'
$binary = Get-Item -LiteralPath (Join-Path $source 'Game2.exe')
if ($binary.VersionInfo.ProductVersion -ne "$version.0") { throw 'Export does not match project.godot' }
if (-not (Test-Path -LiteralPath (Join-Path $source 'Game2.pck'))) { throw 'Missing PCK' }
& (Join-Path $PSScriptRoot 'verify_bake.ps1') -Path (Join-Path $source 'Game2.pck')
# Credit the engine in the actual build, including the optional MSVC template.
$log = Join-Path (Get-Location) 'build/runtime-version.txt'
$info = Start-Process -FilePath $binary.FullName -ArgumentList '--headless','--version' -WorkingDirectory $source -WindowStyle Hidden -PassThru -RedirectStandardOutput $log
if (-not $info.WaitForExit(30000)) { $info.Kill(); throw 'Engine version probe timed out' }
$info.WaitForExit()
$runtime = (Get-Content -Raw -LiteralPath $log).Trim()
if ($info.ExitCode -or $runtime -notmatch '^4\.7\.2\.stable\.(official|hollow\.msvc)(\.[0-9a-f]+)?$') { throw "Unexpected runtime $runtime" }
& $Godot --headless --path . --script res://tools/licenses.gd -- "--runtime=$runtime" | Out-Host
if ($LASTEXITCODE -ne 0) { throw 'Engine license export failed' }
$folder = "Hollow-$version-Windows-x64"
$staging = Join-Path (Get-Location) "dist/$folder"
$zipFile = "$staging.zip"
New-Item -ItemType Directory -Path $staging -Force | Out-Null
Copy-Item -LiteralPath $binary.FullName -Destination (Join-Path $staging 'Hollow.exe')
Copy-Item -LiteralPath (Join-Path $source 'Game2.pck') -Destination (Join-Path $staging 'Hollow.pck')
Copy-Item -LiteralPath (Join-Path $source 'Godot-Notices.txt') -Destination $staging
Copy-Item -LiteralPath 'LICENSE' -Destination (Join-Path $staging 'LICENSE.txt')
Copy-Item -LiteralPath 'assets/fonts/HuaishengSans-OFL.txt','assets/fonts/HuaishengSerif-OFL.txt' -Destination $staging
$readme = (Get-Content -Raw -Encoding utf8 -LiteralPath (Join-Path $PSScriptRoot '使用说明.txt')).Replace('@VERSION@',$version)
Set-Content -LiteralPath (Join-Path $staging '使用说明.txt') -Value $readme -Encoding utf8BOM
$expected = @('Hollow.exe','Hollow.pck','Godot-Notices.txt','LICENSE.txt','使用说明.txt','HuaishengSans-OFL.txt','HuaishengSerif-OFL.txt')
if (Compare-Object -ReferenceObject $expected -DifferenceObject @(Get-ChildItem -LiteralPath $staging -Force -Name)) { throw 'Unexpected files in staging folder' }
Compress-Archive -LiteralPath $staging -DestinationPath $zipFile -CompressionLevel Optimal -Force
Get-FileHash -LiteralPath $zipFile -Algorithm SHA256 | Format-List Path,Hash
