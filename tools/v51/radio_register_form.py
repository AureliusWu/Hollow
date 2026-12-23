"""Original duty-log form; type and broad rules withstand mipmapping at desk distance.
Date and entry match case/evidence.gd:log. Red pencil follows case/exhibits.gd:log.
"""
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw, ImageFont
root=Path(__file__).resolve().parents[2]
im=Image.new("RGB",(896,512))
rng=Random(1703)
im.putdata([(198+n,189+n,156+n) for n in (rng.randrange(-3,4) for _ in range(896*512))])
d=ImageDraw.Draw(im)
def f(family,size): return ImageFont.truetype(str(root/'assets'/'fonts'/('Huaisheng'+family+'.ttf')),size)
ink=(48,57,47); red=(108,51,41); line=(100,96,74)
d.text((43,22),"怀声镇广播站",font=f("Sans",27),fill=ink)
d.text((454,87),"值 班 日 志",font=f("Serif",70),fill=ink,anchor="mm")
d.line((34,136,862,136),red,4);d.line((34,143,862,143),red,1)
d.text((42,162),"日 期",font=f("Sans",22),fill=ink)
d.text((590,162),"记录人",font=f("Sans",22),fill=ink)
d.line((122,193,276,193),line,2);d.line((678,193,845,193),line,2)
for x in [34,156,447,716,862]: d.line((x,215,x,458),line,2)
for y in [215,259,308,358,408,458]:d.line((34,y,862,y),line,2)
for x,word in [(52,"时刻"),(202,"播出内容"),(495,"经手"),(738,"备注")]:d.text((x,220),word,font=f("Sans",24),fill=ink)
# No invented record-keeper or quotation. Readable at arm's length; no HUD spoilers.
d.text((126,161),"2003.07.17",font=f("Serif",25),fill=ink)
d.text((49,260),"22:16",font=f("Serif",30),fill=ink)
d.text((173,260),"临时播报寻人启事",font=f("Serif",30),fill=ink)
d.text((737,260),"全镇",font=f("Serif",30),fill=ink)
d.line([(735,298),(758,296),(801,298)],fill=red,width=3)
im.save(root/'assets'/'atelier'/'hs_radio_register_form.webp',"WEBP",quality=92,method=6)
