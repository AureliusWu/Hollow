"""Check the shipping assets without Blender, Godot or the source audio reels."""
import argparse
import hashlib
import json
import math
from pathlib import Path
import struct
import wave

PROJECT = Path(__file__).resolve().parents[2]
ART = PROJECT / "assets/atelier/street"
SOUND = PROJECT / "assets/sound/street"
TYPES = {5126: "f", 5125: "I", 5123: "H", 5121: "B"}


def reference_digest(path):
    """Blender can serialize identical opaque triangles in a different order.

    Sort full triples inside a single primitive on a copy, preserving winding,
    duplicate counts, UVs, normals, positions, transforms and all materials.
    Never change a shipping asset. Never reorder translucent triangles.
    """
    blob = bytearray(path.read_bytes())
    if path.suffix == ".glb":
        length, = struct.unpack_from("<I", blob, 12)
        scene = json.loads(blob[20:20+length])
        for mesh in scene["meshes"]:
            for part in mesh["primitives"]:
                material = scene["materials"][part["material"]]
                if material.get("alphaMode", "OPAQUE") == "BLEND":
                    continue
                channel = scene["accessors"][part["indices"]]
                view = scene["bufferViews"][channel["bufferView"]]
                fmt = struct.Struct("<" + 3*TYPES[channel["componentType"]])
                assert part.get("mode", 4) == 4 and "byteStride" not in view
                assert channel["type"] == "SCALAR" and channel["count"] % 3 == 0
                start = 28 + length + view.get("byteOffset", 0) + channel.get("byteOffset", 0)
                end = start + fmt.size * (channel["count"] // 3)
                faces = sorted(fmt.iter_unpack(blob[start:end]))
                for index, face in enumerate(faces):
                    fmt.pack_into(blob, start + index*fmt.size, *face)
    return hashlib.sha256(blob).hexdigest()


def inspect_mesh(path):
    payload = path.read_bytes()
    assert struct.unpack_from("<4sII", payload) == (b"glTF", 2, len(payload))
    length, kind = struct.unpack_from("<I4s", payload, 12)
    assert kind == b"JSON"
    gltf = json.loads(payload[20:20+length])
    size, kind = struct.unpack_from("<I4s", payload, 20+length)
    assert kind == b"BIN\0" and size == len(payload)-28-length
    data = memoryview(payload)[28+length:]
    assert all("uri" not in entry for key in ("images", "buffers") for entry in gltf.get(key, []))

    def read(index):
        acc = gltf["accessors"][index]
        view = gltf["bufferViews"][acc["bufferView"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[acc["type"]]
        layout = struct.Struct("<" + TYPES[acc["componentType"]] * n)
        start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
        stride = view.get("byteStride", layout.size)
        assert start + stride*(acc["count"]-1)+layout.size <= view.get("byteOffset", 0)+view["byteLength"]
        for i in range(acc["count"]):
            yield layout.unpack_from(data, start+i*stride)

    triangles = 0
    coords = []
    for mesh in gltf["meshes"]:
        for primitive in mesh["primitives"]:
            assert primitive.get("mode", 4) == 4
            attrs = primitive["attributes"]
            points = list(read(attrs["POSITION"]))
            normals = list(read(attrs["NORMAL"]))
            tex = list(read(attrs["TEXCOORD_0"]))
            assert len(points) == len(normals) == len(tex) and points
            assert all(math.isfinite(x) for v in points+normals+tex for x in v)
            assert all(abs(math.hypot(*n)-1.) < .002 for n in normals)
            assert len(set(tex)) >= 3
            indices = [n[0] for n in read(primitive["indices"])]
            assert len(indices) % 3 == 0 and max(indices) < len(points)
            assert all(len(set(indices[j:j+3])) == 3 for j in range(0, len(indices), 3))
            triangles += len(indices)//3
            coords.extend(points)
    span = [max(a)-min(a) for a in zip(*coords)]
    assert min(span) > .002 and .05 < max(span) < 1.2
    return f"{triangles:,} triangles, " + " × ".join(f"{v:.3f}" for v in span)+" m"


def inspect_audio(path):
    with wave.open(str(path), "rb") as f:
        assert f.getsampwidth() == 2 and f.getframerate() == 48000
        channels = f.getnchannels()
        assert channels == (2 if path.stem == "empty_bench" else 1)
        seconds = f.getnframes()/f.getframerate()
        pcm = f.readframes(f.getnframes())
        peak = max(abs(v[0]) for v in struct.iter_unpack("<h", pcm))/32768.
        assert .04 < peak < .98 and .12 < seconds < 14.
        assert seconds > 10 if path.stem == "empty_bench" else seconds < 2
    return f"{seconds:.3f} s, {channels} ch, {peak:.3f} peak"


def inspect_print(path):
    with path.open("rb") as f:
        header = f.read(24)
    assert header[:8] == b"\x89PNG\r\n\x1a\n"
    width, height = struct.unpack_from(">II", header, 16)
    assert width >= 1024 and 1.44 < width/height < 1.56
    return f"{width} × {height}"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verify", action="store_true", help="Compare with v6 shipping references")
    opts = parser.parse_args()
    if not __debug__:
        raise RuntimeError("Use regular Python with assertions enabled")
    files = [*sorted(ART.glob("*.glb")), *sorted(ART.glob("*.png")), *sorted(SOUND.glob("*.wav"))]
    assert len(files) == 15
    for file in files:
        info = {".glb": inspect_mesh, ".wav": inspect_audio, ".png": inspect_print}[file.suffix](file)
        digest = hashlib.sha256(file.read_bytes()).hexdigest()
        print(f"| {file.name} | {info} | {digest} |")
    if opts.verify:
        refs = Path(__file__).with_name("reference.json")
        expected = json.loads(refs.read_text(encoding="utf-8"))
        actual = {file.name: reference_digest(file) for file in files}
        diff = sorted(name for name in expected.keys() | actual.keys()
                      if actual.get(name) != expected.get(name))
        if diff:
            raise ValueError("Different sources " + ", ".join(diff))
        print("All 15 references match (opaque triangle order ignored).")
