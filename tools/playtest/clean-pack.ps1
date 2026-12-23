param(
 [Parameter(Mandatory=$true)][string]$Zip,
 [Parameter(Mandatory=$true)][string]$Name,
 [switch]$R2,
 [string]$Engine=(Join-Path $env:LOCALAPPDATA 'Programs\Godot\4.7.2-Standard\Godot_v4.7.2-stable_win64_console.exe')
)
$ErrorActionPreference='Stop'
if ($Name -notmatch '^[A-Za-z0-9_-]+$') {throw 'Unsafe run label'}
$root=Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$base=Join-Path $root ('build\iteration-pack\'+$Name)
$clean=Join-Path $base 'extract'
if(Test-Path $base){throw 'Requires a fresh clean destination'}
New-Item -ItemType Directory -Path $base | Out-Null
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive=(Resolve-Path -LiteralPath $Zip).Path
[IO.Compression.ZipFile]::ExtractToDirectory($archive,$clean)
$pck=Join-Path $clean 'Hollow-5.pck'
$profile=Join-Path $base 'profile'
New-Item $profile -ItemType Directory|Out-Null
$env:APPDATA=$profile
if (!(Test-Path $pck) -or (Test-Path (Join-Path $clean 'project.godot'))) {throw 'Not a clean packed build'}
$hashes=[ordered]@{zip=(Get-FileHash $archive).Hash;pck=(Get-FileHash $pck).Hash;bytes=(Get-Item $pck).Length}
[IO.File]::WriteAllText((Join-Path $base 'hashes.json'),($hashes|ConvertTo-Json),[Text.UTF8Encoding]::new($false))
Push-Location -LiteralPath $clean
try {
 $rules=@(@('base','tools\v51\packed_contract.gd'),@('playtest','tools\playtest\packed_check.gd'))
 if($R2){$rules+=,@('r2','tools\playtest\r2_pack_sentinel.gd')}
 foreach ($rule in $rules) {
  $script=Join-Path $root $rule[1]
  $log=Join-Path $base ($rule[0]+'.log')
  & $Engine --headless --audio-driver Dummy --rendering-method gl_compatibility --main-pack $pck --log-file $log --script $script
  if ($LASTEXITCODE -ne 0 -or (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR:|(^|\s)ERROR:|Parse Error:' -Quiet)){throw ('Packed contract failed: '+$rule[0])}
 }
} finally {Pop-Location}
Write-Output ('CLEAN_PACK_OK '+$pck)
