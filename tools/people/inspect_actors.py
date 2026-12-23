"""Reopen both .blend files and check the deformable meshes without the build process."""
from collections import Counter, defaultdict
import json
import os
from pathlib import Path

import bpy


def hand_boundaries(mesh, begin_inside_sleeve):
    # Keratin uses the same continuous geometry as the fingers. Each hand must
    # have just one boundary, hidden near the proximal end of the sleeve.
    edges = Counter()
    neighbours = defaultdict(set)
    for face in mesh.polygons:
        if mesh.materials[face.material_index].name not in {'Fingers', 'Keratin'}:
            continue
        for a, b in face.edge_keys:
            edges[(a, b)] += 1
            neighbours[a].add(b)
            neighbours[b].add(a)
    assert edges and max(edges.values()) <= 2, 'Non-manifold hand'
    remaining = set(neighbours)
    groups = []
    while remaining:
        stack = [remaining.pop()]
        vertices = set()
        while stack:
            i = stack.pop()
            vertices.add(i)
            new = neighbours[i] & remaining
            remaining -= new
            stack.extend(new)
        groups.append(vertices)
    assert len(groups) == 2, 'Hand or forearm has a disconnected patch'
    keys = mesh.shape_keys.key_blocks
    report = {}
    for group in groups:
        boundary = [(i, j) for (i, j), n in edges.items() if n == 1 and i in group]
        degree = Counter(i for pair in boundary for i in pair)
        assert degree and set(degree.values()) == {2}, 'Unclosed seam'
        # Check that there is only one closed loop, with no open fingertips.
        loop = defaultdict(set)
        for a, b in boundary:
            loop[a].add(b)
            loop[b].add(a)
        pending = [next(iter(loop))]
        seen = set()
        while pending:
            i = pending.pop()
            if i not in seen:
                seen.add(i)
                pending.extend(loop[i])
        assert seen == set(loop), 'An extra hole was found in the palm'
        # The blender Z axis is vertical. The game faces down Blender -Y.
        right = sum(mesh.vertices[i].co.x for i in loop) < 0.
        pose, other = ('Hold', 'Offer') if right else ('Offer', 'Hold')
        assert min(mesh.vertices[i].co.z for i in loop) > begin_inside_sleeve[right], 'Visible wrist cut'
        motion = max((keys[pose].data[i].co - mesh.vertices[i].co).length for i in group)
        spill = max((keys[other].data[i].co - mesh.vertices[i].co).length for i in group)
        assert motion > .021 and spill < .000001, 'Shape key reached the wrong hand'
        report[pose] = dict(vertices=len(group), boundary=len(loop),
                            travel_mm=round(motion * 1000., 2))
    assert set(report) == {'Hold', 'Offer'}
    return report


def inspect(folder, name):
    bpy.ops.wm.open_mainfile(filepath=str(folder / (name + '.blend')), load_ui=False,
                             use_scripts=False)
    objects = bpy.data.objects
    assert {'Head', 'Visage', 'EyeR', 'EyeL', 'Tunic', 'Arms', 'Binding'} <= set(objects.keys())
    meshes = {mesh.name: mesh for mesh in bpy.data.meshes}
    assert len(meshes) == 12 and not bpy.data.libraries and bpy.context.scene.camera
    face, arms = (objects[k].data for k in ('Visage', 'Arms'))
    keys = set()
    for mesh, required in [(face, {'Speak', 'Blink', 'Doubt'}), (arms, {'Hold', 'Offer'})]:
        assert len(mesh.uv_layers) >= 2
        shapes = {k.name for k in mesh.shape_keys.key_blocks}
        assert required <= shapes
        keys |= shapes
    images = [x for x in bpy.data.images if x.source == 'FILE' and x.filepath]
    assert len(images) == 3 and all(x.packed_file is not None for x in images)
    limits = {True: .055, False: .070} if name == 'wu' else {True: .053, False: -.026}
    hands = hand_boundaries(arms, limits)
    count = sum(len(p.vertices) - 2 for mesh in meshes.values() for p in mesh.polygons)
    print('ACTOR_OK', name, count, 'triangles', hands)
    return dict(objects=len(objects), meshes=len(meshes), keys=sorted(keys), hands=hands,
                images=[x.name for x in images], triangles=count)


if __name__ == '__main__':
    root = Path(__file__).resolve().parents[2]
    folder = Path(os.environ.get('ACTOR_OUTPUT', root / 'build' / 'actors')).resolve()
    summary = {name: inspect(folder, name) for name in ('wu', 'chen')}
    (folder / 'inspection.json').write_text(json.dumps(summary, indent=2)+'\n', encoding='utf-8')
