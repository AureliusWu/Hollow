"""Blender 4.5.18 command-line build. Environment MPFB_DATA points at src/mpfb/data."""
from pathlib import Path
import sys,os
import bpy
here=Path(__file__).resolve().parent
sys.path.insert(0,str(here))
from anatomy import human
from geometry import v,empty
from heads import portrait
from coiffure import comb

root=here.parents[1]
output=root/'assets'/'actors'
output.mkdir(exist_ok=True)
work=Path(os.environ.get('ACTOR_OUTPUT',root/'build'/'actors'))
work.mkdir(parents=True,exist_ok=True)

def build(wu):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    actor='wu' if wu else 'chen'
    xyz=human(wu)
    pivot=v(0,1.376,.059) if wu else v(0,1.47,.025)
    anchor=empty('Head',pivot)
    eye=portrait(xyz,wu,pivot,anchor)
    comb(eye,wu,pivot,anchor)
    from wardrobe import clothes
    clothes(xyz,wu)
    bpy.context.view_layer.update()
    path=output/(actor+'.glb')
    result=bpy.ops.export_scene.gltf(
        filepath=str(path),export_format='GLB',export_yup=True,
        export_image_format='NONE',export_texcoords=True,export_normals=True,
        export_tangents=False,export_morph=True,export_morph_normal=True,
        export_animations=False,export_materials='EXPORT',export_cameras=False,
        export_lights=False,export_draco_mesh_compression_enable=False)
    if 'FINISHED' not in result:raise RuntimeError('GLB export failed')
    print('ACTOR_EXPORTED',actor,path.stat().st_size, sum(sum(len(f.vertices)-2 for f in m.polygons) for m in bpy.data.meshes),'triangles',flush=True)
    from studio import prepare
    prepare(root,actor,wu)
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(work/(actor+'.blend')),compress=True)

for actor in [False,True]:build(actor)
