# Optional local GPU regression. Give every run a new executable name as
# well as new player data. Do not erase the user's or driver's shader cache.
param(
    [ValidateRange(1,20)][int]$Runs=3,
    [ValidateRange(100,350)][int]$Frames=148,
    [ValidateSet('vulkan','opengl3','opengl3_angle')][string]$Driver='vulkan'
)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$source=Join-Path $root 'build/package'
$session='HollowQA-'+[guid]::NewGuid().ToString('N').Substring(0,12)
$folder=Join-Path $root "build/windows-startup/$session"
$null=New-Item -ItemType Directory -Path $folder
$results=@()
foreach ($run in 1..$Runs) {
    $label="$session-$run"
    $profile=Join-Path $env:APPDATA "Godot/app_userdata/$label"
    if(Test-Path -LiteralPath $profile){throw 'Reused test profile'}
    foreach($type in 'exe','pck'){
        $src=Join-Path $source "Game2.$type"
        $dest=Join-Path $folder "$label.$type"
        Copy-Item -LiteralPath $src -Destination $dest
        if((Get-FileHash -LiteralPath $dest).Hash -ne (Get-FileHash -LiteralPath $src).Hash){throw 'Test package mismatch'}
    }
    $settings="[application]`nconfig/name=`"$label`"`n"
    Set-Content -LiteralPath (Join-Path $folder 'override.cfg') -Value $settings -Encoding utf8
    $out=Join-Path $folder "$label.out.log"
    $err=Join-Path $folder "$label.err.log"
    $renderer=if ($Driver -eq 'vulkan'){'forward_plus'}else{'gl_compatibility'}
    $params=@('--resolution','1280x720','--rendering-method',$renderer,'--rendering-driver',$Driver,
        '--audio-driver','Dummy','--fixed-fps','60','--quit-after',"$Frames",'--','--qa-journey')
    $program=Join-Path $folder "$label.exe"
    $job=Start-Process -FilePath $program -WorkingDirectory $folder -ArgumentList $params -PassThru -WindowStyle Hidden -RedirectStandardOutput $out -RedirectStandardError $err
    if(-not $job.WaitForExit(120000)){
        $job.Kill()
        $job.WaitForExit()
        throw "Startup or shutdown timed out. Review $out and $err"
    }
    $job.WaitForExit()
    $rows=Get-Content -LiteralPath $out,$err -Encoding utf8
    $steps=@($rows|Select-String 'PLAYER_WALK:').Count
    if ($job.ExitCode -ne 0 -or $steps -lt 1 -or !($rows -match '01_arrival') -or !($rows -match 'EXPORTED_JOURNEY:') -or
            ($rows -match 'SCRIPT ERROR:|(^|\s)ERROR:|Parse Error:|_FAILED:')) {throw "Street entry failed. Review $out and $err"}
    if (!(Test-Path -LiteralPath $profile)) {throw 'The isolated test profile was not created'}
    $results+=[pscustomobject]@{name=$label;driver=$Driver;frames=$Frames;steps=$steps;exit_code=$job.ExitCode
        duration_ms=[Math]::Round(($job.ExitTime-$job.StartTime).TotalMilliseconds)
        exe=(Get-FileHash -LiteralPath $program).Hash;pck=(Get-FileHash -LiteralPath "$folder/$label.pck").Hash}
    $results|ConvertTo-Json -AsArray|Set-Content -LiteralPath "$folder/results.json" -Encoding utf8
}
Write-Output "STARTUP_OK: $Runs separate profiles and program names, $Frames frames, $Driver. Results in $folder"
