param([string]$Root,[string]$Case='video681',[string]$Pack='')
$ErrorActionPreference='Stop';[Console]::OutputEncoding=[Text.UTF8Encoding]::new()
$rc=Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$q=Join-Path $rc 'build\qa51';$out=Join-Path $q $Case
$env:APPDATA=Join-Path $q ($Case+'-profile')
if(Test-Path $out){throw 'Refuse to mix recordings'}
$null=New-Item $env:APPDATA -ItemType Directory -Force
$env:HOLLOW_ROUTE_DIR=$out.Replace('\','/');$env:HOLLOW_ROUTE_MODE='normal';$env:HOLLOW_LIVE_CAPTURE=(Join-Path $rc 'tools\v51\live_frame_recorder.gd').Replace('\','/')
$exe="$env:LOCALAPPDATA\Programs\Godot\4.7.2-Standard\Godot_v4.7.2-stable_win64_console.exe"
$a=@('--rendering-method','gl_compatibility','--resolution','1280x720','--position','30,30')
if($Pack){$a+=@('--main-pack',$Pack)}else{$a+=@('--path',$Root)}
$a+=@('--script',(Join-Path $rc 'tests\v51_input_route.gd'),'--quit-after','7500')
New-Item $out -ItemType Directory|Out-Null
try { & $exe @a 2>&1 |Tee-Object "$out\live.log"; $gameExit=$LASTEXITCODE } finally { Remove-Item Env:HOLLOW_LIVE_CAPTURE -ErrorAction SilentlyContinue }
if($gameExit -ne 0 -or !(Test-Path "$out\live-capture.json")){throw 'No live capture metadata'}
$m=Get-Content "$out\live-capture.json" -Raw -Encoding UTF8|ConvertFrom-Json
if($m.frames -lt 60 -or $m.wav_error -ne 0){throw 'Insufficient captured frames/audio'}
$offset=($m.first_frame_us/1000000).ToString('0.000000',[Globalization.CultureInfo]::InvariantCulture)
& ffmpeg -loglevel error -hide_banner -nostdin -y -f concat -safe 1 -i "$out\frames\frames.ffconcat" -ss $offset -i "$out\game-master.wav" -map 0:v -map 1:a -c:v libx264 -preset veryfast -crf 22 -pix_fmt yuv420p -r 30 -c:a aac -b:a 128k -shortest -movflags +faststart "$out\怀声镇-镇口到赊账簿-连续游戏录屏.mp4"
if($LASTEXITCODE -ne 0){throw 'MP4 encode failed'}
& ffprobe -v error -show_entries 'format=duration,size:stream=codec_name,width,height,avg_frame_rate,nb_frames' -of json "$out\怀声镇-镇口到赊账簿-连续游戏录屏.mp4" |Out-File -Encoding utf8 "$out\probe.json"
