[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string]$Project,
    [string]$Engine = "$env:LOCALAPPDATA\Programs\Godot\4.7.2-Standard\Godot_v4.7.2-stable_win64.exe",
    [string]$Driver = (Join-Path $PSScriptRoot 'route.gd')
)
$ErrorActionPreference='Stop'
$Project=(Resolve-Path -LiteralPath $Project).Path
$Engine=(Resolve-Path -LiteralPath $Engine).Path
$Driver=(Resolve-Path -LiteralPath $Driver).Path
if(!(Test-Path -LiteralPath (Join-Path $Project 'project.godot'))){ throw 'Not a Godot project.' }
$out=Join-Path ([IO.Path]::GetTempPath()) ('Hollow-v4-gamecheck-'+[guid]::NewGuid().ToString('N'))
$copy=Join-Path $out 'candidate'
New-Item -ItemType Directory -Path $out|Out-Null
Write-Host "Evidence: $out"
& robocopy $Project $copy /E /XD (Join-Path $Project '.git') (Join-Path $Project 'build') (Join-Path $Project 'dist') (Join-Path $Project '.godot\editor') /R:0 /W:0 /NFL /NDL /NJH /NJS /NP
if($LASTEXITCODE -gt 7){throw "Candidate copy failed: $LASTEXITCODE"}
$oldApp=$env:APPDATA; $oldOut=$env:H4I_OUT; $oldPhase=$env:H4I_PHASE
try {
  $env:H4I_OUT=$out; $env:APPDATA=Join-Path $out 'profile'
  New-Item -ItemType Directory -Path $env:APPDATA|Out-Null
  function Invoke-Exact([string[]]$Arguments,[string]$Label,[int]$Seconds) {
    $line=($Arguments|ForEach-Object {'"'+$_+'"'}) -join ' '
    $p=Start-Process -FilePath $Engine -ArgumentList $line -WindowStyle Hidden -PassThru
    if(!$p.WaitForExit($Seconds*1000)) {
        $p.Kill(); $p.WaitForExit(); throw "$Label timed out after $Seconds seconds"
    }
    "$Label exit=$($p.ExitCode)" | Add-Content -Encoding UTF8 (Join-Path $out 'ind-status.txt')
    if($p.ExitCode -ne 0){throw "$Label failed (exit $($p.ExitCode)); see logs in $out"}
  }
  Invoke-Exact -Arguments @('--headless','--editor','--path',$copy,'--import','--log-file',(Join-Path $out 'import.log')) -Label 'import' -Seconds 240
  foreach($ph in 'first','resume','done') {
    $env:H4I_PHASE=$ph; $log=Join-Path $out ("ind-$ph.log")
    Invoke-Exact -Arguments @('--path',$copy,'--resolution','1280x720','--rendering-method','gl_compatibility','--audio-driver','Dummy','--script',$Driver,'--log-file',$log) -Label $ph -Seconds 225
    if(!(Select-String -LiteralPath $log -Pattern ("IQA_DONE phase="+$ph) -Quiet)){throw "$ph did not reach its checkpoint"}
  }
  Write-Host "Passed all three graphics processes. Logs, evidence screenshots and an isolated save are at $out."
} finally {
    $env:APPDATA=$oldApp; $env:H4I_OUT=$oldOut; $env:H4I_PHASE=$oldPhase
}
