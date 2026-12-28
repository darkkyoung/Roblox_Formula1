"""Export the existing Formula23 Blender model into the four runtime mesh modules.

blender -b assets/Formula23.blend --python-exit-code 1 --python tools/export_live_mesh.py -- --check
blender -b assets/Formula23.blend --python-exit-code 1 --python tools/export_live_mesh.py
Does not reset Blender, change physics, render, or upload Roblox assets.
"""
import argparse
import math
import os
from pathlib import Path
import sys
import tempfile

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
GROUPS = ("Paint", "Trim", "Accent", "Carbon", "Alloy", "Visor", "Helmet", "Light",
          "TireF", "TireR", "RimF", "RimR")
WHEELS = {"TireF", "TireR", "RimF", "RimR"}
MAX_TRIANGLES = 19500  # project budget, not a promised Roblox memory limit
MAX_GROUP_TRIANGLES = 10000
MAX_MODULE_BYTES = 199999

def lua(values):
    return "{" + ",".join(f"{v:.6g}" for v in values) + "}"

def axes(v):
    return (v.x, v.z, -v.y)

def export_group(name, depsgraph):
    source = bpy.data.objects.get(name)
    if source is None or source.type != "MESH":
        raise ValueError(f"Missing required mesh object: {name}")
    obj = source.evaluated_get(depsgraph)
    mesh = obj.to_mesh()
    try:
        mesh.calc_loop_triangles()
        matrix = obj.matrix_world.copy()
        linear = matrix.to_3x3()
        if linear.determinant() <= 0:
            raise ValueError(f"{name}: mirrored or singular transform; apply transforms and recalculate normals in Blender")
        normal_transform = linear.inverted().transposed()
        # Wheels are cloned at physics-defined axle positions; their display
        # placement in Blender is intentionally excluded from the exported mesh.
        identity = all(abs(linear[i][j] - int(i == j)) < 1e-8 for i in range(3) for j in range(3))
        pos = [axes((linear @ p.co if name in WHEELS else matrix @ p.co)) for p in mesh.vertices]
        if not pos:
            raise ValueError(f"Empty mesh: {name}")
        lo = [min(p[i] for p in pos) for i in range(3)]
        hi = [max(p[i] for p in pos) for i in range(3)]
        center = [(a + b) / 2 for a, b in zip(lo, hi)]
        size = [b - a for a, b in zip(lo, hi)]
        if not all(math.isfinite(x) for x in [*center, *size]) or min(size) <= .000001:
            raise ValueError(f"Invalid mesh bounds: {name}")
        if max(size) > 8 or max(abs(x) for x in center) > 5:
            raise ValueError(f"{name}: dimensions/origin exceed the metre-scale car envelope")
        vertices = [round((p[i] - center[i]) * 1000) for p in pos for i in range(3)]
        normals = [round(v * 1000) for p in mesh.vertices
                   for v in axes(p.normal if identity else (normal_transform @ p.normal).normalized())]
        tris = []
        for tri in mesh.loop_triangles:
            a, b, c = [Vector(vertices[3*i:3*i+3]) for i in tri.vertices]
            if (b-a).cross(c-a).length_squared > 0:
                tris.extend(i+1 for i in tri.vertices)
        count = len(tris) // 3
        if not 0 < count <= MAX_GROUP_TRIANGLES:
            raise ValueError(f"{name}: {count} triangles outside project budget")
        line = ('{name="' + name + '",center=' + lua(center) + ',size=' + lua(size)
                + ',v=' + lua(vertices) + ',n=' + lua(normals) + ',t=' + lua(tris) + '}')
        print(f"{name:8} | {len(pos):5} vertices | {count:5} triangles")
        return line, count
    finally:
        obj.to_mesh_clear()

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Compare without writing")
    parser.add_argument("--output-dir", type=Path, default=ROOT / "src")
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else [])
    if not bpy.data.filepath:
        raise ValueError("Open the Formula23 .blend file before exporting")
    depsgraph = bpy.context.evaluated_depsgraph_get()
    data = [export_group(name, depsgraph) for name in GROUPS]
    count = sum(n for _, n in data)
    if count > MAX_TRIANGLES:
        raise ValueError(f"{count} triangles exceeds project budget {MAX_TRIANGLES}")
    groups = [line for line, _ in data]
    chunks = [[], [], [], []]
    for g in sorted(groups, key=len, reverse=True):
        min(chunks, key=lambda a: sum(map(len, a))).append(g)
    outputs = {args.output_dir / f"MeshData{i+1}.lua": ("return {\n"+",\n".join(v)+"\n}\n").encode("utf-8")
               for i, v in enumerate(chunks)}
    if any(len(data) > MAX_MODULE_BYTES for data in outputs.values()):
        raise ValueError("Mesh module exceeds the existing build's 200 KB source limit")
    if args.check:
        stale = [p.name for p, data in outputs.items() if not p.exists() or p.read_bytes().replace(b"\r\n", b"\n") != data]
        if stale:
            raise ValueError("Generated mesh differs: " + ", ".join(stale))
        print("PASS | all four mesh modules reproduce the Blender file")
    else:
        args.output_dir.mkdir(parents=True, exist_ok=True)
        # All data is validated before writing. Replace files individually rather
        # than exposing partially written Lua source to the Rojo watcher.
        for p, data in outputs.items():
            if p.exists() and p.read_bytes().replace(b"\r\n", b"\n") == data:
                continue
            with tempfile.NamedTemporaryFile(dir=p.parent, suffix=".tmp", delete=False) as f:
                f.write(data)
                temp = Path(f.name)
            try:
                os.replace(temp, p)
            finally:
                temp.unlink(missing_ok=True)
        print("PASS | mesh modules exported; stop/restart Studio Play to recreate cars")
    print(f"Total: {count} triangles")

if __name__ == "__main__":
    main()
