"""List every delivered source asset; metadata and authoring documentation are labeled too."""
from pathlib import Path
import csv,sys,hashlib,struct,wave,json
root=Path(__file__).resolve().parents[2]
out=root/'docs/v51/ASSET-FILES.csv'
def dimensions(data,suffix):
 if suffix=='.png' and data.startswith(b'\\x89PNG'):return '%dx%d'%struct.unpack('>II',data[16:24])
 if suffix=='.webp':
  t=data[12:16]
  if t==b'VP8X':return '%dx%d'%(1+int.from_bytes(data[24:27],'little'),1+int.from_bytes(data[27:30],'little'))
  if t==b'VP8 ':return '%dx%d'%tuple(v&16383 for v in struct.unpack('<HH',data[26:30]))
  if t==b'VP8L':
   x=int.from_bytes(data[21:25],'little');return '%dx%d'%(1+(x&16383),1+((x>>14)&16383))
 return ''
code=[root/'project.godot',*sorted((root/'scripts').rglob('*.gd')),*sorted((root/'scenes').rglob('*.tscn'))]
paths={p.relative_to(root).as_posix():p.read_text(encoding='utf-8-sig') for p in code}
def main():
 rows=[]
 for f in sorted((root/'assets').rglob('*')):
  if not f.is_file():continue
  k=f.relative_to(root).as_posix();e=f.suffix.lower();b=f.read_bytes()
  kind={'.uid':'Godot UID','.import':'Godot import settings','.txt':'license / text','.md':'source notes','.gdshader':'shader','.res':'resource','.glb':'mesh/model','.wav':'sound','.ogg':'sound','.ttf':'font','.json':'metadata'}.get(e,'image' if e in ('.webp','.png','.svg') else 'other')
  spec=dimensions(b,e)
  if e=='.wav':
   with wave.open(str(f),'rb') as w:spec='%d Hz / %d ch / %.3f s'%(w.getframerate(),w.getnchannels(),w.getnframes()/w.getframerate())
  refs=[n for n,s in paths.items() if ('res://'+k) in s]
  rows.append([k,kind,len(b),spec,hashlib.sha256(b).hexdigest(),'; '.join(refs)])
 with out.open('w',encoding='utf-8-sig',newline='') as h:
  wr=csv.writer(h);wr.writerow(['source_path','category','bytes','dimensions_or_audio','sha256','direct_reference_files_not_proof_of_runtime_visibility']);wr.writerows(rows)
 print(f'ASSET_FILES {len(rows)} source files (metadata included)')
if __name__=='__main__':main()
