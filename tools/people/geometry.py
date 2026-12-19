"""Small modelling primitives. Work in metres, +Y up, +Z toward a frontal observer."""
import math
from math import pi, sin, cos, sqrt, exp
import numpy as np
import bpy
from mathutils import Vector

TAU=2*pi
def v(x,y,z): return np.array([x,y,z],dtype=float)
X,Y,Z=v(1,0,0),v(0,1,0),v(0,0,1)
def unit(q): return q/max(float(np.linalg.norm(q)),1.e-9)
def ease(a,b,x):
    u=min(1.,max(0.,(x-a)/(b-a)))
    return u*u*(3-2*u)
def mix(a,b,t): return a+(b-a)*t
def curve(control,steps=16):
    p=np.array(control,dtype=float)
    def bez(t):
        q=p
        while len(q)>1:q=q[:-1]*(1-t)+q[1:]*t
        return q[0]
    return [bez(j/steps) for j in range(steps+1)]
def catmull(control, subdivisions=4):
    points=np.array(control,dtype=float)
    step=[]
    for i in range(len(points)-1):
        a,b,c,d=points[max(0,i-1)],points[i],points[i+1],points[min(len(points)-1,i+2)]
        for j in range(subdivisions):
            t=j/subdivisions
            step.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*(t*t)+(-a+3*b-3*c+d)*(t**3)))
    return step+[points[-1]]
def axes(direction,along=Y):
    d=unit(direction)
    a=unit(np.cross(along if abs(d@along)<.98 else X,d))
    b=unit(np.cross(d,a))
    return np.array([a,b,d]).T
def mat(name,color='FFFFFF',rough=.65,metal=0.):
    existing=bpy.data.materials.get(name)
    if existing: return existing
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    node=m.node_tree.nodes.get('Principled BSDF')
    srgb=[int(color[i:i+2],16)/255. for i in (0,2,4)]
    m.diffuse_color=(*[(c/12.92 if c<.04045 else ((c+.055)/1.055)**2.4) for c in srgb],1.)
    node.inputs['Base Color'].default_value=m.diffuse_color
    node.inputs['Roughness'].default_value=rough
    node.inputs['Metallic'].default_value=metal
    m.use_backface_culling=False
    return m
def coords(a):
    return tuple((float(a[0]),float(-a[2]),float(a[1])))
def empty(name,xyz,parent=None,prior=None):
    obj=bpy.data.objects.new(name,None)
    bpy.context.collection.objects.link(obj)
    if parent: obj.parent=parent
    obj.location=coords(xyz if prior is None else xyz-prior)
    obj.empty_display_size=.03
    return obj

class Part:
    def __init__(self, name, pivot, parent):
        self.name=name
        self.pivot=pivot
        self.parent=parent
        self.xyz=[];self.faces=[];self.indices=[]
        self.uv=[];self.mask=[]
        self.palette=[]
    def add(self,p,uv=(.5,.5),mask=(1.,1.)):
        self.xyz.append(p)
        self.uv.append((float(uv[0]),1.-float(uv[1])))
        self.mask.append((float(mask[0]),1.-float(mask[1])))
        return len(self.xyz)-1
    def face(self,indices,material,flip=False):
        self.faces.append(indices[::-1] if flip else indices)
        if material not in self.palette:self.palette.append(material)
        self.indices.append(self.palette.index(material))
    def strip(self,rows,material,closed=False,flip=False):
        n=len(rows[0])
        for j in range(len(rows)-1):
            r,s=rows[j],rows[j+1]
            for i in range(n if closed else n-1):
                k=(i+1)%n
                self.face([r[i],r[k],s[k],s[i]],material,flip)
    def surface(self,m,n,func,material,flip=False):
        rows=[]
        for j in range(n+1):
            row=[]
            for i in range(m+1):
                u=i/m;t=j/n
                row.append(self.add(func(u,t),(u,1.-t)))
            rows.append(row)
        self.strip(rows,material,False,flip)
        return rows
    def ellipsoid(self,center,radii,material,axis=None,n=18,m=12):
        center=np.array(center)
        basis=np.eye(3) if axis is None else axis
        def ball(u,t):
            a=TAU*u;b=pi*(t-.5)
            return center+basis@(v(sin(a)*cos(b),sin(b),cos(a)*cos(b))*radii)
        self.surface(n,m,ball,material)
    def tube(self,path,radius,material,sides=7,vary=None,up=Y,flat=1.,caps=True,closed=False):
        points=np.array(path)
        if len(points)<2:return
        normal=np.array(up,dtype=float)
        rows=[]
        last=len(points)-1
        if closed:points=np.concatenate((points,points[:1]))
        for j,p in enumerate(points):
            prev=points[(j-1)%(last+1)] if closed else points[max(j-1,0)]
            later=points[(j+1)%(last+1)] if closed else points[min(j+1,last)]
            d=unit(later-prev)
            if abs(normal@d)>.98:normal=Z if abs(Z@d)<.9 else X
            b=unit(np.cross(d,normal));normal=unit(np.cross(b,d))
            t=j/(last+int(closed))
            r=radius*(vary(t) if vary else 1.)
            row=[]
            for i in range(sides):
                a=TAU*i/sides
                q=p+r*(cos(a)*normal*flat+sin(a)*b)
                row.append(self.add(q,(i/sides,t)))
            rows.append(row)
        self.strip(rows,material,True)
        if caps and not closed:
            self.face(rows[0],material,True);self.face(rows[-1],material)
    def finish(self,keys=None,level=0):
        mesh=bpy.data.meshes.new(self.name)
        mesh.from_pydata([coords(p-self.pivot) for p in self.xyz],[],self.faces)
        mesh.update()
        obj=bpy.data.objects.new(self.name,mesh)
        bpy.context.collection.objects.link(obj)
        obj.parent=self.parent
        for material in self.palette:mesh.materials.append(material)
        for idx,poly in enumerate(mesh.polygons):
            poly.material_index=self.indices[idx];poly.use_smooth=True
        for layer_name,data in (('UVMap',self.uv),('Weights',self.mask)):
            layer=mesh.uv_layers.new(name=layer_name)
            lookup=np.array(data,dtype=np.float32)
            order=np.empty(len(mesh.loops),np.int32)
            mesh.loops.foreach_get('vertex_index',order)
            layer.data.foreach_set('uv',lookup[order].ravel())
        mesh.uv_layers.active_index=0
        mesh.uv_layers[0].active_render=True
        if keys:
            obj.shape_key_add(name='Basis')
            for key,shift in keys.items():
                target=obj.shape_key_add(name=key)
                for i,offset in enumerate(shift):
                    if np.any(offset):target.data[i].co+=Vector(coords(offset))
        if level:
            sub=obj.modifiers.new('Surface','SUBSURF')
            sub.levels=level;sub.render_levels=level
            bpy.context.view_layer.objects.active=obj
            bpy.ops.object.modifier_apply(modifier=sub.name)
        return obj
