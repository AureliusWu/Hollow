# Run serially. Keep the same monitor, driver and quality for both projects.
# -Project may be an imported v5.1.0 checkout. -Pack uses the matching editor
# to open an export instead. Both modes use the same external input script.
[CmdletBinding()]
param([string]$Godot="", [string]$Project="", [ValidateRange(1,100)][int]$Trials=10,
      [ValidatePattern("^[A-Za-z0-9_-]+$")][string]$Series=("run-"+(Get-Date -Format "yyyyMMdd-HHmmss")),
      [string]$Pack="", [switch]$Listen)
$ErrorActionPreference="Stop"
$root=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
$engine=& (Join-Path $root 'tools/find_godot.ps1') -Godot $Godot
if($Pack -and $Project){throw 'Use -Project or -Pack separately'}
if(!$Project){$Project=$root}
if($Pack){
    $Pack=(Get-Item -LiteralPath $Pack).FullName
    if([IO.Path]::GetExtension($Pack) -ne '.pck'){throw 'Choose a Godot .pck file'}
}
$Project=(Resolve-Path -LiteralPath $Project).Path
if(!(Test-Path -LiteralPath "$Project/project.godot")){throw 'Select a Godot project'}
$out=Join-Path $root ("build/qa60/qa51-"+$Series)
if(Test-Path -LiteralPath $out){throw "Select a fresh series name, already exists $out"}
$null=[IO.Directory]::CreateDirectory($out)
$script=Join-Path $root "tests/v51_input_route.gd"
$measured=@()
$old=@{}
foreach($key in @('APPDATA','HOLLOW_ROUTE_MODE','HOLLOW_MOVIE','HOLLOW_LIVE_CAPTURE','HOLLOW_ROUTE_DIR','HOLLOW_PROFILE_DOORS','HOLLOW_REVISIT')){
    $old[$key]=[Environment]::GetEnvironmentVariable($key,'Process')
}
try {
    $env:HOLLOW_ROUTE_MODE='normal'
    $env:HOLLOW_MOVIE=$null
    $env:HOLLOW_LIVE_CAPTURE=$null
    $env:HOLLOW_PROFILE_DOORS='1'
    $env:HOLLOW_REVISIT='1'
    $source=if($Pack){'--main-pack "'+$Pack+'"'}else{'--path "'+$Project+'"'}
    $argsLine='--windowed --resolution 1920x1080 --position 30,30 --rendering-method gl_compatibility '+$source+' --script "'+$script+'"'
    if(!$Listen){$argsLine+=' --audio-driver Dummy'}
    Write-Host "$engine / $source / $out"
    if($Pack){(Get-FileHash -LiteralPath $Pack).Hash | Set-Content -LiteralPath "$out/pack.sha256" -Encoding ascii}
    for($i=1;$measured.Count -lt $Trials -and $i -le ($Trials+5);$i++){
        $place=Join-Path $out "$i"
        $env:APPDATA=Join-Path $place 'profile'
        $env:HOLLOW_ROUTE_DIR=$place.Replace('\','/')
        $null=[IO.Directory]::CreateDirectory($env:APPDATA)
        $proc=Start-Process -WindowStyle Hidden -WorkingDirectory $Project -FilePath $engine -ArgumentList $argsLine -RedirectStandardError "$place\err.txt" -RedirectStandardOutput "$place\out.txt" -PassThru
        if(!$proc.WaitForExit(120000)){throw "Timed out in $place"}
        $proc.WaitForExit()
        $logs=@("$place/out.txt","$place/err.txt")
        if(Select-String -LiteralPath $logs -Pattern 'SCRIPT ERROR:|Parse Error:|ERROR:|WARNING:' -Quiet){throw "Engine diagnostic in $place"}
        if(Select-String -LiteralPath $logs -Pattern 'PLAYER_INTERRUPTED|ROUTE_FOCUS_LOST' -Quiet){
            Write-Warning "Discarding externally interrupted run $i, see $place"
            continue
        }
        if($proc.ExitCode -or !(Test-Path -LiteralPath "$place/route.json")){throw "Failed route in $place"}
        $r=Get-Content -Raw -Encoding UTF8 -LiteralPath "$place/route.json" | ConvertFrom-Json
        if($r.transitions.Count -ne 3 -or !$r.real_events -or $r.guidance -or $r.movie -or $r.window -ne '(1920, 1080)' -or $r.renderer -ne 'gl_compatibility' -or $r.walk_frames.shop.frames -le 0 -or $r.walk_frames.street.frames -le 0){throw "Unexpected sample $place"}
        $measured+=[pscustomobject]@{id=$i;version=$r.version;street_ms=$r.walk_frames.street.p95_ms;shop_ms=$r.walk_frames.shop.p95_ms;first_door_ms=$r.transitions[0].elapsed_ms;return_street_ms=$r.transitions[1].elapsed_ms;second_door_ms=$r.transitions[2].elapsed_ms;opening_ms=$r.opening_ms;secs=$r.wall_seconds}
        $measured|Export-Csv -LiteralPath "$out/summary.csv" -Encoding UTF8
        Write-Host ("Valid {0}/{1} first shop {2}ms" -f $measured.Count,$Trials,$measured[-1].first_door_ms)
    }
    if($measured.Count -ne $Trials){throw "Not enough uninterrupted trials in $out"}
    $measured|Format-Table
} finally {
    foreach($key in $old.Keys){[Environment]::SetEnvironmentVariable($key,$old[$key],'Process')}
}
