"""Make a local contact sheet from actual same-camera game frames (no content retouch)."""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import argparse
ap=argparse.ArgumentParser()
ap.add_argument('before',type=Path);ap.add_argument('after',type=Path);ap.add_argument('output',type=Path)
ap.add_argument('--names',nargs='+',default=['04_destination.png','10_radio_desk.png'])
ap.add_argument('--labels',nargs=2,default=['修改前','修改后'])
a=ap.parse_args()
font=ImageFont.truetype('C:/Windows/Fonts/msyh.ttc',26)
small=ImageFont.truetype('C:/Windows/Fonts/msyh.ttc',18)
w,h=800,450
output=Image.new('RGB',(w*2+48,(h+48)*len(a.names)+84),'#101914')
d=ImageDraw.Draw(output);d.text((16,14),'旧梦乡 / 同路线实机对照',font=font,fill='#f1e8cc')
for i,name in enumerate(a.names):
    for j,(path,label) in enumerate(zip([a.before,a.after],a.labels)):
        f=path/name
        with Image.open(f) as im:
            if abs(im.width/im.height-16/9)>.01: raise ValueError('unexpected aspect: '+str(f))
            pos=(16+(w+16)*j,64+(h+48)*i)
            d.text(pos,f'{label}  ·  {f.stem}',font=small,fill='#e9deb3')
            output.paste(im.convert('RGB').resize((w,h),Image.Resampling.LANCZOS),(pos[0],pos[1]+34))
a.output.parent.mkdir(parents=True,exist_ok=True)
output.save(a.output,quality=90,subsampling=0)
