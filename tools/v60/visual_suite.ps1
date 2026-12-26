# Run from an imported checkout with an actual Windows display. No player saves.
[CmdletBinding()]
param([string]$Godot='',
      [ValidateSet("matrix","scenery","cycles","edges","mix","all")][string]$Suite="all",
      [ValidatePattern('^\d{3,4}x\d{3,4}$')][string[]]$Sizes=@('640x360','800x600','960x540','1280x720','1920x1080'))
$ErrorActionPreference='Stop'
$root=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
$engine=& (Join-Path $root 'tools/find_godot.ps1') -Godot $Godot
$dir=Join-Path $root ('build/qa60/visual-'+[guid]::NewGuid().ToString('N'))
$previous=$env:APPDATA
Write-Host "Logs $dir"
function Invoke-HollowDisplayTest([string]$Script,[string]$Size,[string]$Pass) {
    $out=Join-Path $dir "$Script-$Size"
    $env:APPDATA=Join-Path $out 'profile'
    $null=[IO.Directory]::CreateDirectory($env:APPDATA)
    $argsLine='--windowed --position 40,35 --resolution '+$Size+' --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60'
    if($Script -eq 'v60_mixer'){$argsLine='--display-driver headless --audio-driver WASAPI'}
    $argsLine+=' --path "'+$root+'" --script res://tests/'+$Script+'.gd -- --proof'
    $job=Start-Process -FilePath $engine -WorkingDirectory $root -WindowStyle Hidden -ArgumentList $argsLine -PassThru -RedirectStandardOutput "$out/out.log" -RedirectStandardError "$out/err.log"
    if(!$job.WaitForExit(360000)){throw "Timed out, check $out"}
    $job.WaitForExit()
    $lines=@(Get-Content -LiteralPath "$out/out.log","$out/err.log" -Encoding UTF8)
    $diagnostics=$lines|Select-String 'ERROR:|WARNING:|Parse Error:|^FAILED |^AIM |^PLAYER_INTERRUPTED'
    $verdict=$lines|Select-String $Pass
    if($job.ExitCode -or $diagnostics -or !$verdict){throw "Test failed, inspect $out ($($job.ExitCode)) $($diagnostics|Select-Object -First 1)"}
    if($Script -eq 'v60_mixer'){
        if(!($lines -match '^V60_AUDIO WASAPI silent master=true')){throw "Unexpected audio device in $out"}
    } elseif(!($lines -match '^OpenGL API')) {throw "Missing renderer in $out"}
    $entry=[pscustomobject]@{suite=$Script;size=$Size;verdict=($verdict.Line -join ', ');exit=$job.ExitCode}
    $entry|Export-Csv -LiteralPath "$dir/results.csv" -Encoding utf8 -Append
    Write-Host "$Script $Size  $($entry.verdict)"
}
try {
    if($Suite -in 'cycles','all'){
        Invoke-HollowDisplayTest 'v60_cycles' '1280x720' '^V60_CYCLES round_trips=20 .*failures=0$'
    }
    if($Suite -in 'scenery','all'){
        Invoke-HollowDisplayTest 'v60_field' '1000x600' '^V60_FIELD views=\d+ failed=0$'
        Invoke-HollowDisplayTest 'title' '1280x720' '^TITLE_VIEW_OK:'
        Invoke-HollowDisplayTest 'passage' '1280x720' '^PASSAGE_OK:'
    }
    if($Suite -in 'edges','all'){
        Invoke-HollowDisplayTest 'v60_edges' '960x540' '^V60_EDGES checks=\d+ failures=0$'
        Invoke-HollowDisplayTest 'v60_close' '960x540' '^V60_CLOSE checks=\d+ failures=0$'
    }
    if($Suite -in 'matrix','all'){
        foreach($size in $Sizes){
            Invoke-HollowDisplayTest 'v60_access' $size '^V60_ACCESS .*failures=0$'
            Invoke-HollowDisplayTest 'v60_cases' $size '^V60_CASES .*failures=0 '
        }
    }
    if($Suite -in 'mix','all'){
        Invoke-HollowDisplayTest 'v60_mixer' 'WASAPI' '^V60_METER checks=\d+ failures=0$'
    }
} finally {
    $env:APPDATA=$previous
}
