# PowerShell 7 on a Windows machine with Vulkan support and 4.7.2 templates.
# A headless import is safe. Baking the core shaders needs a Forward+ device.
param([Parameter(Mandatory)][string] $Godot,[string] $MsvcTemplate,[switch] $ParallelBake)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$godotExe=(Get-Item -LiteralPath $Godot).FullName
# The official _console file is a launcher. Direct our process-local limit
# to the matching editor rather than to the launcher waiting for that editor.
$baker=$godotExe
if (!$ParallelBake -and $godotExe -match '_console\.exe$') {
    $editor=$godotExe -replace '_console\.exe$','.exe'
    if (Test-Path -LiteralPath $editor -PathType Leaf) { $baker=$editor }
}
$logs=Join-Path $root 'build/export-logs'
$target=Join-Path $root 'build/package'
[IO.Directory]::CreateDirectory($logs) | Out-Null
[IO.Directory]::CreateDirectory($target) | Out-Null
$runId=[guid]::NewGuid().ToString('N')
$preset='"Windows Desktop"'
if ($MsvcTemplate) {
    $template=(Get-Item -LiteralPath $MsvcTemplate).FullName
    $toolchain=Join-Path $root 'build/toolchain'
    [IO.Directory]::CreateDirectory($toolchain) | Out-Null
    $expected=Join-Path $toolchain 'windows-msvc.exe'
    if ($template -ne $expected) { Copy-Item -LiteralPath $template -Destination $expected -Force }
    if ((Get-FileHash -LiteralPath $template).Hash -ne (Get-FileHash -LiteralPath $expected).Hash) { throw 'Staged MSVC template differs' }
    $preset='"Windows Desktop MSVC"'
}

function Invoke-HollowBuild {
    param([string] $Stage,[string[]] $Options,[int]$Attempt=0)
    $name=if($Attempt){ "export-$runId-$Attempt" }else{ $Stage }
    $stdout=Join-Path $logs ($name+'.out.log')
    $stderr=Join-Path $logs ($name+'.err.log')
    $program=if ($Attempt) { $baker } else { $godotExe }
    $job=Start-Process -FilePath $program -WorkingDirectory $root -ArgumentList $Options -WindowStyle Hidden -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    if ($Attempt -and !$ParallelBake) {
        # Only this freshly started export process. Keep the first CPU
        # already available to it. Neither import nor the game is restricted.
        try {
            $allowed=$job.ProcessorAffinity.ToInt64()
            if ($allowed -ne 0) {
                $job.ProcessorAffinity=[IntPtr]($allowed -band (-$allowed))
                Write-Host "Vulkan export process $($job.Id), affinity mask $($job.ProcessorAffinity)"
            }
        } catch {
            Write-Warning "Could not narrow the exporter CPU mask. Keeping the system scheduler. $($_.Exception.Message)"
        }
    }
    if(-not $job.WaitForExit(900000)){
        $job.Kill($true)
        throw "Godot $Stage timed out"
    }
    $job.WaitForExit()
    $errors=Select-String -LiteralPath $stdout,$stderr -Pattern '(^|\s)ERROR:|SCRIPT ERROR:|Parse Error:'
    # Official MinGW builds can fail during concurrent Vulkan compilation.
    # Only retry the specific Windows exit code. A script or parse error is
    # always terminal. Never use output from a terminated process.
    if ($Attempt -in 1,2 -and $job.ExitCode -eq -1073740940 -and -not $errors) {
        Write-Warning "Godot exited with 0xC0000374. Discarding attempt $Attempt. Diagnostics in $logs/$name.*.log"
        return $false
    }
    if ($job.ExitCode -ne 0 -or $errors) {
        $errors | Select-Object -First 10 | Out-Host
        throw "Godot $name failed ($($job.ExitCode)). See $logs"
    }
    if ($Attempt -and -not (Select-String -LiteralPath $stdout -Pattern 'Vulkan .*Forward\+')) {
        throw 'The exporter did not initialise Vulkan Forward+.'
    }
    Write-Host "OK $name $([math]::Round(($job.ExitTime-$job.StartTime).TotalSeconds,1)) s"
    return $true
}

$null=Invoke-HollowBuild -Stage 'import' -Options @('--headless','--path','.','--editor','--import')
$null=Invoke-HollowBuild -Stage 'palette-check' -Options @('--headless','--path','.','--fixed-fps','60','--script','res://tools/build_palette.gd','--','--check')
if (-not (Select-String -LiteralPath (Join-Path $logs 'palette-check.out.log') -SimpleMatch 'PALETTE_OK:')) {
    throw 'Cannot confirm the Windows shader and material catalog.'
}
foreach ($attempt in 1..3) {
    $relative="build/export-stage/$runId-$attempt"
    $stageDir=Join-Path $root $relative
    [IO.Directory]::CreateDirectory($stageDir) | Out-Null
    # Avoid rendering editor frames while packaging. Forward+ remains active
    # for the baker and verify_bake.ps1 checks the cache in the finished PCK.
    $flags=@('--path','.','--audio-driver','Dummy','--rendering-method','forward_plus','--rendering-driver','vulkan','--disable-render-loop','--export-release',$preset,"$relative/Game2.exe")
    if (-not (Invoke-HollowBuild -Stage 'export' -Options $flags -Attempt $attempt)) { continue }
    $app=Get-Item -LiteralPath (Join-Path $stageDir 'Game2.exe')
    $version=(Select-String -LiteralPath (Join-Path $root 'project.godot') -Pattern '^config/version="([0-9.]+)"$').Matches.Groups[1].Value
    if (!$version -or $app.VersionInfo.ProductVersion -ne "$version.0") { throw 'Export version mismatch' }
    & (Join-Path $PSScriptRoot 'verify_bake.ps1') -Path (Join-Path $stageDir 'Game2.pck')
    foreach ($file in 'Game2.exe','Game2.pck') {
        $source=Join-Path $stageDir $file
        $destination=Join-Path $target $file
        Copy-Item -LiteralPath $source -Destination $destination -Force
        if ((Get-FileHash -LiteralPath $source).Hash -ne (Get-FileHash -LiteralPath $destination).Hash) { throw "Failed to stage $file" }
    }
    Write-Host "WINDOWS_EXPORT_OK: $version $preset ($runId, attempt $attempt)"
    return
}
throw 'No complete Windows export'
