# Optional in-engine B-roll. Does not operate a desktop camera or read player saves.
[CmdletBinding()]
param(
    [ValidatePattern('^[A-Za-z0-9_-]+$')][string]$Series = ("preview-" + (Get-Date -Format yyyyMMdd-HHmmss)),
    [string]$Godot = "",
    [string]$Pack = "",
    [switch]$Proofs
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
$engine = & (Join-Path $root 'tools/find_godot.ps1') -Godot $Godot
if (!$Pack) { $Pack = Join-Path $root 'dist/Hollow-6.0.0-Windows-x64/Hollow.pck' }
$Pack = (Get-Item -LiteralPath $Pack).FullName
$driver = (Get-Item -LiteralPath (Join-Path $PSScriptRoot 'teaser.gd')).FullName
$folder = Join-Path $root "build/qa60/$Series"
if (Test-Path -LiteralPath $folder) { throw "Choose a new series for $folder" }
$previous = $env:APPDATA
try {
    $env:APPDATA = Join-Path $folder 'profile'
    $null = [IO.Directory]::CreateDirectory($env:APPDATA)
    $viewport = if ($Proofs) { '800x450' } else { '1920x1080' }
    $opts = '--windowed --position 30,30 --fixed-fps 30 --rendering-method gl_compatibility --resolution ' + $viewport
    if (!$Proofs) {
        $Pack = & (Join-Path $PSScriptRoot 'movie_pack.ps1') -Pack $Pack -Folder $folder -Size $viewport
        $opts += ' --path "' + (Split-Path -Parent $Pack) + '"'
    }
    $opts += ' --main-pack "' + $Pack + '" --script "' + $driver + '" --log-file "' + $folder + '\camera.log"'
    if ($Proofs) {
        $opts += ' --audio-driver Dummy -- --proofs'
    } else {
        $opts += ' --write-movie "' + $folder + '\camera.avi"'
    }
    $process = Start-Process -FilePath $engine -ArgumentList $opts -WorkingDirectory $folder -WindowStyle Hidden -PassThru -RedirectStandardOutput "$folder/camera.out" -RedirectStandardError "$folder/camera.err"
    if (!$process.WaitForExit(900000)) { throw "Preview render timeout in $folder" }
    $process.WaitForExit()
    if ($process.ExitCode -or (Select-String -LiteralPath "$folder/camera.out","$folder/camera.err","$folder/camera.log" -Pattern 'ERROR:|WARNING:|Parse Error:' -Quiet)) {
        throw "Preview failure in $folder"
    }
    $indexes = @(Get-ChildItem -LiteralPath $env:APPDATA -Filter takes.json -File -Recurse)
    if ($indexes.Count -ne 1) { throw 'Missing preview index' }
    $takes = Get-Content -Raw -LiteralPath $indexes[0].FullName | ConvertFrom-Json
    if ($takes.Count -ne 12 -or (Get-ChildItem -LiteralPath $indexes[0].Directory.FullName -File -Filter '*.png').Count -ne 36) {
        throw 'Missing preview take or key frame'
    }
    if (!$Proofs) {
        & (Join-Path $PSScriptRoot 'movie_pack.ps1') -Video "$folder/camera.avi" -Size $viewport
    }
    Copy-Item -LiteralPath $indexes[0].FullName -Destination "$folder/takes.json"
    Write-Host "PREVIEW_OK $Series $viewport $($takes.Count) shots"
} finally {
    $env:APPDATA = $previous
}
