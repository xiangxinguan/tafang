"""Extract the textured mesh from the supplied Hunyuan and Miora GLBs."""

import json
import pathlib
import struct
import sys

import numpy as np

names = ["灰尾鼠", "疾跑鼬", "硬壳甲虫", "背篓浣熊", "赤尾狐", "黑熊首领"]
kinds = ["mouse", "weasel", "beetle", "raccoon", "fox", "bear"]


def extract(f, k):
    with f.open("rb") as s:
        s.seek(12)
        j = json.loads(s.read(struct.unpack("<II", s.read(8))[0]))
        s.read(8)
        base = s.tell()

        def read(idx):
            a = j["accessors"][idx]
            view = j["bufferViews"][a["bufferView"]]
            return np.memmap(
                f,
                mode="r",
                offset=base + view.get("byteOffset", 0) + a.get("byteOffset", 0),
                shape=(a["count"], {"VEC3": 3, "VEC2": 2, "SCALAR": 1}[a["type"]]),
                dtype={5126: "f", 5125: "I", 5123: "H"}[a["componentType"]],
            )

        def pixels(im):
            v = j["bufferViews"][im["bufferView"]]
            s.seek(base + v.get("byteOffset", 0))
            return s.read(v["byteLength"])

        for i, tex in enumerate(j["textures"]):
            img = pixels(j["images"][tex["source"]])
            pathlib.Path(k + str(i) + ".img").write_bytes(img)
        pathlib.Path(k + ".json").write_text(json.dumps(j["materials"][0]))
        pr = j["meshes"][0]["primitives"][0]
        pos, norm, uv = [read(pr["attributes"][a]) for a in ["POSITION", "NORMAL", "TEXCOORD_0"]]
        idx = read(pr["indices"]).astype("I").ravel()
        if len(j["nodes"]) > 1:
            rot = np.array(j["nodes"][1]["matrix"], dtype="f").reshape(4, 4)[:3, :3]
            pos = pos @ rot
            norm = norm @ rot
            # Collapse repeated corners while retaining UV charts.
            bits = np.ascontiguousarray(np.column_stack((pos, uv))).view("V20").ravel()
            _, keep, order = np.unique(bits, return_index=True, return_inverse=True)
            pos, norm, uv = pos[keep], norm[keep], uv[keep]
            idx = order.ravel()[idx].astype("I")
        p = (pos - np.array([0, pos[:, 1].min(), 0], "f")) / np.ptp(pos[:, 1])
        feet = p[p[:, 1] < 0.05]
        origin = (feet.min(0) + feet.max(0)) * 0.5
        origin[1] = 0
        p -= origin
        print(k, len(p), "vertices", flush=True)
        np.column_stack((p, uv, norm)).astype("f").tofile(k + ".v")
        idx.tofile(k + ".i")


if __name__ == "__main__":
    for n, k in zip(names, kinds):
        if len(sys.argv) == 2 or k in sys.argv[2:]:
            extract(next(pathlib.Path(sys.argv[1]).glob(n + "*.glb")), k)
