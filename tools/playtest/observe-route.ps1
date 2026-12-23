param([Parameter(Mandatory=$true)][string]$Root,[Parameter(Mandatory=$true)][string]$Session,[string]$Pack='',[switch]$Record,[switch]$Field)
$ErrorActionPreference='Stop'
[Console]::OutputEncoding=[Text.UTF8Encoding]::new()
$rc=Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$q=Join-Path $rc 'build\loops'
$out=Join-Path $q $Session
if(Test-Path $out){throw "Choose a fresh session"}
$null=New-Item $out -ItemType Directory
$env:APPDATA=Join-Path $out 'profile-qa51'
$null=New-Item $env:APPDATA -ItemType Directory
$env:HOLLOW_ROUTE_MODE='normal';$env:HOLLOW_MOVIE='';$env:HOLLOW_ROUTE_DIR=$out.Replace('\','/')
if($Record){$env:HOLLOW_LIVE_CAPTURE=(Join-Path $rc 'tools\v51\live_frame_recorder.gd').Replace('\','/')}else{Remove-Item Env:HOLLOW_LIVE_CAPTURE -ErrorAction SilentlyContinue}
$source=[IO.File]::ReadAllText((Join-Path $rc 'tests\v51_input_route.gd'))
$anchor='        var report:='
if(!$source.Contains($anchor)){throw 'Input driver contract changed; inspect before adapting.'}
$extend=@'
        await _walk(Vector3(0,0,3.5))
        await _inspect(Vector3(0,1.25,5.6),"exit")
        await _walk(Vector3(0,0,2))
        await _walk(Vector3(2.65,0,-8))
        await _inspect(Vector3(4.85,1.2,-8),"enter_radio")
        await _look(Landmarks.RADIO_LOG)
        await _snap("09_radio_entrance")
        await _walk(Vector3(-0.52,0,0.5))
        await _look(Landmarks.RADIO_LOG)
        await _snap("10_radio_desk")
        await _inspect(Landmarks.RADIO_LOG,"log")
        await _snap("11_radio_log")
        await _click("继续",true)
        if not must(game.collected.has("log") and not game.guidance_enabled,"verified physical station log"):return
        await _snap("12_after_log")
'@
if($Field){
 $pre=@"
        var m:Control=game.find_child("SurveyMiniMap",true,false)
        if not must(m!=null and m.has_method("current_room_exit_caption"),"R2 minimap present"):return
        await dwell(18)
        var back:=str(m.call("current_room_exit_caption"))
        print("FIELD_MAP standing at ledger ",back)
        if not must(back=="出口 正后 5m","actual shop exit behind player: "+back):return
        await _look(Vector3(0,1.25,5.6))
        await dwell(18)
        var front:=str(m.call("current_room_exit_caption"))
        print("FIELD_MAP turn at same position ",front)
        if not must(front=="出口 正前 5m","actual shop exit after turning: "+front):return
        await _snap("08b_player_turns_to_exit")
"@
 $post=@"
        await _walk(Vector3(-0.5,0,2.0))
        await _walk(Vector3(4.3,0,2.0))
        await _walk(Vector3(4.3,0,-0.3))
        await _walk(Vector3(3.5,0,-0.3))
        await _walk(Vector3(3.5,0,-4.4))
        await _walk(Vector3(4.7,0,-4.4))
        await _look(Vector3(4.7,2.48,-5.51))
        await dwell(18)
        await _snap("13_wall_notice_world")
        await _inspect(Vector3(4.7,2.48,-5.51),"broadcast_notice")
        await _snap("14_wall_notice_read")
        await _click("继续",true)
        if not must(game.collected.has("broadcast_notice") and not game.guidance_enabled,"original wall notice physically read"):return
        print("FIELD_NOTICE_E_OK original id=broadcast_notice H=off")
"@
 $extend=$pre+[Environment]::NewLine+$extend+[Environment]::NewLine+$post
}
$source=$source.Replace($anchor,($extend+[Environment]::NewLine+$anchor))
$f=Join-Path $out 'route.gd'
[IO.File]::WriteAllText($f,$source,[Text.UTF8Encoding]::new($false))
$exe="$env:LOCALAPPDATA\Programs\Godot\4.7.2-Standard\Godot_v4.7.2-stable_win64_console.exe"
$a=@('--rendering-method','gl_compatibility','--resolution','1920x1080','--position','30,30')
if($Record){$a[3]='1280x720'}
if($Pack){$a+=@('--main-pack',(Resolve-Path $Pack).Path)}else{$a+=@('--path',(Resolve-Path $Root).Path)}
$a+=@('--script',$f,'--quit-after','10000')
& $exe @a 2>&1|Tee-Object "$out\input.log"
if($LASTEXITCODE -ne 0 -or !(Test-Path "$out\route.json")){throw 'Route failed; inspect input.log'}

if($Record){
 $m=[IO.File]::ReadAllText("$out\live-capture.json")|ConvertFrom-Json
 if($m.frames -lt 60 -or $m.wav_error -ne 0){throw 'Insufficient game/audio capture'}
 $offset=($m.first_frame_us/1000000).ToString('0.000000',[Globalization.CultureInfo]::InvariantCulture)
 & ffmpeg -loglevel error -hide_banner -nostdin -y -f concat -safe 1 -i "$out\frames\frames.ffconcat" -ss $offset -i "$out\game-master.wav" -map 0:v -map 1:a -c:v libx264 -preset veryfast -crf 24 -pix_fmt yuv420p -r 30 -c:a aac -b:a 96k -shortest -movflags +faststart "$out\走访怀声镇-告示到广播站-实机.mp4"
 if($LASTEXITCODE -ne 0){throw 'MP4 encode failed'}
 & ffprobe -v error -show_entries 'format=duration,size:stream=codec_name,width,height,avg_frame_rate,nb_frames' -of json "$out\走访怀声镇-告示到广播站-实机.mp4" |Out-File -Encoding utf8 "$out\probe.json"
}
