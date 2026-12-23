param([switch]$AfterSide,[string]$Tag='r1')
$ErrorActionPreference='Stop';[Console]::OutputEncoding=[Text.UTF8Encoding]::new()
$rc=Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$q=Join-Path $rc 'build\qa51'; $exe="$env:LOCALAPPDATA\Programs\Godot\4.7.2-Standard\Godot_v4.7.2-stable_win64_console.exe"
if($AfterSide){
 $deadline=(Get-Date).AddMinutes(3);$spin=0
 do { Start-Sleep -Seconds 1; $psg=@(Get-CimInstance Win32_Process -Filter "Name='Godot_v4.7.2-stable_win64.exe'"|Where-Object {$_.CommandLine -like '*qa-second-bell*route.gd*'}); if($psg.Count){$spin=0}else{$spin+=1} }while($spin -lt 4 -and (Get-Date) -lt $deadline)
 if($psg.Count){throw 'Side test still running; stop instead of sharing GPU.'}
}
function isolated([string]$tag){$env:APPDATA=Join-Path $q ($tag+'-profile');$null=New-Item $env:APPDATA -ItemType Directory -Force}
$status=Join-Path $q ($Tag+'-queue.log')
function step([string]$name,[scriptblock]$action) {
 $start=Get-Date;try {& $action|Out-Null; if($LASTEXITCODE -ne 0){throw "child exit $LASTEXITCODE"}; $line='OK'} catch {$line='FAILED '+$_.Exception.Message}
 "$name $line $($start.ToString('HH:mm:ss'))-$((Get-Date).ToString('HH:mm:ss'))"|Tee-Object -FilePath $status -Append
}
step 'normal' {& "$rc\tools\run_v51_input.ps1" -Root $rc -Session "$Tag-live"}
step 'resume' {& "$rc\tools\run_v51_input.ps1" -Root $rc -Session "$Tag-live" -Mode resume}
## MovieWriter fallback can have a silent audio bus; final release uses record-live.ps1 with live Master capture instead.
step 'movie' {& "$rc\tools\run_v51_input.ps1" -Root $rc -Session "$Tag-film" -Movie}
step 'transcode' {$movie=Join-Path $q ($Tag+'-film\raw.avi');$dest=Join-Path $q ($Tag+'-film\开场调查-连续实机.mp4');if(!(Test-Path $movie)){throw 'no raw movie'}; & ffmpeg -hide_banner -loglevel error -nostdin -i $movie -map 0:v -map '0:a?' -c:v libx264 -preset veryfast -crf 23 -pix_fmt yuv420p -c:a aac -b:a 96k -movflags +faststart -y $dest; if($LASTEXITCODE -ne 0){throw 'encode failure'}; & ffprobe -v error -show_entries 'format=duration,size:stream=codec_name,width,height,avg_frame_rate,nb_frames' -of json $dest|Out-File -Encoding utf8 (Join-Path $q ($Tag+'-film\probe.json'))}
step 'fixed-cameras' {& "$rc\tools\v51\fixed-shots.ps1" -Project $rc -CompareTag "$Tag-cameras"}
step 'atlas' {isolated "$Tag-atlas";& $exe --path $rc --rendering-method gl_compatibility --resolution 1280x720 --script 'res://tools/town_atlas/capture.gd' 2>&1|Out-File -Encoding utf8 "$q\$Tag-atlas.log";if($LASTEXITCODE -ne 0){throw 'atlas capture'};& "$rc\tools\town_atlas\compose.ps1" -AtlasDir "$rc\build\town-atlas"}
step 'reverse' {& "$rc\tools\run_v51_input.ps1" -Root $rc -Session "$Tag-reverse" -Mode reverse}
step 'normal2' {& "$rc\tools\run_v51_input.ps1" -Root $rc -Session "$Tag-live2"}
step 'normal3' {& "$rc\tools\run_v51_input.ps1" -Root $rc -Session "$Tag-live3"}
step 'controls' {$ctl="$q\controls";$env:H5Q_OUT=$ctl;$env:H5Q_PHASE=$Tag;$env:APPDATA="$ctl\profile-$Tag";$null=New-Item $env:APPDATA -ItemType Directory -Force;& $exe --path $rc --resolution 1280x720 --rendering-method gl_compatibility --audio-driver Dummy --script "$rc\tools\v51\controls_fixture.gd" --quit-after 4800 2>&1|Out-File "$ctl\$Tag.log" -Encoding utf8;if(!(Select-String "$ctl\$Tag.log" -Pattern 'QA_DONE checks=32 errors=false' -Quiet)){throw 'controls failed'}}
