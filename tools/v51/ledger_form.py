"""Typeset a fictional counter ledger blank ruled form. No new evidence or handwriting.
Run from any directory with Pillow and the two bundled OFL fonts.
"""
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw, ImageFont
root = Path(__file__).resolve().parents[2]
w,h=1024,576
rng=Random(517)
img=Image.new("RGB",(w,h))
pix=img.load()
for y in range(h):
    for x in range(w):
        grit=rng.randrange(-5,5)
        pix[x,y]=(223+grit,210+grit,170+grit)
d=ImageDraw.Draw(img)
def font(name,size):
    return ImageFont.truetype(str(root/"assets"/"fonts"/("Huaisheng"+name+".ttf")),size)
red,green=(117,56,45),(59,76,65)
for i in range(2):
    left=512*i
    x0,x1=left+31,left+482
    d.line((x0,92,x1,92),red,3)
    d.line((x0,98,x1,98),red,1)
    d.text((left+255,48),"吉祥小卖部" if i==0 else "七月赊账簿",font=font("Serif",46),fill=green,anchor="mm")
    d.text((x0+2,122),"日期",font=font("Sans",27),fill=red)
    d.text((x0+103,122),"货名",font=font("Sans",27),fill=red)
    d.text((x0+252,122),"数量",font=font("Sans",27),fill=red)
    d.text((x0+354,122),"姓名",font=font("Sans",27),fill=red)
    for y in range(159,497,37): d.line((x0,y,x1,y),green,1)
    for x in [x0,x0+96,x0+240,x0+340,x1]: d.line((x,115,x,494),red,1)
    d.line((x0,496,x1,496),green,2)
# One line transcribed from the existing scripts/case/evidence.gd, no invented entries.
for x,word in [(547,"7.20"),(650,"汽水"),(788,"壹瓶"),(882,"林小禾")]:
    d.text((x,202),word,font=font("Serif",24),fill=(64,64,56))
# The accessible original evidence remains available on E.
img.save(root/"assets"/"atelier"/"hs_shop_ledger_form.webp","WEBP",quality=92,method=6)
