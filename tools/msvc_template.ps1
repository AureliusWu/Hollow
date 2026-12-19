# Make a release template from the unmodified Godot release archive.
# Use a new directory outside the checkout. No global tool or template changes.
param(
    [Parameter(Mandatory)][string]$Workspace,
    [string]$SourceArchive,
    [string]$AngleArchive,
    [ValidateRange(1,64)][int]$Jobs = 4,
    [string]$Python = 'python'
)
$ErrorActionPreference = 'Stop'
$expected='A18CE0CCEC3ECC40B0DD6C4F5132CA934E9FB7C2979717940FF32AEE1EB35481'
$version='4.7.2-stable'
$uri="https://github.com/godotengine/godot-builds/releases/download/$version/godot-$version.tar.xz"
$pythonExe=(Get-Command $Python -CommandType Application | Select-Object -First 1).Source
$vswhere=Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
$vs= & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vs){throw 'MSVC x64 build tools and Windows SDK are required.'}
if(Test-Path -LiteralPath $Workspace){throw 'Use an unused template workspace.'}
$base=(New-Item -ItemType Directory -Path $Workspace).FullName
if (!$SourceArchive) {
    $SourceArchive=Join-Path $base 'godot.tar.xz'
    curl.exe -fL --retry 3 --connect-timeout 25 --max-time 600 -o $SourceArchive $uri
    if($LASTEXITCODE){throw 'Could not download Godot source'}
}
if ((Get-FileHash -LiteralPath $SourceArchive -Algorithm SHA256).Hash -ne $expected){throw 'Godot archive checksum failed'}
& $pythonExe -c 'import sys,tarfile; tarfile.open(sys.argv[1]).extractall(sys.argv[2],filter="data")' $SourceArchive $base
if ($LASTEXITCODE){throw 'Extraction failed. Use Python 3.13.'}
# Match misc/scripts/install_angle.py in the same Godot tarball. Only the
# x86_64 MSVC libraries are necessary. Nothing goes in the user profile.
if (!$AngleArchive) {
    $AngleArchive=Join-Path $base 'angle.zip'
    curl.exe -fL --retry 3 --connect-timeout 25 --max-time 600 -o $AngleArchive 'https://github.com/godotengine/godot-angle-static/releases/download/chromium/7219/godot-angle-static-x86_64-msvc-release.zip'
    if ($LASTEXITCODE) { throw 'Could not download ANGLE' }
}
if ((Get-FileHash -LiteralPath $AngleArchive).Hash -ne 'ccca7ac3d989858f853ad1a84d1a791f10ae5ced0b3b88cadc27204ffe34147b') { throw 'ANGLE archive checksum failed' }
$angle=Join-Path $base 'angle-x86_64-msvc'
Expand-Archive -LiteralPath $AngleArchive -DestinationPath $angle
foreach ($lib in 'libANGLE','libEGL','libGLES') {
    if (!(Test-Path -LiteralPath (Join-Path $angle "$lib.windows.x86_64.lib") -PathType Leaf)) { throw "Missing $lib" }
}
$requirements=Join-Path $base 'tools.txt'
'SCons==4.11.1 --hash=sha256:454cef364348053422696e3d2ecb4fa593c96a624f955842eaaea64f95c8d11d' | Set-Content -LiteralPath $requirements -Encoding ascii
$libs=Join-Path $base 'pylibs'
& $pythonExe -m pip --disable-pip-version-check install --only-binary=:all: --require-hashes --no-deps --target $libs -r $requirements
if ($LASTEXITCODE){throw 'SCons installation failed'}
# Isolate the Visual Studio environment from the calling PowerShell session.
$compile=Join-Path $PSScriptRoot 'msvc/compile.ps1'
& pwsh -NoProfile -NonInteractive -File $compile $vs $pythonExe $Jobs $version $base
if($LASTEXITCODE){throw 'Template build failed'}
$exe=Get-Item -LiteralPath (Join-Path $base "godot-$version\bin\godot.windows.template_release.x86_64.exe")
$dest=Join-Path $base 'windows-msvc.exe'
Copy-Item -LiteralPath $exe.FullName -Destination $dest
Get-FileHash -LiteralPath $dest | Format-List Hash,Path
