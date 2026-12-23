param([string]$Root,[string]$Out,[string]$Ending,[string]$Pack='')
$ErrorActionPreference='Stop';[Console]::OutputEncoding=[Text.UTF8Encoding]::new()
if($Ending -notin 'air','paper'){throw 'Expected air or paper'}
if(Test-Path $Out){throw "Output exists; choose a fresh directory: $Out"}
$null=New-Item $Out -ItemType Directory
$env:APPDATA=Join-Path $Out 'profile-qa51';$null=New-Item $env:APPDATA -ItemType Directory
$exe="$env:LOCALAPPDATA\Programs\Godot\4.7.2-Standard\Godot_v4.7.2-stable_win64_console.exe"
$a=@('--rendering-method','gl_compatibility','--resolution','1920x1080','--position','30,30')
if($Pack){$a+=@('--main-pack',(Resolve-Path $Pack).Path)}else{$a+=@('--path',(Resolve-Path $Root).Path)}
$a+=@('--quit-after','60000','--','--qa-case');if($Ending -eq 'paper'){$a+='--paper'}
[ordered]@{engine=$exe;cwd=(Get-Location).Path;args=$a;pack_sha256=$(if($Pack){(Get-FileHash (Resolve-Path $Pack).Path -Algorithm SHA256).Hash}else{$null});scope="application input replay, private test APPDATA"} | ConvertTo-Json -Depth 4 | Out-File -Encoding utf8 "$Out/command.json"
& $exe @a 2>&1 | Tee-Object "$Out\end.log"
if($LASTEXITCODE -ne 0){exit $LASTEXITCODE}
if(!(Select-String "$Out\end.log" -Pattern "FULL_JOURNEY_OK.*$Ending" -Quiet)){throw 'No end-to-end completion marker'}
if(Select-String "$Out\end.log" -Pattern 'SCRIPT ERROR:|PLAYER_JOURNEY_FAILED' -Quiet){throw 'Unexpected game script or journey error'}
