# PowerShell 7 on a Windows machine with Vulkan support and the 4.7.2 templates.
# Reserve headless mode for asset import. Baking core shaders needs Forward+.
param([Parameter(Mandatory)][string] $Godot)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$godotExe=(Get-Item -LiteralPath $Godot).FullName
$logs=Join-Path $root 'build/export-logs'
$target=Join-Path $root 'build/package'
[IO.Directory]::CreateDirectory($logs) | Out-Null
[IO.Directory]::CreateDirectory($target) | Out-Null

function Invoke-HollowBuild {
    param([string] $Stage,[string[]] $Options)
    $stdout=Join-Path $logs ($Stage+'.out.log')
    $stderr=Join-Path $logs ($Stage+'.err.log')
    $job=Start-Process -FilePath $godotExe -WorkingDirectory $root -ArgumentList $Options -WindowStyle Hidden -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    if(-not $job.WaitForExit(900000)){
        $job.Kill($true)
        throw "Godot $Stage timed out"
    }
    $job.WaitForExit()
    $errors=Select-String -LiteralPath $stdout,$stderr -Pattern '(^|\s)ERROR:|SCRIPT ERROR:|Parse Error:'
    if ($job.ExitCode -ne 0 -or $errors) {
        $errors | Select-Object -First 10 | Out-Host
        throw "Godot $Stage failed ($($job.ExitCode)). See $logs"
    }
    if ($Stage -eq 'export' -and -not (Select-String -LiteralPath $stdout -Pattern 'Vulkan .*Forward\+')) {
        throw 'The exporter did not initialise Vulkan Forward+.'
    }
    Write-Output "OK $Stage $([math]::Round(($job.ExitTime-$job.StartTime).TotalSeconds,1)) s"
}
Invoke-HollowBuild -Stage 'import' -Options @('--headless','--path','.','--editor','--import')
Invoke-HollowBuild -Stage 'export' -Options @('--path','.','--audio-driver','Dummy','--rendering-method','forward_plus','--rendering-driver','vulkan','--export-release','"Windows Desktop"','build/package/Game2.exe')
& (Join-Path $PSScriptRoot 'verify_bake.ps1') -Path (Join-Path $target 'Game2.pck')
