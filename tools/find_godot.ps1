# Resolve the pinned Standard editor without modifying PATH or user settings.
[CmdletBinding()]
param([string]$Godot='', [switch]$Gui)
$ErrorActionPreference='Stop'
$utf8=[Text.UTF8Encoding]::new($false)
[Console]::OutputEncoding=$utf8
$explicit=if($Godot){$Godot}else{$env:GODOT_EXE}
$bin='Godot_v4.7.2-stable_win64'
$names=if($Gui){@("$bin.exe","$($bin)_console.exe")}else{@("$($bin)_console.exe","$bin.exe")}
$candidates=[Collections.Generic.List[string]]::new()
if ($explicit) {
    $candidates.Add($explicit)
} else {
    foreach ($name in $names+@('godot.exe','godot4.exe')) {
        $installed=Get-Command $name -CommandType Application -ErrorAction SilentlyContinue
        if ($installed) { $candidates.Add($installed.Source) }
    }
    $locations=@(
        (Join-Path $env:LOCALAPPDATA 'Programs\Godot\4.7.2-Standard'),
        (Join-Path $env:USERPROFILE '.codex\mcp\godot\engine'),
        (Join-Path $env:ProgramFiles 'Godot'),
        (Join-Path $env:LOCALAPPDATA 'Programs\Godot')
    )
    foreach ($dir in $locations) {
        foreach ($name in $names){$candidates.Add((Join-Path $dir $name))}
    }
}
foreach ($file in $candidates) {
    if(-not (Test-Path -LiteralPath $file -PathType Leaf)){continue}
    $item=Get-Item -LiteralPath $file
    $target=$item.FullName
    $console=Join-Path $item.DirectoryName "$($bin)_console.exe"
    $window=Join-Path $item.DirectoryName "$bin.exe"
    $officialPair=($item.Name -in $names -and (Test-Path -LiteralPath $window) -and (Test-Path -LiteralPath $console))
    $probe=if($officialPair){$console}else{$target}
    $version=(& $probe --version 2>$null | Out-String).Trim()
    if($LASTEXITCODE -eq 0 -and $version -match '^4\.7\.2\.stable\.'){
        if ($officialPair){$target=if($Gui){$window}else{$console}}
        Write-Verbose "$version $target"
        Write-Output $target
        return
    }
}
throw 'Godot 4.7.2 Standard required. Pass its executable path or set GODOT_EXE.'
