# Exercises the actual Windows export. New launches get a brand new APPDATA.
# Optional video capture reads the same packed data with the matching editor.
# -WarmCacheFrom copies only the GL shader cache from a previous local run.
[CmdletBinding()]
param([ValidateSet("main","before","after","street","reverse","movie")][string]$Route="street",
      [ValidatePattern("^[A-Za-z0-9_-]+$")][string]$Series=("review-"+(Get-Date -Format "yyyyMMdd-HHmmss")),
      [ValidatePattern("^[A-Za-z0-9_-]+$")][string]$WarmCacheFrom,
      [string]$Game="",[string]$Godot="",[string]$FFmpeg="ffmpeg",
      [ValidatePattern("^\d{3,4}x\d{3,4}$")][string]$Size="1280x720",
      [ValidateRange(60,10800)][int]$Timeout=1500)
$ErrorActionPreference="Stop"
$root=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
if(!$Game){$Game=Join-Path $root 'dist/Hollow-6.0.0-Windows-x64/Hollow.exe'}
$Game=(Get-Item -LiteralPath $Game).FullName
$pack=[IO.Path]::ChangeExtension($Game,'pck')
if(!(Test-Path -LiteralPath $pack)){throw "Missing $pack"}
$output=Join-Path $root "build/qa60/$Series"
if(Test-Path -LiteralPath $output){throw "Output already exists $output"}
$null=[IO.Directory]::CreateDirectory($output)
$previous=$env:APPDATA
$record=$Route -eq 'movie'
$target=$Game
$opts='--windowed --position 26,26 --rendering-method gl_compatibility --resolution '+$Size
$paths=@{main='--qa-case';before='--qa-case --qa-street';after='--qa-case --qa-street --paper --qa-after';street='--qa-street';reverse='--qa-street --paper';movie='--qa-street --street-movie'}
if($record){
    $target=& (Join-Path $root 'tools/find_godot.ps1') -Godot $Godot
    $encoder=(Get-Command $FFmpeg -CommandType Application).Source
    $pack=& (Join-Path $PSScriptRoot 'movie_pack.ps1') -Pack $pack -Folder $output -Size $Size
    $opts+=' --path "'+(Split-Path -Parent $pack)+'" --main-pack "'+$pack+'" --fixed-fps 30 --write-movie "'+$output+'/walk.avi"'
} else {
    $opts+=' --audio-driver Dummy'
}
function Invoke-HollowPlaythrough([string]$Name,[string]$TestArgs) {
    $argsLine=$opts+' --log-file "'+$output+'/'+$Name+'.log" -- '+$TestArgs
    $proc=Start-Process -FilePath $target -WorkingDirectory $output -WindowStyle Hidden -ArgumentList $argsLine -PassThru -RedirectStandardOutput "$output/$Name.out" -RedirectStandardError "$output/$Name.err"
    $proc.Id | Set-Content -LiteralPath "$output/$Name.pid"
    if(!$proc.WaitForExit($Timeout*1000)){throw "Timeout $output/$Name.log"}
    $proc.WaitForExit()
    $logs=Get-ChildItem -LiteralPath $output -File | Where-Object { $_.BaseName -eq $Name -and $_.Extension -in '.log','.out','.err' }
    if($proc.ExitCode -ne 0 -or (Select-String -LiteralPath $logs.FullName -Pattern 'SCRIPT ERROR:|Parse Error:|ERROR:|WARNING:|PLAYER_INTERRUPTED' -Quiet)){throw "Exit $($proc.ExitCode), inspect logs in $output"}
    $files=@(Get-ChildItem -LiteralPath $env:APPDATA -Recurse -Filter 'journey.json' -File)
    if($files.Count -ne 1){throw "Missing or duplicate report under $output"}
    $report=Get-Content -Raw -LiteralPath $files[0].FullName -Encoding utf8|ConvertFrom-Json
    if($report.version -ne '6.0.0' -or $report.display -ne 'Windows' -or $report.renderer -ne 'gl_compatibility' -or $report.exported -eq $record -or $report.movie -ne $record -or $report.movement_represses.Count){throw "Check report $output"}
    if(!$report.stages -or ($Name -ne "resume" -and $report.metres_walked -lt 100)){throw "Incomplete walk $output"}
    if($Route -in 'main','before','after'){
        $end=if($Route -eq 'after'){'end_paper'}else{'end_air'}
        if($report.main_count -ne 47 -or $report.ending -ne $end){throw 'Incomplete main case'}
    } elseif($report.main_count -ne 0){throw 'Street-only route advanced main case'}
    if($Route -eq 'main'){
        if($report.street_file.facts.Count){throw 'Main route required side facts'}
    } else {
        if($report.street_file.facts.Count -lt 21 -or $report.street_file.pins.Count -ne 2 -or @($report.street_file.decisions.psobject.Properties).Count -ne 3){throw 'Incomplete side case(s)'}
    }
    Copy-Item -LiteralPath $files[0].FullName -Destination "$output/$Name.json"
    [pscustomobject]@{test=$Name;exported=$report.exported;main=$report.main_count;side=$report.street_file.facts.Count;ending=$report.ending;metres=[Math]::Round($report.metres_walked,1);stages=$report.stages.Count;out=$output}
}
try {
    $env:APPDATA=Join-Path $output 'profile'
    $null=[IO.Directory]::CreateDirectory($env:APPDATA)
    if($WarmCacheFrom) {
        $prior=Join-Path $root "build/qa60/$WarmCacheFrom"
        $data='Godot/app_userdata/旧梦乡：广播里的人/shader_cache'
        $cache=Get-Item -LiteralPath (Join-Path $prior "profile/$data")
        $seeds=@(Get-ChildItem -LiteralPath $cache.FullName -Recurse -File -Filter '*.cache')
        if(!$seeds.Count -or !(Test-Path -LiteralPath "$prior/walk.json")){throw "No completed cache in $prior"}
        $verified=Get-Content -LiteralPath "$prior/walk.json" -Raw -Encoding UTF8 | ConvertFrom-Json
        if($verified.version -ne '6.0.0' -or $verified.renderer -ne 'gl_compatibility'){throw 'Incompatible shader cache'}
        foreach($seed in $seeds){
            if($seed.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Linked file in shader cache'}
            $relative=$seed.FullName.Substring($cache.FullName.Length+1)
            $copy=Join-Path $env:APPDATA "$data/$relative"
            $null=[IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($copy))
            Copy-Item -LiteralPath $seed.FullName -Destination $copy
        }
        "$WarmCacheFrom $($seeds.Count)" | Set-Content -LiteralPath "$output/cache-source.txt" -Encoding ascii
    }
    $first=Invoke-HollowPlaythrough 'walk' $paths[$Route]
    $first
    if($Route -in 'street','reverse'){
        Invoke-HollowPlaythrough 'resume' ($paths[$Route]+' --qa-resume')
        $initial=Get-Content "$output/walk.json" -Raw -Encoding utf8 |ConvertFrom-Json
        $restored=Get-Content "$output/resume.json" -Raw -Encoding utf8 |ConvertFrom-Json
        if(($initial.street_file|ConvertTo-Json -Depth 10 -Compress) -ne ($restored.street_file|ConvertTo-Json -Depth 10 -Compress)){throw 'Street file changed across relaunch'}
    }
    if($record){
        & (Join-Path $PSScriptRoot 'movie_pack.ps1') -Video "$output/walk.avi" -Size $Size
        & $encoder -hide_banner -loglevel error -nostdin -n -i "$output/walk.avi" -map 0:v:0 -map 0:a:0 -c:v libx264 -pix_fmt yuv420p -crf 19 -preset fast -c:a aac -b:a 160k -movflags +faststart "$output/walk.mp4"
        if($LASTEXITCODE){throw 'Movie encoding failed'}
        & $encoder -hide_banner -nostdin -xerror -i "$output/walk.mp4" -af volumedetect -f null - 2> "$output/movie.txt"
        if($LASTEXITCODE -or !(Select-String -LiteralPath "$output/movie.txt" -Pattern 'max_volume: -?(\d|[1-4]\d)\.' -Quiet)){throw 'Check audio or decoding in movie.txt'}
        Write-Host "Movie $output/walk.mp4"
    }
} finally {
    $env:APPDATA=$previous
}
