"""Load the MPFB core CC0 topology and named shape deltas for two fictional witnesses."""
from pathlib import Path
from functools import lru_cache
import gzip
import os
import json
import numpy as np

DATA = Path(os.environ['MPFB_DATA'])
MODEL = DATA / '3dobjs' / 'base.obj'
ATTR = json.loads((DATA/'mesh_metadata/basemesh_vertex_groups.json').read_text())
RIG = json.loads((DATA/'rigs/standard/weights.default.json').read_text())
assert RIG['license']=='CC0'

@lru_cache(None)
def base():
    positions=[]
    faces=[]
    for line in MODEL.read_text().splitlines():
        fields=line.split()
        if line.startswith("v "):
            positions.append(tuple(map(float, fields[1:4])))
        elif line.startswith("g "):
            group=fields[1]
        elif line.startswith("f "):
            faces.append((group,tuple(int(part.split('/')[0])-1 for part in fields[1:])))
    return np.array(positions),faces

def group(name):
    return [i for a,b in ATTR[name] for i in range(a,b+1)]

def weight(name):
    weights=np.zeros(len(base()[0]))
    for i,k in RIG['weights'][name]:
        weights[i]=k
    return weights

def joint(points,key):
    return points[group('joint-'+key)].mean(axis=0)

def target(mesh,name,weight):
    with gzip.open(DATA/'targets'/(name+'.target.gz'),'rt') as f:
        for line in f:
            if not line.strip() or line.startswith('#'):
                continue
            i,x,y,z=line.split()[:4]
            mesh[int(i)]+=np.array([float(x),float(y),float(z)])*weight

def human(wu):
    mesh=base()[0].copy()
    gender='female' if wu else 'male'
    age=0.64 if wu else 0.83
    for n,a in [('old',age),('young',1-age)]:
        target(mesh,'macrodetails/asian-'+gender+'-'+n,a)
        target(mesh,'macrodetails/universal-'+gender+'-'+n+'-averagemuscle-'+('maxweight' if wu else 'minweight'),a*(.30 if wu else .42))
    for side in ('l','r'):
        target(mesh,'eyes/'+side+'-eye-bag-incr',.24 if wu else .43)
    mesh *= 0.1
    mesh[:,1] -= mesh[group('body'),1].min()
    return mesh * ((1.59 if wu else 1.715)/mesh[group('body'),1].max())
