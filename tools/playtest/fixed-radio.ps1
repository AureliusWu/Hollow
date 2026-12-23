param([string]$Root,[string]$Session,[string]$Pack)
$ErrorActionPreference='Stop'
$rc=Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$out=Join-Path "$rc\build\loops" $Session
if(Test-Path $out){throw 'Output must be fresh'}
New-Item $out -ItemType Directory |Out-Null
$env:APPDATA=Join-Path $out 'profile-qa51'; New-Item $env:APPDATA -ItemType Directory|Out-Null
$f="$out\camera.gd"
$src=[IO.File]::ReadAllText("$Root\tests\capture_visuals.gd").Replace('res://build/visual-captures',$out.Replace('\','/'))
$start=$src.IndexOf('    if not await _snap(game')
$end=$src.IndexOf('func _snap(',$start)
if($start -lt 0 -or $end -le $start){throw 'contract changed'}
$only="    if not await _snap(game, player, camera, `"04_radio`", `"radio`", Vector3(0.5,1.01,3.0), Vector3(0,1.5,-3.0)):`n        return`n    if not await _snap(game, player, camera, `"11_radio_notice`", `"radio`", Vector3(3.25,1.01,-4.15), Vector3(4.70,2.48,-5.51)):`n        return`n    if not await _snap(game, player, camera, `"02_shop`", `"shop`", Vector3(-0.5,1.01,3.0), Vector3(-3.6,1.55,-0.8)):`n        return`n    if not await _snap(game, player, camera, `"10_shop_counter`", `"shop`", Vector3(-1.6,1.01,0.35), Vector3(-1.8,1.18,-1.60)):`n        return`n    if not await _snap(game, player, camera, `"13_cooler`", `"shop`", Vector3(3.2,1.01,1.75), Vector3(4.8,1.2,-1.055)):`n        return`n    print(`"FIXED_RADIO_OK`")`n    quit(0)`n`n"
[IO.File]::WriteAllText($f,($src.Substring(0,$start)+$only+$src.Substring($end)),[Text.UTF8Encoding]::new($false))
$exe="$env:LOCALAPPDATA\Programs\Godot\4.7.2-Standard\Godot_v4.7.2-stable_win64_console.exe"
$target=if($Pack){@('--main-pack',(Resolve-Path $Pack).Path)}else{@('--path',$Root)}
& $exe @target --rendering-method gl_compatibility --resolution 1920x1080 --position 30,30 --script $f 2>&1|Tee-Object "$out\game.log"
if($LASTEXITCODE -ne 0 -or !(Test-Path "$out\04_radio.png")){throw 'Fixed capture failed'}