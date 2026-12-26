"""Original prop workshop for 旧梦乡 6.0. Units are metres.
blender --background --factory-startup --python-exit-code 1 --python tools/v60/props.py
All geometry, enamel flowers, tool silhouettes and colour values are authored here.
Saved project masters go to ignored build/atelier60; GLBs are distributable inputs.
"""
from pathlib import Path
import math
from math import pi, cos, sin
import bpy
import bmesh
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/atelier/street"
WORK = ROOT / "build/atelier60"
for folder in (OUT, WORK):
    folder.mkdir(exist_ok=True, parents=True)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.unit_settings.system = "METRIC"
# Factory screens can include a file browser rooted in the creator's user
# profile. Keep the editable masters relative to the current blend file.
for screen in bpy.data.screens:
    for area in screen.areas:
        for space in area.spaces:
            if space.type == "FILE_BROWSER" and space.params is not None:
                space.params.directory = b"//"
palette = {}


def tone(name, code, metal=0.0, rough=0.5):
    def srgb(k):
        k = k / 255.
        return k/12.92 if k < .04045 else ((k+.055)/1.055)**2.4
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = [srgb(int(code[i:i+2], 16)) for i in (0, 2, 4)] + [1.]
    mat.metallic, mat.roughness = metal, rough
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    for key, value in (("Base Color", mat.diffuse_color), ("Metallic", metal), ("Roughness", rough)):
        shader.inputs[key].default_value = value
    palette[name] = mat
    return mat


bone = tone("Ivory glaze", "e6d7af", .06, .26)
jade = tone("Kingfisher enamel", "28706d", .17, .25)
blue = tone("Cobalt rim", "244364", .04, .23)
iron = tone("Iron oxide", "463834", .46, .61)
black = tone("Rubber", "242927", .05, .75)
tin = tone("Tinned steel", "b5b5a2", .58, .29)
steel = tone("Pitted steel", "696c63", .52, .58)
brass = tone("Machined brass", "daaa61", .6, .32)
copper = tone("Raw copper", "bd6944", .55, .43)
red = tone("Cinnabar petals", "ab3027", .05, .37)
honey = tone("Apricot", "e49b45", .02, .35)
wood = tone("Worn handles", "904e2c", .02, .52)


def attach(mat):
    obj = bpy.context.object
    obj.data.materials.append(mat)
    return obj


def box(p, d, mat, bevel=.0015, angle=0.):
    bpy.ops.mesh.primitive_cube_add(size=1., location=p)
    obj = attach(mat)
    obj.dimensions = d
    obj.rotation_euler[1] = angle
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        mod = obj.modifiers.new("Softened edges", "BEVEL")
        mod.width = min(bevel, min(d)*.35)
        mod.segments = 2
        bpy.ops.object.modifier_apply(modifier=mod.name)
    return obj


def link(a, b, r, mat, tip=None, n=12):
    axis = Vector(b)-Vector(a)
    bpy.ops.mesh.primitive_cone_add(vertices=n, radius1=r, radius2=tip if tip is not None else r,
                                    depth=axis.length, location=(Vector(a)+Vector(b))*.5)
    ob = attach(mat)
    ob.rotation_euler = axis.to_track_quat('Z','Y').to_euler()
    return ob


def ball(p, radii, mat, n=12, segments=8):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=n, ring_count=segments, radius=1., location=p)
    obj = attach(mat)
    obj.scale = radii
    for face in obj.data.polygons:
        face.use_smooth = True
    return obj


def torus(p, r, wire, mat, side=False, n=48):
    bpy.ops.mesh.primitive_torus_add(major_segments=n, minor_segments=10, major_radius=r,
                                    minor_radius=wire, location=p, rotation=(pi/2 if side else 0,0,0))
    obj = attach(mat)
    for face in obj.data.polygons:
        face.use_smooth = True
    return obj


def pottery(profile, mat, count=80):
    vertices, faces = [], []
    for r, height in profile:
        vertices += [(r*cos(i*2*pi/count),r*sin(i*2*pi/count),height) for i in range(count)]
    for row in range(len(profile)-1):
        for i in range(count):
            a = row*count+i
            b = row*count+(i+1)%count
            faces.append((a,b,b+count,a+count))
    mesh = bpy.data.meshes.new("Turned vessel")
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new("Spun", mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    for face in mesh.polygons:
        face.use_smooth = True


def save(name):
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name, obj.data.name = name, name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=.000005)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    for f in bm.faces:
        assert f.calc_area() > 1e-13, ("degenerate face", name)
    uv = bm.loops.layers.uv.verify()
    for f in bm.faces:
        axis = max(range(3), key=lambda i: abs(f.normal[i]))
        for corner in f.loops:
            v = corner.vert.co
            corner[uv].uv = (v[(axis+1)%3]*.7+.5, v[(axis+2)%3]*.7+.5)
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()
    assert not obj.data.validate(), name
    print("PROP", name, len(obj.data.vertices), "vertices", tuple(round(v, 3) for v in obj.dimensions))
    bpy.ops.wm.save_as_mainfile(filepath=str(WORK/(name+".blend")), check_existing=False)
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+".glb")), export_format="GLB",
        export_yup=True, export_apply=True, export_normals=True, export_texcoords=True,
        export_animations=False, export_cameras=False, export_lights=False, use_selection=True)
    bpy.ops.object.delete(use_global=False)


def wheel():
    for r, wire, mat in [(.341,.024,black),(.32,.009,tin),(.306,.009,steel),(.313,.003,brass)]:
        torus((0,0,0),r,wire,mat,True,72)
    for side in [-1.,1.]:
        torus((0,side*.019,0),.331,.0026,iron,True,64)
        for i in range(16):
            a = (i+side*.25)*pi/8
            b = a + (.47 if i%2 else -.47)
            link((.056*cos(a),side*.04,.056*sin(a)),(.303*cos(b),0,.303*sin(b)),.0019,tin,n=6)
            link((.291*cos(b),0,.291*sin(b)),(.31*cos(b),0,.31*sin(b)),.0038,brass,n=8)
        link((0,side*.029,0),(0,side*.042,0),.065,steel,n=48)
        torus((0,side*.043,0),.06,.0026,brass,True)
        link((0,side*.042,0),(0,side*.059,0),.043,tin,.036,n=36)
        link((0,side*.059,0),(0,side*.074,0),.026,iron,n=6)
        link((0,side*.074,0),(0,side*.086,0),.013,steel,n=16)
    link((0,.04,0),(0,-.04,0),.041,copper,n=36)
    link((0,0,-.314),(0,0,-.275),.005,brass)
    link((0,0,-.292),(0,0,-.269),.008,black)
    # Distinct ochre patch and a flat brass shoulder for a legible maker's mark.
    for i in range(13):
        a = i*.020
        box((.331*sin(a),-.022,.331*cos(a)),(.007,.004,.012),honey,.0003,a)
    box((0,-.056,.087),(.152,.013,.048),brass,.004)
    for s in [-1.,1.]:
        link((s*.066,-.064,.087),(s*.066,-.069,.087),.004,iron)
    save("PostWheel")


def kit():
    # Bench-top vise, sliding jaw, T bar and cast foot.
    for z, r, h, mat in [(.012,.095,.02,iron),(.029,.075,.019,jade),(.052,.055,.028,steel)]:
        link((.29,0,z-h/2),(.29,0,z+h/2),r,mat,n=32)
    box((.29,0,.089),(.172,.114,.073),jade,.012)
    for x in [.225,.379]:
        box((x,0,.128),(.045,.145,.073),jade,.009)
        box((x,0,.167),(.049,.148,.014),tin,.002)
    link((.15,0,.10),(.42,0,.10),.019,steel)
    link((.402,0,.10),(.437,0,.10),.026,iron)
    link((.424,-.121,.046),(.424,.103,.146),.007,brass)
    for p in [(.424,-.121,.046),(.424,.103,.146)]:
        ball(p,(.013,)*3,tin)
    for i in range(3):
        y = -.125+i*.085
        x = -.225 + i*.032
        link((x-.115,y,.011),(x+.095,y,.011),.01,steel,n=6)
        torus((x-.121,y,.011),.023-i*.002,.007,tin,n=16)
        for s in [-1.,1.]:
            link((x+.082,y,.011),(x+.104,y+s*.019,.011),.011,tin)
            link((x+.104,y+s*.019,.011),(x+.128,y+s*.019,.011),.011,tin,.007)
    for i in range(2):
        x = -.485+i*.055
        link((x,-.13,.021),(x,-.01,.021),.018,red if i else wood,.015)
        link((x,-.01,.021),(x,.132,.021),.005,tin)
        box((x,.137,.021),(.012,.019,.004),steel)
    save("HandTools")


def bowl():
    # Separate rolled lip, porcelain lining, foot ring and hairline fracture.
    pottery([(0,.007),(.045,.007),(.046,.002),(.05,.002),(.052,.008),(.069,.015),
             (.089,.032),(.103,.058),(.111,.087),(.11,.09),(.108,.089),
             (.099,.059),(.086,.034),(.067,.019),(.046,.012),(0,.012)],bone)
    torus((0,0,.09),.111,.004,blue,n=80)
    torus((0,0,.076),.1083,.0009,red,n=80)
    torus((0,0,.072),.107,.001,blue,n=80)
    torus((0,0,.002),.048,.0018,blue)
    # Painted blossoms and leaves follow the sloping body of the bowl.
    for j in range(6):
        angle = 2*pi*j/6
        def petal(a, z, u, h, mat, twist=0.):
            r = .089+(z-.032)*.5385 if z<.058 else .103+(z-.058)*.276
            ob = ball((r*cos(a),r*sin(a),z),(.0012,u,h),mat,10,6)
            ob.rotation_euler = (twist,.445,a)
        for i in range(6):
            a = i*pi/3
            petal(angle+.065*sin(a),.05+.006*cos(a),.0043,.0066,red,-a)
        petal(angle,.05,.004,.004,honey)
        for s in [-1.,1.]:
            petal(angle+s*.182,.046,.0037,.010,jade,s*.92)
            petal(angle+s*.234,.055,.0033,.008,jade,-s*1.15)
            petal(angle+s*.314,.05,.0025,.0025,red)
    crack = [(.001,-.112,.09),(-.005,-.109,.079),(.002,-.107,.068),
             (-.002,-.104,.059),(.004,-.098,.048),(.002,-.092,.036),
             (.005,-.08,.024),(-.002,-.061,.011),(0,-.048,.005)]
    for a,b in zip(crack,crack[1:]):
        link(a,b,.0009,iron,n=6)
    for y,z in [(-.11,.078),(-.101,.052)]:
        for s in [-1.,1.]:
            ball((s*.012,y+.002,z),(.0028,)*3,iron)
            link((s*.012,y+.003,z),(s*.012,y-.003,z),.0018,brass)
        link((-.012,y-.003,z),(.012,y-.003,z),.0018,brass)
    ball((0,-.111,.09),(.009,.0046,.0042),iron)
    save("EnamelBowl")


def lamp():
    pottery([(.166,-.158),(.171,-.153),(.135,-.103),(.083,-.068),(.06,-.019),
             (.057,.0),(0,.0),(0,-.006),(.05,-.006),(.054,-.023),(.078,-.072),
             (.131,-.108),(.162,-.154),(.166,-.158)],jade,48)
    torus((0,0,-.155),.167,.004,brass)
    for r,z in [(.056,.0),(.042,.025),(.032,.047)]:
        link((0,0,z),(0,0,z+.025),r,steel,r*.85,n=36)
        torus((0,0,z),r,.003,brass)
    for s in [-1.,1.]:
        link((s*.064,0,-.046),(s*.092,0,-.046),.017,brass)
        link((s*.092,0,-.046),(s*.086,0,.071),.009,iron)
        link((s*.086,0,.071),(0,0,.128),.009,iron)
    save("SwitchShade")
    # Separated layer: slide a copper shutter under the existing glass.
    for i in range(6):
        box((0,0,.012*i),(.331-i*.019,.265-i*.015,.012),steel if i%2 else iron)
    box((.166,0,.028),(.029,.058,.033),brass)
    save("LampCover")


def knot():
    for sign in [-1.,1.]:
        for i in range(14):
            t = i*pi/7
            u = (i+1)*pi/7
            def loop(a):
                return (sign*(.039+.04*cos(a)),.009*sin(a),.021*sin(a)+.015*cos(a))
            link(loop(t),loop(u),.008,bone,n=8)
        for i in range(12):
            def tail(a):
                return (sign*(.022*a+.012*sin(a*4)),.007*cos(a*6),-a*(.134+.026*sign))
            link(tail(i/12),tail((i+1)/12),.011,bone,n=8)
    ball((0,0,.002),(.022,.016,.021),bone)
    save("NewLinen")


if __name__ == "__main__":
    for builder in [wheel, kit, bowl, lamp, knot]:
        builder()
