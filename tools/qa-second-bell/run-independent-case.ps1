[CmdletBinding()]
param(
    [string]$Project=(Join-Path $PSScriptRoot '../..'),
    [string]$Engine="",
    [string]$Pack="",
    [string]$Driver = (Join-Path $PSScriptRoot 'route.gd')
)
$ErrorActionPreference='Stop'
$Project=(Resolve-Path -LiteralPath $Project).Path
$Engine=& (Join-Path $PSScriptRoot '../find_godot.ps1') -Godot $Engine
$Driver=(Resolve-Path -LiteralPath $Driver).Path
if(!(Test-Path -LiteralPath (Join-Path $Project 'project.godot'))){ throw 'Not a Godot project.' }
if($Pack){$Pack=(Resolve-Path -LiteralPath $Pack).Path}
$out=Join-Path $Project ('build/qa60/bell-'+[guid]::NewGuid().ToString('N'))
$copy=$Project
New-Item -ItemType Directory -Path $out|Out-Null
Write-Host "Evidence: $out"
$oldApp=$env:APPDATA; $oldOut=$env:H4I_OUT; $oldPhase=$env:H4I_PHASE
try {
  $env:H4I_OUT=$out; $env:APPDATA=Join-Path $out 'profile'
  New-Item -ItemType Directory -Path $env:APPDATA|Out-Null
  function Invoke-Exact([string[]]$Arguments,[string]$Label,[int]$Seconds) {
    $line=($Arguments|ForEach-Object {'"'+$_+'"'}) -join ' '
    $p=Start-Process -WorkingDirectory $out -FilePath $Engine -ArgumentList $line -WindowStyle Hidden -PassThru
    if(!$p.WaitForExit($Seconds*1000)) {
        $p.Kill(); $p.WaitForExit(); throw "$Label timed out after $Seconds seconds"
    }
    "$Label exit=$($p.ExitCode)" | Add-Content -Encoding UTF8 (Join-Path $out 'ind-status.txt')
    if($p.ExitCode -ne 0){throw "$Label failed (exit $($p.ExitCode)); see logs in $out"}
  }
  if(!$Pack){
    Invoke-Exact -Arguments @('--headless','--editor','--path',$copy,'--import','--log-file',(Join-Path $out 'import.log')) -Label 'import' -Seconds 240
    $source=@('--path',$copy)
  } else { $source=@('--main-pack',$Pack) }
  foreach($ph in 'first','resume','done') {
    $env:H4I_PHASE=$ph; $log=Join-Path $out ("ind-$ph.log")
    Invoke-Exact -Arguments ($source+@('--windowed','--resolution','1280x720','--rendering-method','gl_compatibility','--audio-driver','Dummy','--script',$Driver,'--log-file',$log)) -Label $ph -Seconds 225
    if(Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR:|ERROR:|WARNING:|PLAYER_INTERRUPTED' -Quiet){throw "Engine diagnostic in $log"}
    if(!(Select-String -LiteralPath $log -Pattern ("IQA_DONE phase="+$ph) -Quiet)){throw "$ph did not reach its checkpoint"}
  }
  Write-Host "Passed all three graphics processes. Logs, evidence screenshots and an isolated save are at $out."
} finally {
    $env:APPDATA=$oldApp; $env:H4I_OUT=$oldOut; $env:H4I_PHASE=$oldPhase
}
