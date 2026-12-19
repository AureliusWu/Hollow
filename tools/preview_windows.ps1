# Capture in a new project copy so Movie Maker can use a native 1080p viewport
# independently of the game's normal startup size and its user's save files.
param(
    [Parameter(Mandatory)][string]$Godot,
    [Parameter(Mandatory)][string]$FFmpeg,
    [Parameter(Mandatory)][string]$Workspace
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$game = (Resolve-Path -LiteralPath $Godot).Path
$encoder = (Resolve-Path -LiteralPath $FFmpeg).Path
if (Test-Path -LiteralPath $Workspace) { throw 'Choose an unused preview directory' }
$stage = (New-Item -Path $Workspace -ItemType Directory).FullName
foreach ($dir in 'assets','scripts','scenes') {
    Copy-Item -LiteralPath (Join-Path $root $dir) -Recurse -Destination $stage
}
# Seed from the project's imported assets when available. A real import
# below still checks this isolated copy and reimports anything out of date.
$cached=Join-Path $root '.godot/imported'
if (Test-Path -LiteralPath $cached) {
    $cacheRoot=New-Item -Path (Join-Path $stage '.godot') -ItemType Directory
    Copy-Item -LiteralPath $cached -Recurse -Destination $cacheRoot.FullName
}
$movie = New-Item -Path (Join-Path $stage 'tools') -ItemType Directory
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'preview.gd') -Destination $movie.FullName
$cfg = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $root 'project.godot')
$cfg = $cfg.Replace('viewport_width=1280','viewport_width=1920').Replace('viewport_height=720','viewport_height=1080')
$cfg += [Environment]::NewLine + '[editor]' + [Environment]::NewLine + 'movie_writer/video_quality=0.95'
Set-Content -LiteralPath (Join-Path $stage 'project.godot') -Value $cfg -Encoding utf8NoBOM

function Invoke-PreviewStage([string]$Name, [string[]]$Flags, [int]$Limit) {
    $out = Join-Path $stage "$Name.out.log"
    $err = Join-Path $stage "$Name.err.log"
    $p = Start-Process -FilePath $game -WindowStyle Hidden -PassThru -WorkingDirectory $stage -ArgumentList $Flags -RedirectStandardOutput $out -RedirectStandardError $err
    if (-not $p.WaitForExit(1000*$Limit)) { $p.Kill(); throw "Timeout during $Name" }
    $p.WaitForExit()
    $log = (Get-Content -LiteralPath $out,$err -Encoding UTF8) -join " "
    if ($p.ExitCode -ne 0 -or $log -match 'ERROR:|Parse Error:') { throw "Godot $Name exited $($p.ExitCode). Inspect $out and $err" }
    if ($Name -eq 'capture' -and ($log -notmatch 'PREVIEW_OK: 24 shots, 2088 frames' -or $log -notmatch '1920.1080 @ 30 FPS')) {
        throw 'Incomplete or wrong-sized movie'
    }
}

function Write-PreviewMovie {
    # One complete performance from the 1804 score and the game's own foley.
    $inputs = @('-i','town.avi','-i','assets/sound/coil.ogg','-stream_loop','-1','-i','assets/sound/gutters.ogg','-stream_loop','-1','-i','assets/sound/on_glass.ogg')
    $indoors = 'between(t,15.8,20.2)+between(t,22.3,29.4)+between(t,31.1,56.8)+between(t,62.1,64.2)'
    $layers = @(
        '[1:a]aresample=48000,volume=0.89,adelay=2820:all=1,apad=whole_dur=69.6,afade=t=out:st=67.4:d=1.38[score]',
        "[2:a]atrim=duration=69.6,volume='if($indoors,0.04,0.21)':eval=frame,afade=t=in:d=0.8,afade=t=out:st=67.6:d=2[street]",
        "[3:a]atrim=duration=69.6,volume='if($indoors,0.19,0.012)':eval=frame,afade=t=out:st=67.6:d=2[room]"
    )
    $mix = '[score][street][room]'
    $i = 4
    $effects = @(
        @('page',13100,0.32), @('drawer',14340,0.28), @('plug',21490,0.28),
        @('page',34000,0.28), @('dial',34333,0.33), @('dial',34566,0.33),
        @('dial',34800,0.33), @('dial',35033,0.33), @('drawer',35368,0.34),
        @('tape_leader',47770,0.46), @('paper_cut',50533,0.54), @('paper_cut',51167,0.54),
        @('paper_cut',51833,0.54), @('bell0',53100,0.48), @('plug',54133,0.36),
        @('dial',54867,0.22), @('plug',55500,0.36), @('bell1',55500,0.49),
        @('ferry',56800,0.33), @('ferry',59800,0.30), @('transmission',64200,0.35)
    )
    foreach ($effect in $effects) {
        $inputs += @('-i',('build/preview-audio/' + $effect[0] + '.wav'))
        $layers += "[$($i):a]aresample=48000,adelay=$($effect[1]):all=1,volume=$($effect[2])[s$i]"
        $mix += "[s$i]"
        $i++
    }
    $layers += $mix + "amix=inputs=$($effects.Count+3):duration=first:normalize=0,alimiter=limit=0.91:level=false:latency=1[out]"
    & $encoder -nostdin -hide_banner -loglevel error @inputs -filter_complex ($layers -join ';') -map '0:v' -map '[out]' -vf 'scale=out_color_matrix=bt709:out_range=tv,format=yuv420p' -c:v libx264 -preset medium -crf 17 -colorspace bt709 -color_primaries bt709 -color_trc bt709 -threads 6 -c:a aac -b:a 224k -ar 48000 -movflags +faststart -metadata 'title=旧梦乡 · 广播里的人   3.0.0' -metadata 'comment=In-engine montage. Score adapted from Chinese Popular Airs No. I, John Barrow, Travels in China (1804), p.318.' -t 69.6 Hollow-preview.mp4
    if ($LASTEXITCODE -ne 0) { throw 'Movie encoding failed' }
    & $encoder -nostdin -loglevel error -xerror -i Hollow-preview.mp4 -f null -
    if ($LASTEXITCODE -ne 0) { throw 'Movie decode failed' }
    Get-FileHash -Algorithm SHA256 -LiteralPath 'Hollow-preview.mp4'
}

Push-Location -LiteralPath $stage
try {
    Invoke-PreviewStage 'import' @('--headless','--editor','--import','--path','.') 240
    Invoke-PreviewStage 'capture' @('--path','.','--rendering-method','forward_plus','--audio-driver','Dummy','--disable-vsync','--fixed-fps','30','--write-movie','town.avi','--script','res://tools/preview.gd','--','--preview-foley','--preview-stills') 900
    if (@(Get-ChildItem -LiteralPath 'build/preview-stills' -Filter '*.png').Count -ne 24) { throw 'Incomplete shot list' }
    Write-PreviewMovie
} finally {
    Pop-Location
}
