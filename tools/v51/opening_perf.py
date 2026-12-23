"""Rebuild the short-route performance table from the observed wall-time JSON."""
from pathlib import Path
import json,csv,statistics as st,sys
base=Path(__file__).resolve().parents[2]/'build'/'qa51'
names=[('5.0','before51'),('5.0','before51-run2'),('5.0','before51-run3'),
       ('5.1','final1-live'),('5.1','final1-live2'),('5.1','final1-live3'),
       ('5.1-final-pck','pack681-perf')]
rows=[]
for ver,name in names:
 p=base/name/'normal'/'route.json'
 if not p.is_file():continue
 r=json.loads(p.read_text('utf-8-sig'))
 if r['movie'] or r['reverse'] or r['guidance']:raise ValueError(f'Invalid timing run: {p}')
 for zone,x in r['walk_frames'].items():
  rows.append(dict(version=ver,session=name,zone=zone,resolution=r['window'],adapter=r['adapter'],backend=r['renderer'],wall_s=r['wall_seconds'],frames=x['frames'],fps=x['avg_fps'],p95_ms=x['p95_ms'],max_ms=x['max_ms'],shop_entry_ms=r['transitions'][0]['elapsed_ms']))
with (base/'opening-performance.csv').open('w',encoding='utf-8-sig',newline='') as f:
 writer=csv.DictWriter(f,fieldnames=rows[0].keys());writer.writeheader();writer.writerows(rows)
for version in sorted(set(r['version'] for r in rows)):
 for zone in ('street','shop'):
  group=[r for r in rows if r['version']==version and r['zone']==zone]
  if group: print(version,zone,','.join(f'{k}={st.median(r[k] for r in group):.3f}' for k in ['wall_s','frames','fps','p95_ms','shop_entry_ms']))
