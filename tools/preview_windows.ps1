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
    if ($p.ExitCode -ne 0 -or $log -match 'ERROR:|Parse Error:') { throw "Inspect $out and $err" }
    if ($Name -eq 'capture' -and ($log -notmatch 'PREVIEW_OK: 18' -or $log -notmatch '1920.1080 @ 30 FPS')) {
        throw 'Incomplete or wrong-sized movie'
    }
}

function Write-PreviewMovie {
    # One complete performance from the 1804 score and the game's own foley.
    $inputs = @('-i','town.avi','-i','assets/sound/letter.ogg','-stream_loop','-1','-i','assets/sound/gutters.ogg','-stream_loop','-1','-i','assets/sound/on_glass.ogg')
    $indoors = 'between(t,21.5,32)+between(t,35.5,53)+between(t,56,59)'
    $layers = @(
        '[1:a]aresample=48000,volume=0.92,afade=t=out:st=64.35:d=1.5[score]',
        "[2:a]atrim=duration=65.9,volume='if($indoors,0.04,0.21)':eval=frame,afade=t=in:d=0.8,afade=t=out:st=64:d=1.9[street]",
        "[3:a]atrim=duration=65.9,volume='if($indoors,0.19,0.012)':eval=frame[room]"
    )
    $mix = '[score][street][room]'
    $i = 4
    foreach ($effect in @(@('page',18034,0.36),@('drawer',19633,0.32),@('dial',39733,0.38),@('drawer',41267,0.36),@('tape_leader',49970,0.46),@('ferry',53000,0.33),@('transmission',59000,0.36))) {
        $inputs += @('-i',('build/preview-audio/' + $effect[0] + '.wav'))
        $layers += "[$($i):a]aresample=48000,adelay=$($effect[1]):all=1,volume=$($effect[2])[s$i]"
        $mix += "[s$i]"
        $i++
    }
    $layers += $mix + 'amix=inputs=10:duration=first:normalize=0,alimiter=limit=0.91:level=false:latency=1[out]'
    & $encoder -nostdin -hide_banner -loglevel error @inputs -filter_complex ($layers -join ';') -map '0:v' -map '[out]' -vf 'scale=out_color_matrix=bt709:out_range=tv,format=yuv420p' -c:v libx264 -preset medium -crf 17 -colorspace bt709 -color_primaries bt709 -color_trc bt709 -threads 6 -c:a aac -b:a 224k -ar 48000 -movflags +faststart -t 65.9 Hollow-preview.mp4
    if ($LASTEXITCODE -ne 0) { throw 'Movie encoding failed' }
    & $encoder -nostdin -loglevel error -xerror -i Hollow-preview.mp4 -f null -
    if ($LASTEXITCODE -ne 0) { throw 'Movie decode failed' }
    Get-FileHash -Algorithm SHA256 -LiteralPath 'Hollow-preview.mp4'
}

Push-Location -LiteralPath $stage
try {
    Invoke-PreviewStage 'import' @('--headless','--editor','--import','--path','.') 240
    Invoke-PreviewStage 'capture' @('--path','.','--rendering-method','forward_plus','--audio-driver','Dummy','--disable-vsync','--fixed-fps','30','--write-movie','town.avi','--script','res://tools/preview.gd','--','--preview-foley') 900
    Write-PreviewMovie
} finally {
    Pop-Location
}
