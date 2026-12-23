param([string]$Project,[string]$CompareTag='candidate')
$ErrorActionPreference='Stop';[Console]::OutputEncoding=[Text.UTF8Encoding]::new()
$src=(Resolve-Path $Project).Path
$root=Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$q=Join-Path $root 'build\qa51';$d=Join-Path $q $CompareTag
$null=New-Item -ItemType Directory -Path $d -Force
$env:APPDATA=Join-Path $q ($CompareTag+'-camera-profile')
$null=New-Item $env:APPDATA -ItemType Directory -Force
$exe=Join-Path $env:LOCALAPPDATA 'Programs\Godot\4.7.2-Standard\Godot_v4.7.2-stable_win64_console.exe'
$f=Join-Path $d 'fixed-camera.gd'
$c=[IO.File]::ReadAllText((Join-Path $src 'tests\capture_visuals.gd')).Replace('res://build/visual-captures',$d.Replace('\','/'))
[IO.File]::WriteAllText($f,$c,[Text.UTF8Encoding]::new($false))
& $exe --path $src --rendering-method gl_compatibility --resolution 1920x1080 --position 40,40 --script $f 2>&1|Tee-Object (Join-Path $d 'camera.log')
if($LASTEXITCODE -ne 0){exit $LASTEXITCODE}
Add-Type -AssemblyName System.Drawing
$before=Join-Path $q 'baseline'
$out=Join-Path $d 'fixed-pairs';New-Item $out -ItemType Directory -Force|Out-Null
foreach($name in '01_street','08_shopfront','02_shop','10_shop_counter','04_radio','07_haunted_street'){
    $imgs=@([Drawing.Image]::FromFile((Join-Path $before ($name+'.png'))), [Drawing.Image]::FromFile((Join-Path $d ($name+'.png'))))
    $canvas=[Drawing.Bitmap]::new(1920,588)
    $g=[Drawing.Graphics]::FromImage($canvas)
    $g.Clear([Drawing.Color]::FromArgb(20,33,32))
    $font=[Drawing.Font]::new('Microsoft Yahei UI',18,[Drawing.FontStyle]::Regular)
    for($i=0;$i -lt 2;$i++){
        $heading=@('v5.0 基线 / 同机位','v5.1 本地候选 / 同机位')[$i]
        $g.DrawString($heading,$font,[Drawing.Brushes]::White,($i*960+16),5)
        $g.DrawImage($imgs[$i],($i*960),48,960,540);$imgs[$i].Dispose()
    }
    $canvas.Save((Join-Path $out ($name+'.jpg')),[Drawing.Imaging.ImageFormat]::Jpeg)
    $font.Dispose();$g.Dispose();$canvas.Dispose()
}
