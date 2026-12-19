# Install only on a disposable GitHub-hosted Windows runner. Local packaging never
# registers software on a developer's machine.
param([Parameter(Mandatory)][string] $Msi)
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:HOLLOW_RUNNER_KIND -ne 'github-hosted' -or $env:RUNNER_OS -ne 'Windows') {
    throw 'Run the installation lifecycle on a disposable hosted Windows runner only.'
}
$msiPath = (Get-Item -LiteralPath $Msi).FullName
$portable = $msiPath.Substring(0, $msiPath.Length - 4)
$target = Join-Path $env:LOCALAPPDATA 'AureliusWu\Hollow'
$link = Join-Path ([Environment]::GetFolderPath('Programs')) '旧梦乡：广播里的人.lnk'
if ((Test-Path -LiteralPath $target) -or (Test-Path -LiteralPath $link)) { throw 'Runner was not clean' }
$report = Join-Path (Get-Location) 'build/windows-qa'
New-Item -ItemType Directory -Path $report -Force | Out-Null
function Invoke-HollowMsi([string] $Flag, [string] $Step) {
    $log = Join-Path $report "msi-$Step.log"
    $argsList = @($Flag, ('"'+$msiPath+'"'), '/qn', '/norestart', '/l*v', ('"'+$log+'"'))
    $p = Start-Process -FilePath "$env:WINDIR\System32\msiexec.exe" -WindowStyle Hidden -ArgumentList $argsList -PassThru -Wait
    if ($p.ExitCode) {
        Get-Content -LiteralPath $log -Tail 35
        throw "MSI $Step exited with $($p.ExitCode)"
    }
}
Invoke-HollowMsi '/i' 'install'
try {
    if (-not (Test-Path -LiteralPath $link)) { throw 'No Start Menu shortcut' }
    $exe = Join-Path $target 'Hollow.exe'
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut($link)
    if ($shortcut.TargetPath -ne $exe) { throw 'Start Menu target mismatch' }
    $before = @(Get-ChildItem -LiteralPath $portable -File)
    $after = @(Get-ChildItem -LiteralPath $target -File)
    if ($before.Count -ne 7 -or (Compare-Object $before.Name $after.Name)) { throw 'MSI manifest mismatch' }
    foreach ($file in $before) {
        $expected = (Get-FileHash -LiteralPath $file.FullName).Hash
        if ($expected -ne (Get-FileHash -LiteralPath (Join-Path $target $file.Name)).Hash) {
            throw "Installed file differs from portable game: $($file.Name)"
        }
    }
    $launch = Join-Path $report 'installed.out.log'
    $errors = Join-Path $report 'installed.err.log'
    $p = Start-Process -FilePath $exe -WorkingDirectory $target -WindowStyle Hidden -ArgumentList @('--headless','--audio-driver','Dummy','--quit-after','10') -RedirectStandardOutput $launch -RedirectStandardError $errors -PassThru
    if (-not $p.WaitForExit(60000)) { $p.Kill(); throw 'Installed title scene timed out' }
    $p.WaitForExit()
    $text = (Get-Content -LiteralPath $launch,$errors) -join ' '
    if ($p.ExitCode -ne 0 -or $text -notmatch 'Godot Engine' -or $text -match 'ERROR:|Parse Error:') { throw "Installed game failed. $text" }
} finally {
    Invoke-HollowMsi '/x' 'uninstall'
}
if ((Test-Path -LiteralPath $link) -or (Test-Path -LiteralPath $target)) { throw 'Installer left its shortcut or game folder' }
Write-Output 'WINDOWS_MSI_OK: install, Start Menu shortcut, file hashes, headless startup and uninstall'
