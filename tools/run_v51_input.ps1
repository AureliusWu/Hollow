param([string]$Root,[string]$Session,[string]$Mode="normal",[switch]$Movie,[string]$Pack="",[string]$Godot="")
$ErrorActionPreference="Stop"
[Console]::OutputEncoding=[Text.UTF8Encoding]::new()
$project=Split-Path $PSScriptRoot -Parent
$q=Join-Path $project 'build\qa51'
$d=Join-Path $q $Session
New-Item -ItemType Directory -Path $d -Force|Out-Null
$env:APPDATA=Join-Path $q ($Session+'-profile')
New-Item -ItemType Directory -Path $env:APPDATA -Force|Out-Null
Remove-Item Env:HOLLOW_LIVE_CAPTURE -ErrorAction SilentlyContinue
$env:HOLLOW_ROUTE_MODE=$Mode
$env:HOLLOW_ROUTE_DIR=(Join-Path $d $Mode).Replace('\','/')
$env:HOLLOW_MOVIE=if($Movie){'1'}else{''}
$exe=& (Join-Path $PSScriptRoot "find_godot.ps1") -Godot $Godot
Write-Host "Godot $exe"
$a=@('--rendering-method','gl_compatibility','--resolution','1920x1080','--position','30,30')
if($Movie){$a=@('--rendering-method','gl_compatibility','--resolution','1280x720','--position','30,30','--write-movie',(Join-Path $d 'raw.avi'),'--fixed-fps','30','--quit-after','3600')}
if($Pack){$a+=@('--main-pack',$Pack)}else{$a+=@('--path',$Root)}
$a+=@('--script',(Join-Path $project 'tests\v51_input_route.gd'))
& $exe @a 2>&1|Tee-Object (Join-Path $d ($Mode+'.log'))
exit $LASTEXITCODE