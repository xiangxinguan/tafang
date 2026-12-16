"""Package the two skinned versions from the reduced meshes and the original texture sets."""

import json
import struct
import sys
from pathlib import Path

import numpy as np
from upright_rig import LANDMARKS, rig


def pack(cache, dest, kind, variant):
    hd = variant == "gallery"
    source = np.fromfile(cache / (kind + ".v"), "f").reshape(-1, 8)
    indices = np.fromfile(cache / (kind + "." + variant), "I")
    used, faces = np.unique(indices, return_inverse=True)
    vertices = source[used]
    if kind == "beetle":
        a, b = np.cos(0.55), np.sin(0.55)
        for pair in ([0, 2], [5, 7]):
            vertices[:, pair] = vertices[:, pair] @ np.array([[a, -b], [b, a]])
    p, uv, n = vertices[:, :3], vertices[:, 3:5], vertices[:, 5:]
    bones, ids, weights = rig(kind, p, faces, hd)
    data = bytearray()
    nodes, views, accessors = [], [], []
    doc = {
        "asset": {"version": "2.0", "generator": "Orchard upright cast"},
        "nodes": nodes,
        "bufferViews": views,
        "accessors": accessors,
        "scene": 0,
    }

    def view(raw):
        data.extend(bytes(-len(data) % 4))
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(raw)})
        data.extend(raw)
        return len(views) - 1

    def attr(arr, fmt="f", bounds=False):
        arr = np.asarray(arr, dtype=fmt)
        count, width = arr.shape
        a = {
            "bufferView": view(arr.tobytes()),
            "count": count,
            "type": {1: "SCALAR", 2: "VEC2", 3: "VEC3", 4: "VEC4", 16: "MAT4"}[width],
            "componentType": {"f": 5126, "I": 5125, "B": 5121}[fmt],
        }
        if bounds:
            a.update(min=arr.min(0).tolist(), max=arr.max(0).tolist())
        accessors.append(a)
        return len(accessors) - 1

    bind = []
    for name, (origin, parent) in bones.items():
        node = {"name": name}
        if parent:
            nodes[list(bones).index(parent)].setdefault("children", []).append(len(nodes))
            node["translation"] = (origin - bones[parent][0]).tolist()
        inv = np.eye(4)
        inv[3, :3] = -origin
        bind.append(inv.ravel())
        nodes.append(node)
    doc["skins"] = [{"joints": list(range(len(bones))), "inverseBindMatrices": attr(bind)}]
    attrs = {
        "POSITION": attr(p, bounds=True),
        "NORMAL": attr(n),
        "TEXCOORD_0": attr(uv),
        "JOINTS_0": attr(ids, "B"),
        "WEIGHTS_0": attr(weights),
    }
    primitive = {"attributes": attrs, "indices": attr(faces.reshape(-1, 1), "I"), "material": 0}
    doc["meshes"] = [{"name": kind, "primitives": [primitive]}]
    doc["scenes"] = [{"nodes": [0, len(nodes)]}]
    nodes.append({"name": "Coat", "mesh": 0, "skin": 0})
    mat = json.loads((cache / (kind + ".json")).read_text())
    mat.pop("extensions", None)
    mat["name"] = kind + "Coat"
    mat["doubleSided"] = False
    textures = 3 if "normalTexture" in mat else 1
    doc["materials"] = [mat]
    doc["images"] = []
    for i in range(textures):
        path = cache / (kind + str(i) + (".img" if hd else ".img.jpg"))
        raw = path.read_bytes()
        mime = "image/png" if raw[0] == 137 else "image/jpeg"
        doc["images"].append({"bufferView": view(raw), "mimeType": mime})
    doc["textures"] = [{"source": i} for i in range(textures)]
    data.extend(bytes(-len(data) % 4))
    doc["buffers"] = [{"byteLength": len(data)}]
    meta = json.dumps(doc, separators=(",", ":")).encode()
    meta += b" " * (-len(meta) % 4)
    with (dest / variant / (kind + ".glb")).open("wb") as out:
        out.write(struct.pack("<4sIII4s", b"glTF", 2, 28 + len(meta) + len(data), len(meta), b"JSON"))
        out.write(meta)
        out.write(struct.pack("<I4s", len(data), b"BIN\0"))
        out.write(data)
    print(kind, variant, len(faces) // 3, len(data), len(bones), flush=True)


if __name__ == "__main__":
    root = Path(__file__).resolve().parents[2] / "game/assets/models/wildlife"
    for species in sys.argv[2:] or LANDMARKS:
        for quality in ("battle", "gallery"):
            pack(Path(sys.argv[1]), root, species, quality)
