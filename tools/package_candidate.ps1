[CmdletBinding()]
param(
    [string]$Engine = (Join-Path $env:LOCALAPPDATA 'Programs\Godot\4.7.2-Standard\Godot_v4.7.2-stable_win64_console.exe'),
    [string]$OutputRoot = ''
)
$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
if (!$OutputRoot) { $OutputRoot = Join-Path $root 'dist' }
$config = [IO.File]::ReadAllText((Join-Path $root 'project.godot'))
$version = [regex]::Match($config,'(?m)^config/version="(\d+\.\d+\.\d+)"').Groups[1].Value
if (!$version -or !(Test-Path $Engine -PathType Leaf)) { throw 'Game version or existing engine not found.' }
$major = $version.Split('.')[0]
$name = "Hollow-$version-NarrativeRC-Godot472"
$stage = Join-Path $OutputRoot $name
$zip = "$stage.zip"
if ((Test-Path $zip) -or (Test-Path $stage)) { throw 'Output exists. Use another -OutputRoot to keep prior builds.' }
[void][IO.Directory]::CreateDirectory($OutputRoot)
[IO.File]::WriteAllText((Join-Path $OutputRoot '.gdignore'),'')
[void][IO.Directory]::CreateDirectory($stage)
$pack = Join-Path $stage "Hollow-$major.pck"
$work = Join-Path $root 'build\narrative'
[void][IO.Directory]::CreateDirectory($work)
[IO.File]::WriteAllText((Join-Path $root 'build\.gdignore'),'')
$env:APPDATA = Join-Path ([IO.Path]::GetTempPath()) ('HollowPack-' + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($env:APPDATA)
$log = Join-Path $work 'export-pack.log'
& $Engine --headless --path $root --log-file $log --export-pack 'Windows Desktop' $pack *> (Join-Path $work 'export-output.txt')
if ($LASTEXITCODE -ne 0 -or !(Test-Path $pack -PathType Leaf) -or (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|^ERROR:' -Quiet)) {
    throw "PCK export failed; see $log."
}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'play_packed_candidate.cmd') -Destination (Join-Path $stage 'Play.cmd')
Copy-Item -LiteralPath (Join-Path $root 'LICENSE') -Destination (Join-Path $stage 'LICENSE.txt')
foreach($f in @('HuaishengSans-OFL.txt','HuaishengSerif-OFL.txt')) {Copy-Item -LiteralPath (Join-Path $root ('assets\fonts\'+$f)) -Destination $stage}
Copy-Item -LiteralPath (Join-Path $root ('docs\narrative\开始前读我.txt')) -Destination $stage
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory($stage, $zip, [IO.Compression.CompressionLevel]::Fastest, $false)
[pscustomobject]@{File=$zip;Bytes=(Get-Item $zip).Length;ZipSHA256=(Get-FileHash $zip -Algorithm SHA256).Hash;PckSHA256=(Get-FileHash $pack -Algorithm SHA256).Hash}