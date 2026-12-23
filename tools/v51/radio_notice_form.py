"""Draw the fictional paper counterpart to broadcast_notice; no new names or provenance."""
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw, ImageFont
root=Path(__file__).resolve().parents[2]
w,h=832,1024
im=Image.new("RGB",(w,h)); rng=Random(718)
pixels=[]
for y in range(h):
    for x in range(w):
        # A damp bottom edge and a soft diagonal fold, never across the date or wording.
        dull=round(max(0,1-min(x,w-1-x)/46)*5+max(0,(y-893)/131)*8)
        grain=rng.randrange(-3,4)-dull
        pixels.append((217+grain,207+grain,177+grain))
im.putdata(pixels);d=ImageDraw.Draw(im)
def ft(family,sz):return ImageFont.truetype(str(root/"assets"/"fonts"/("Huaisheng"+family+".ttf")),sz)
dark=(42,46,39);red=(127,56,43);line=(117,110,87)
d.text((67,65),"广播站留存",font=ft("Sans",27),fill=dark)
d.text((760,67),"收文",font=ft("Sans",26),fill=dark,anchor="ra")
d.line((62,126,770,126),red,4); d.line((62,135,770,135),red,1)
d.text((415,240),"停 播 通 知",font=ft("Serif",78),fill=dark,anchor="mm")
d.line((340,312,492,312),line,2)
for i,s in enumerate(["午夜起禁止寻人广播，","禁止连续三次宣读","同一姓名。"]):
    d.text((98,386+i*87),s,font=ft("Serif",50),fill=dark)
d.line((78,719,754,719),line,2)
d.text((745,756),"2003 年 7 月 18 日",font=ft("Sans",48),fill=dark,anchor="ra")
d.text((81,859),"签收",font=ft("Sans",27),fill=line)
# Illegible signature: avoid inventing a person's name. Stamp impression crosses seam.
for points in [[(170,893),(207,839),(197,878),(232,859),(227,885),(253,866),(253,882),(302,867)],[(183,902),(208,894),(270,891)]]:
    d.line(points,fill=(91,88,71),width=4)
d.line((65,939,771,939),line,1)
d.ellipse((675,855,847,1015),outline=(149,92,72),width=6)
d.ellipse((686,866,836,1004),outline=(149,92,72),width=2)
d.text((756,941),"收 文",font=ft("Serif",28),fill=(149,92,72),anchor="mm")
# Older partial drawing-pin hole on the lower margin; the current brass tacks are on top.
d.arc((126,958,144,976),80,277,fill=(100,88,65),width=3)
im.save(root/"assets"/"atelier"/"hs_station_notice.webp","WEBP",quality=92,method=6)
