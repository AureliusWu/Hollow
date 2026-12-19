# Make a release template from the unmodified Godot release archive.
# Use a new directory outside the checkout. No global tool or template changes.
param(
    [Parameter(Mandatory)][string]$Workspace,
    [string]$SourceArchive,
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
