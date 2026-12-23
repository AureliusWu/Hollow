# Copy only; no save file is ever read as content, rewritten or removed.
# LOCALAPPDATA override lets the regression use a fresh private test folder.
$ErrorActionPreference = 'Stop'
$base = Join-Path $env:LOCALAPPDATA 'AureliusWu'
$game = '旧梦乡：广播里的人'
$tail = 'profile\Godot\app_userdata'
$from = Join-Path (Join-Path (Join-Path $base 'Hollow-5.0-Experience-RC') $tail) $game
$to = Join-Path (Join-Path (Join-Path $base 'Hollow-5.1-RC') $tail) $game
if (!(Test-Path -LiteralPath $from -PathType Container)) {
    Write-Host 'No previous v5.0 Experience RC candidate profile exists. No change.'
    exit 0
}
function Copy-Group ([string[]] $Names, [string] $Label) {
    # A current or backup record in any supported version is considered progress.
    foreach ($name in $Names) {
        if (Test-Path -LiteralPath (Join-Path $to $name)) {
            Write-Host "$Label already present in v5.1 RC; skipped."
            return
        }
    }
    $sources = @($Names | Where-Object { [IO.File]::Exists((Join-Path $from $_)) })
    if (!$sources.Count) { Write-Host "$Label not found in previous v5.0 Experience RC; skipped."; return }
    [void][IO.Directory]::CreateDirectory($to)
    foreach ($name in $sources) {
        [IO.File]::Copy((Join-Path $from $name), (Join-Path $to $name), $false)
    }
    Write-Host ("Copied {0}: {1} file(s)." -f $Label, $sources.Count)
}
$main = @(foreach ($v in @('case01-v3','case01-v2','case01-v1','case01-save')) {
    foreach($suffix in @('', '.rollback', '.previous', '.previous.rollback')) { "$v.json$suffix" }
})
Copy-Group $main 'Main case'
Copy-Group @('second-bell-v1.cfg', 'second-bell-v1.cfg.bak') 'Second bell'
Copy-Group @('player-options.cfg') 'Settings'
Write-Host 'Done. Old files and previous versions have not been modified.'