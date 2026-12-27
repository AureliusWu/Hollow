# Movie Maker takes the recording dimensions from the project at startup.
# --resolution alone changes the window and PNGs, leaving the AVI at 1280x720.
# Keep override.cfg next to a byte-checked private PCK, never next to the game.
[CmdletBinding(DefaultParameterSetName='Copy')]
param(
    [Parameter(Mandatory,ParameterSetName='Copy')][string]$Pack,
    [Parameter(Mandatory,ParameterSetName='Copy')][string]$Folder,
    [Parameter(Mandatory,ParameterSetName='Verify')][string]$Video,
    [Parameter(Mandatory)][ValidatePattern('^\d{3,4}x\d{3,4}$')][string]$Size
)
$ErrorActionPreference='Stop'
$w,$h=$Size.Split('x')
if([int]$w -lt 320 -or [int]$h -lt 240 -or [int]$w % 2 -or [int]$h % 2){
    throw 'Use even dimensions of at least 320x240 for video'
}
if($PSCmdlet.ParameterSetName -eq 'Verify'){
    # Godot 4.7.2 writes a RIFF AVI with the main header as the first chunk.
    # Inspect the recording itself, independent of the locale of the engine log.
    $file=[IO.File]::OpenRead((Get-Item -LiteralPath $Video).FullName)
    try {
        $reader=[IO.BinaryReader]::new($file)
        $header=$reader.ReadBytes(72)
    } finally {
        $file.Dispose()
    }
    if($header.Length -ne 72 -or [Text.Encoding]::ASCII.GetString($header,0,4) -ne 'RIFF' -or
        [Text.Encoding]::ASCII.GetString($header,8,8) -ne 'AVI LIST' -or
        [Text.Encoding]::ASCII.GetString($header,20,8) -ne 'hdrlavih'){
        throw "Unexpected Movie Maker header in $Video"
    }
    $frameSize=([BitConverter]::ToUInt32($header,64)).ToString()+'x'+[BitConverter]::ToUInt32($header,68)
    if($frameSize -ne $Size){throw "Expected $Size video, got $frameSize"}
    return
}
$src=(Get-Item -LiteralPath $Pack).FullName
$out=Join-Path (Get-Item -LiteralPath $Folder).FullName 'render-source'
if(Test-Path -LiteralPath $out){throw "Choose an unused recording directory: $out"}
$null=New-Item -ItemType Directory -Path $out
$local=Join-Path $out 'Hollow.pck'
Copy-Item -LiteralPath $src -Destination $local
if((Get-FileHash -LiteralPath $src).Hash -ne (Get-FileHash -LiteralPath $local).Hash){
    throw 'Recording PCK copy does not match its source'
}
$settings=@(
    '[display]'
    "window/size/viewport_width=$w"
    "window/size/viewport_height=$h"
)
[IO.File]::WriteAllLines((Join-Path $out 'override.cfg'),$settings,[Text.UTF8Encoding]::new($false))
return $local
