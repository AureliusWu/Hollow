# Real game captures only. This script adds page labels, pins and legend outside Godot.
param([string]$AtlasDir="build/town-atlas")
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$d=(Resolve-Path $AtlasDir).Path
$camera=Get-Content -LiteralPath "$d/camera.json" -Raw -Encoding UTF8 | ConvertFrom-Json
function color($hex){ return [Drawing.ColorTranslator]::FromHtml("#"+$hex) }
function brush($hex){ return New-Object Drawing.SolidBrush (color $hex) }
function pen($hex,$s=1){ return New-Object Drawing.Pen (color $hex),([single]$s) }
function font($px,$bold=$false){$style=if($bold){[Drawing.FontStyle]::Bold}else{[Drawing.FontStyle]::Regular};return [Drawing.Font]::new("Microsoft YaHei UI",[single]$px,$style,[Drawing.GraphicsUnit]::Pixel)}
function txt($words,$x,$y,$size,$ink="243c35",$bold=$false){$b=brush $ink;$f=font $size $bold;try{$script:g.DrawString($words,$f,$b,[single]$x,[single]$y)}finally{$b.Dispose();$f.Dispose()}}
function rect($x,$y,$w,$h,$hex){$b=brush $hex;$script:g.FillRectangle($b,[single]$x,[single]$y,[single]$w,[single]$h);$b.Dispose()}
function segment($x0,$y0,$x1,$y1,$hex,$s=1){$p=pen $hex $s;$script:g.DrawLine($p,[single]$x0,[single]$y0,[single]$x1,[single]$y1);$p.Dispose()}
function circ($x,$y,$r,$hex){$b=brush $hex;$script:g.FillEllipse($b,[single]($x-$r),[single]($y-$r),[single]($r*2),[single]($r*2));$b.Dispose()}
function mark($x,$y,$r,$num){circ $x $y ($r+1.5) "f8f0dc";circ $x $y $r "843d2d";$f=font ([int]($r*1.23)) $true;$b=brush "fff6e2";$sf=[Drawing.StringFormat]::new();$sf.Alignment=[Drawing.StringAlignment]::Center;$sf.LineAlignment=[Drawing.StringAlignment]::Center;$script:g.DrawString("$num",$f,$b,[Drawing.PointF]::new($x,($y-.5)),$sf);$b.Dispose();$f.Dispose();$sf.Dispose()}
function photo($file,$x,$y,$w,$h){$im=[Drawing.Image]::FromFile("$d/$file");try{$script:g.DrawImage($im,[single]$x,[single]$y,[single]$w,[single]$h)}finally{$im.Dispose()}}
function surface($w,$h){$script:bm=[Drawing.Bitmap]::new($w,$h);$script:g=[Drawing.Graphics]::FromImage($script:bm);$script:g.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic;$script:g.SmoothingMode=[Drawing.Drawing2D.SmoothingMode]::AntiAlias;$script:g.TextRenderingHint=[Drawing.Text.TextRenderingHint]::AntiAliasGridFit;$script:g.Clear((color "F0ECDE"))}
function finish($name){$bm.Save("$d/$name",[Drawing.Imaging.ImageFormat]::Png);$g.Dispose();$bm.Dispose()}
$entries=@(
 @("shrine","怀声祠","牌位与仪式残页","公开入口，另载室内", -48,-40),
 @("radio","旧广播站","值班记录与磁带","北段东侧", 4,-56),
 @("ferry","河埠候船室","夜航登记与回执","北段西侧", -60,13),
 @("studio","红星照相馆","暗房、放大机与灯箱","支巷东侧", 25,-63),
 @("shop","吉祥小卖部","旧账本与见证人","中段西侧", -32,47),
 @("post","旧邮电检修所","回铃与接线记录","支巷东侧", 43,-37),
 @("school","怀声镇小学","学籍册与课桌","南段东侧", 46,22)
)
$west=$camera.pictures|Where-Object file -eq "survey-west.png"
if(!$west){throw "Need neutral survey render"}
surface 1840 1154
rect 0 0 1840 9 "4D6559"
txt "HUAISHENG  /  ENVIRONMENT SURVEY     01 — 02" 45 32 16 "6C7868" $true
txt "怀声镇  ·  旧街立体总览" 42 55 45 "243c35" $true
txt "《旧梦乡》第一章「广播里的人」    /    现有游戏场景测绘" 47 117 22 "576C5F"
$px=46;$py=179;$pw=1306;$ph=816.25;$sx=$pw/1920.0;$sy=$ph/1200.0
photo "survey-west.png" $px $py $pw $ph
$border=New-Object 'System.Collections.Generic.List[Drawing.PointF]';
foreach($p in $west.street_bound_pixels){$border.Add([Drawing.PointF]::new(($px+$p[0]*$sx),($py+$p[1]*$sy)))}
$bpen=pen "e4c986" 2.1;$bpen.DashStyle=[Drawing.Drawing2D.DashStyle]::Dash;$g.DrawPolygon($bpen,$border.ToArray());$bpen.Dispose()
$i=0
foreach($e in $entries){$i++;$k="enter_"+$e[0];$p=$west.door_pixels.$k;$ax=$px+$p[0]*$sx;$ay=$py+$p[1]*$sy;$mx=$ax+($e[4]);$my=$ay+($e[5]);segment $ax $ay $mx $my "282f26" 3.5;segment $ax $ay $mx $my "f6e7bd" 1.75;circ $ax $ay 3.2 "f7e9c7";mark $mx $my 13 $i}
rect 1380 179 421 816 "E4E2CF"
txt "01   /   可进入的门址" 1405 203 25 "29483C" $true
txt "以下七处分别加载，不是同一楼层。" 1406 247 18 "526858"
$i=0
foreach($e in $entries){$i++;$yy=307+($i-1)*90;mark 1421 $yy 15 $i;txt $e[1] 1450 ($yy-16) 22 "263e33" $true;txt $e[2] 1451 ($yy+16) 17 "5f6e5c";if($i -lt 7){segment 1410 ($yy+55) 1770 ($yy+55) "c6ccb6"}}
segment 45 1022 1795 1022 "aebba3" 1.5
txt "虚线：旧街可行走范围的外边界，约 28 × 67 米；其内仍有墙和房屋。边界外保留 25 栋远景宅壳，不可进入。" 45 1041 20 "324A3F"
txt "来源：真实 Godot 3D 场景，开发用正交俯视相机。仅为读图切换中性检视光、关闭远雾；不代表玩家视角或游戏光照。没有补画建筑。" 45 1080 18 "56675B"
finish "怀声镇-01-真实旧街立体总览.png"
surface 1530 2125
rect 0 0 1530 9 "4D6559"
txt "HUAISHENG  /  ENVIRONMENT SURVEY     02 — 02" 43 31 17 "6C7868" $true
txt "七道门后的怀声镇" 40 54 49 "243c35" $true
txt "同一本章 · 七个独立室内场景。每格来自该区单独加载后的游戏渲染，架起定点相机，未拆墙顶。" 45 126 21 "536959"
$i=0
foreach($e in $entries){$col=$i%2;$row=[math]::Floor($i/2);$x=45+$col*740;$y=181+$row*461;rect $x $y 700 387 "293B34";photo ("interior-"+$e[0]+".png") ($x+40) $y 620 387.5;rect $x ($y+387) 700 55 "e1e2ce";txt ("{0:00}   {1}" -f ($i+1),$e[1]) ($x+14) ($y+398) 24 "29473A" $true;txt $e[2] ($x+294) ($y+401) 20 "576a59";$i++}
$x=785;$y=1564
rect $x $y 700 442 "304B3E"
txt "读图说明" ($x+34) ($y+34) 35 "f5eacd" $true
txt "一条连续的旧街，七个独立的门后空间。" ($x+34) ($y+112) 24 "e5e3c9"
txt "底图无法用门的位置推断房间外轮廓。" ($x+34) ($y+169) 24 "e5e3c9"
txt "普通住宅、修理铺和远景房屋并未开放。" ($x+34) ($y+226) 24 "e5e3c9"
txt "室内保留游戏灯光与雾效。" ($x+34) ($y+320) 22 "d6c9a7"
segment 45 2043 1485 2043 "aebba3" 1.5
txt "《旧梦乡：广播里的人》  /  怀声镇开发进度记录     ·     Godot 4.7.2   /   OpenGL Compatibility" 45 2062 20 "526858"
finish "怀声镇-02-七处室内实景索引.png"
