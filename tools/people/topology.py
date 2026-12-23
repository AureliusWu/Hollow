"""Inspect the actual triangulated surface. Run on a packed working file.
Only changes the active session, never overwrites the .blend.
"""
import bpy
import pathlib

scene=bpy.context.scene
source=pathlib.Path(bpy.data.filepath)
assert source.is_file() and 'Visage' in bpy.data.objects and 'Tunic' in bpy.data.objects
scene.render.engine='CYCLES'
scene.cycles.samples=10
scene.cycles.use_denoising=False
scene.cycles.max_bounces=2
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.render.filepath=str(source.with_name(source.stem+'-topology.png'))

def mesh_material(skin):
    mat=bpy.data.materials.new('Grid')
    mat.use_nodes=True
    tree=mat.node_tree
    tree.nodes.clear()
    frame=tree.nodes.new('ShaderNodeWireframe')
    frame.use_pixel_size=True
    frame.inputs[0].default_value=.88 if skin else .43
    color=tree.nodes.new('ShaderNodeMixRGB')
    color.inputs[1].default_value=(.44,.53,.49,1.) if skin else (.16,.24,.25,1.)
    color.inputs[2].default_value=(.018,.052,.05,1.) if skin else (.025,.057,.066,1.)
    tree.links.new(frame.outputs[0],color.inputs[0])
    bsdf=tree.nodes.new('ShaderNodeBsdfDiffuse')
    tree.links.new(color.outputs[0],bsdf.inputs[0])
    output=tree.nodes.new('ShaderNodeOutputMaterial')
    tree.links.new(bsdf.outputs[0],output.inputs['Surface'])
    return mat

head=mesh_material(True)
cloth=mesh_material(False)
for obj in scene.objects:
    if obj.type!='MESH':
        continue
    for slot in obj.material_slots:
        name=slot.material.name
        if name not in ['Lens','Steel','Tarnish','Sclera','Jade','Ivory','Pad','MouthUmber']:
            slot.material=head if name in ['PaintedSkin','Fingers'] else cloth
scene.world.color=(.026,.045,.052)
bpy.ops.render.render(write_still=True)
