# One fresh, offline observation. No account, network, input capture or telemetry.
[CmdletBinding()]
param([string]$Game='', [switch]$Check)
$ErrorActionPreference='Stop'
$root=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
if(!$Game){$Game=Join-Path $root 'dist/Hollow-6.0.0-Windows-x64/Hollow.exe'}
$exe=Get-Item -LiteralPath $Game
if($exe.Name -ne 'Hollow.exe' -or $exe.VersionInfo.ProductVersion -ne '6.0.0.0'){throw 'Choose the v6.0.0 Hollow.exe'}
$pack=Get-Item -LiteralPath ([IO.Path]::ChangeExtension($exe.FullName,'pck'))
if($pack.Length -le 0){throw 'Hollow.pck is empty'}
$folder=Join-Path $root ('build/qa60/first-play-'+[guid]::NewGuid().ToString('N'))
if(Test-Path -LiteralPath $folder){throw 'Expected a fresh profile'}
Write-Host "Hollow $($exe.VersionInfo.ProductVersion)  /  $($exe.FullName)"
Write-Host "Private APPDATA  /  $folder"
if($Check){return}
$null=[IO.Directory]::CreateDirectory($folder)
$previous=$env:APPDATA
try {
    $env:APPDATA=$folder
    # Interactive player launch. Only the child inherits the disposable profile.
    $job=Start-Process -FilePath $exe.FullName -WorkingDirectory $exe.DirectoryName -PassThru
} finally {
    $env:APPDATA=$previous
}
$job.WaitForExit()
if($job.ExitCode){throw "Hollow exit $($job.ExitCode)"}
Write-Host '本次体验结束，记录只保留在本机的独立目录。'
