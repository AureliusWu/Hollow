param($VsRoot,$Py,$Threads,$BuildVersion,$BuildRoot)
$ErrorActionPreference='Stop'
Import-Module (Join-Path $VsRoot 'Common7\Tools\Microsoft.VisualStudio.DevShell.dll')
Enter-VsDevShell -VsInstallPath $VsRoot -SkipAutomaticLocation -DevCmdArguments '-arch=amd64 -host_arch=amd64'
$env:PYTHONPATH=Join-Path $BuildRoot 'pylibs'
$env:BUILD_NAME='hollow.msvc'
Set-Location -LiteralPath (Join-Path $BuildRoot "godot-$BuildVersion")
& $Py -u -m SCons platform=windows target=template_release arch=x86_64 use_mingw=no use_static_cpp=yes debug_symbols=no d3d12=no accesskit=no angle=yes "angle_libs=$BuildRoot\angle-x86_64-msvc" lto=none optimize=speed vulkan=yes opengl3=yes progress=no "-j$Threads"
if($LASTEXITCODE){throw 'MSVC compilation failed'}
