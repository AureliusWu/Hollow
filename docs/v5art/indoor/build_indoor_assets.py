"""Rebuild native GPT materials (Pillow + NumPy already installed); no network."""
import argparse, hashlib, json
from pathlib import Path
import numpy as np
from PIL import Image
p=argparse.ArgumentParser();p.add_argument('sources',type=Path);p.add_argument('runtime',type=Path);p.add_argument('manifest',type=Path);a=p.parse_args()
a.runtime.mkdir(parents=True,exist_ok=True)
def info(f):
 im=Image.open(f)
 return dict(file=f.name,width=im.width,height=im.height,bytes=f.stat().st_size,sha256=hashlib.sha256(f.read_bytes()).hexdigest())
def wrap(field,axis,b):
 u=np.swapaxes(field,0,axis); n=u.shape[0]-b
 t=((1-np.cos(np.linspace(0,np.pi,b)))*.5).reshape((b,1,1)); new=u[:n].copy()
 new[:b]=u[n:]*(1-t)+u[:b]*t
 return np.swapaxes(new,0,axis)
atlaspath=a.sources/'prop_master.png'; posterpath=a.sources/'poster_master.png'
im=Image.open(atlaspath).convert('RGB');w,h=im.size; result=[]
for (name,qx,qy,mean,scale) in [('enamel',0,0,(220,224,216),1.32),('paper',1,0,(243,235,219),1.35),('bakelite',0,1,(223,214,202),1.25),('steel',1,1,(225,225,222),1.18)]:
 tile=im.crop((qx*w//2+3,qy*h//2+3,(qx+1)*w//2-3,(qy+1)*h//2-3)); f=np.array(tile,dtype=np.float64)
 f=wrap(wrap(f,0,26),1,26); f=(f-f.mean(axis=(0,1)))*scale + np.array(mean)
 out=Image.fromarray(np.clip(f,0,255).astype('uint8')).resize((512,512),Image.Resampling.LANCZOS)
 fn=a.runtime/('hs_'+name+'_albedo.webp');out.save(fn,'WEBP',quality=94,method=6)
 pix=np.asarray(Image.open(fn).convert('RGB'),dtype=float);deltaH=np.mean(abs(pix[0]-pix[-1]));deltaV=np.mean(abs(pix[:,0]-pix[:,-1]))
 result.append(dict(**info(fn),quadrant=[qx,qy],target_rgb=mean,contrast=scale,seam_MAE_NS=round(deltaH,2),seam_MAE_EW=round(deltaV,2)))
po=Image.open(posterpath).convert('RGB'); fp=a.runtime/'hs_wallprints.webp';po.save(fp,'WEBP',quality=92,method=6);result.append(info(fp))
meta=dict(authorship='GPT native ImageGen; bespoke generation, no third-party image inputs.',source_assets=[info(atlaspath),info(posterpath)],runtime=result)
a.manifest.write_text(json.dumps(meta,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
print(json.dumps(meta,ensure_ascii=False))
