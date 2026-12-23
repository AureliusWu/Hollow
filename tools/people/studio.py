"""Portable, packed Blender working copies. The runtime uses its own spatial shaders."""
import bpy
from mathutils import Vector
from math import atan2, pi
from geometry import ease, mix
import numpy as np

def prepare(root,actor,wu):
    images={}
    for label in (actor,actor+'_profile','textiles'):
        image=bpy.data.images.load(str(root/'assets'/'atelier'/(label+'.png')),check_existing=True)
        image.pack()
        images[label]=image
    def coords(mesh,label,data):
        layer=mesh.uv_layers.new(name=label)
        order=np.empty(len(mesh.loops),np.int32)
        mesh.loops.foreach_get('vertex_index',order)
        layer.data.foreach_set('uv',np.array(data,dtype=np.float32)[order].ravel())
    def node(name,xy):
        n=graph.nodes.new(name)
        n.location=xy
        return n
    def tex(plate,channel,offset):
        uv=node('ShaderNodeUVMap',(-1420,offset))
        uv.uv_map=channel
        sample=node('ShaderNodeTexImage',(-1200,offset))
        sample.image=images[plate]
        sample.extension='EXTEND'
        graph.links.new(uv.outputs[0],sample.inputs[0])
        return sample.outputs[0]
    def lerp(c0,c1,amount,at,method='MIX'):
        n=node('ShaderNodeMixRGB',at)
        n.blend_type=method
        for slot,value in enumerate((amount,c0,c1)):
            inlet=n.inputs[slot]
            if hasattr(value,'node'): graph.links.new(value,inlet)
            else: inlet.default_value=value
        return n.outputs[0]
    head=bpy.data.meshes['Visage']
    side=[];throat=[];ambient=[]
    for point in head.vertices:
        x,z,y=point.co
        u=.068+((.114 if wu else .132)+z)*(4.68 if wu else 3.74)
        if u<.313:u=.313+(.313-u)*.48
        v=(.427 if wu else .401)+((.110 if wu else .124)-y)*(3.18 if wu else 2.99)
        side.append((min(.87,u),1.-max(.06,min(v,.928))))
        throat.append((.5+x*1.7-z*.42,1.-max(.817,min(.932,.852-y*1.2+z*.24))))
        ambient.append((1.-ease(0.,.036,y),0))
    for channel,data in (('Profile',side),('Throat',throat),('StudioBlend',ambient)):
        coords(head,channel,data)
    head.uv_layers['UVMap'].active_render=True
    dyes={'TwillBlue':(0,0,(1.8,2.2,2.2,1.)), 'CottonGreen':(1,0,(.91,1.17,1.415,1.)), 'Knit':(0,1,(.156,.292,.386,1.)),
          'Canvas':(0,1,(1.,1.09,1.14,1.)), 'Linen':(0,1,(1.3,1.45,1.59,1.)),
          'TrouserWeave':(1,1,(.8,.94,1.01,1.))}
    for mat in bpy.data.materials:
        if not mat.use_nodes:continue
        graph=mat.node_tree
        shader=graph.nodes.get('Principled BSDF')
        if not shader: continue
        target=shader.inputs['Base Color']
        if mat.name=='PaintedSkin':
            mask=node('ShaderNodeUVMap',(-1390,-640))
            mask.uv_map='Weights'
            fac=node('ShaderNodeSeparateXYZ',(-1020,-640))
            graph.links.new(mask.outputs[0],fac.inputs[0])
            occ=node('ShaderNodeMath',(-765,-600))
            occ.operation='SUBTRACT'
            occ.inputs[0].default_value=1.
            graph.links.new(fac.outputs[1],occ.inputs[1])
            neck=node('ShaderNodeUVMap',(-1390,-875))
            neck.uv_map='StudioBlend'
            mix=node('ShaderNodeSeparateXYZ',(-1110,-875))
            graph.links.new(neck.outputs[0],mix.inputs[0])
            field=lerp(tex(actor+'_profile','Profile',95),tex(actor,'Throat',-232),mix.outputs[0],(-833,-90))
            skin=lerp(field,tex(actor,'UVMap',430),fac.outputs[0],(-598,235))
            shaded=lerp(skin,occ.outputs[0],1.,(-371,237),'MULTIPLY')
            graph.links.new(shaded,target)
        if mat.name in dyes:
            x,y,gain=dyes[mat.name]
            uv=node('ShaderNodeUVMap',(-1350,127))
            uv.uv_map='UVMap'
            m=node('ShaderNodeMapping',(-1100,127))
            m.inputs['Scale'].default_value=(.47,.47,1.)
            m.inputs['Location'].default_value=(.016+.5*x,.016+.5*(1-y),0.)
            atlas=node('ShaderNodeTexImage',(-801,130))
            atlas.image=images['textiles']
            graph.links.new(uv.outputs[0],m.inputs[0])
            graph.links.new(m.outputs[0],atlas.inputs[0])
            graph.links.new(lerp(atlas.outputs[0],gain,1.,(-427,180),'MULTIPLY'),target)
        if mat.name=='Lens':
            shader.inputs['Alpha'].default_value=.058
            mat.diffuse_color=(.63,.72,.79,.058)
        if mat.name=='Sclera':
            radial=node('ShaderNodeTexCoord',(-1315,163))
            delta=node('ShaderNodeVectorMath',(-1068,163))
            delta.operation='DISTANCE'
            delta.inputs[1].default_value=(.5,.0,.5)
            graph.links.new(radial.outputs['Generated'],delta.inputs[0])
            ramp=node('ShaderNodeValToRGB',(-707,165))
            ramp.color_ramp.elements[0].position=.077
            ramp.color_ramp.elements[0].color=(.006,.003,.003,1)
            ramp.color_ramp.elements[1].position=.219
            ramp.color_ramp.elements[1].color=(.38,.23,.165,1)
            ramp.color_ramp.elements.new(.132).color=(.085,.035,.013,1.)
            ramp.color_ramp.elements.new(.195).color=(.016,.008,.005,1.)
            graph.links.new(delta.outputs[1],ramp.inputs[0])
            graph.links.new(ramp.outputs[0],target)
    scene=bpy.context.scene
    scene.world=bpy.data.worlds.new('Ink')
    scene.world.color=(.053,.089,.091)
    scene.render.engine='CYCLES'
    scene.cycles.samples=24
    target=Vector((0,0,1.32 if wu else 1.42))
    for label,pos,color,power,radius in [('Lamp',(-1.4,-2.1,2.4),(1.,.765,.53),165,1.45),
             ('Window',(2.,-.8,2.2),(.64,.85,1.),95,2.0),('Back',(-.4,1.3,2.3),(.61,.78,1.),202,1.2)]:
        data=bpy.data.lights.new(label,'AREA')
        data.energy=power
        data.color=color
        data.size=radius
        obj=bpy.data.objects.new(label,data)
        scene.collection.objects.link(obj)
        obj.location=pos
        obj.rotation_euler=(target-obj.location).to_track_quat('-Z','Y').to_euler()
        obj.hide_set(True)
    cam=bpy.data.objects.new('Portrait',bpy.data.cameras.new('Portrait'))
    scene.collection.objects.link(cam)
    cam.location=(-.215,-1.2,1.473 if wu else 1.562)
    cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.lens=64
    scene.camera=cam
    cam.hide_set(True)
    scene.render.resolution_x=960
    scene.render.resolution_y=1080
    scene.render.resolution_percentage=100
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type=='VIEW_3D':
                view=area.spaces.active
                view.region_3d.view_distance=1.41
                view.region_3d.view_location=target
                view.region_3d.view_rotation=cam.rotation_euler.to_quaternion()
                view.shading.color_type='MATERIAL'
                view.overlay.show_overlays=False
    bpy.data.texts.new('README.txt').write('Hollow 3.0   /   '+actor+'\nPacked Blender editing copy. F12 to render. Runtime uses palette.gd.\nVisage shape keys are Blink, Speak and Doubt. Pivots are in metres.\nHead and hand topology from MPFB (CC0). See docs/ART-3.0.md.\n')
