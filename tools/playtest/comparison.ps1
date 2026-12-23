param([string]$First,[string]$Second,[string]$Third,[string]$Out,[string]$Name='04_radio',[string]$Crop='full')
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$dirs=@($First,$Second);if($Third){$dirs+=$Third}
$w=if($Crop -eq 'mini'){350}else{550}
$h=if($Crop -eq 'mini'){400}else{310}
$canvas=[Drawing.Bitmap]::new(($w*$dirs.Count),($h+33));$g=[Drawing.Graphics]::FromImage($canvas)
$g.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.Clear([Drawing.Color]::FromArgb(22,33,32))
$font=[Drawing.Font]::new('Microsoft Yahei UI',11)
for($i=0;$i -lt $dirs.Count;$i++){
 $j=[Drawing.Image]::FromFile((Join-Path $dirs[$i] ($Name+'.png')))
 $r=if($Crop -eq 'mini'){[Drawing.Rectangle]::new(($j.Width-350),0,350,400)}else{[Drawing.Rectangle]::new(0,0,$j.Width,$j.Height)}
 $g.DrawImage($j,[Drawing.Rectangle]::new(($i*$w),33,$w,$h),$r,[Drawing.GraphicsUnit]::Pixel)
 $g.DrawString(($dirs[$i].Split('\')[-1]+' / '+$Name),$font,[Drawing.Brushes]::White,($i*$w+10),5)
 $j.Dispose()
}
$canvas.Save($Out,[Drawing.Imaging.ImageFormat]::Jpeg);$g.Dispose();$font.Dispose();$canvas.Dispose()