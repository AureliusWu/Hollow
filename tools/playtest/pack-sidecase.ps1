param([Parameter(Mandatory=$true)][string]$Pack,[Parameter(Mandatory=$true)][string]$Session)
$ErrorActionPreference='Stop'; $rc=Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$out="$rc\build\loops\$Session";if(Test-Path $out){throw 'Use fresh session'}
$null=New-Item "$out\profile" -ItemType Directory -Force
$env:APPDATA="$out\profile"; $env:H4I_OUT=$out.Replace('\','/')
$exe="$env:LOCALAPPDATA\Programs\Godot\4.7.2-Standard\Godot_v4.7.2-stable_win64_console.exe"
foreach($phase in @('first','resume','done')){
 $env:H4I_PHASE=$phase
 & $exe --main-pack (Resolve-Path $Pack).Path --resolution 1280x720 --rendering-method gl_compatibility --audio-driver Dummy --script "$rc\tools\qa-second-bell\route.gd" --log-file "$out\$phase.log" --quit-after 12000
 if($LASTEXITCODE -ne 0 -or !(Select-String -LiteralPath "$out\$phase.log" -Pattern "IQA_DONE phase=$phase" -Quiet)){throw "sidecase phase failed: $phase"}
}