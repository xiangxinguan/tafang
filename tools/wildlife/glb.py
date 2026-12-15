"""Pack shared skinned surfaces and procedural PBR maps into a standalone GLB."""
import json
import struct
import zlib
import numpy as np
from scipy.ndimage import gaussian_filter


def png(pixels):
    def chunk(name, payload):
        return struct.pack('>I', len(payload))+name+payload+struct.pack('>I', zlib.crc32(name+payload))

    n = len(pixels)
    header = struct.pack('>IIBBBBB', n, n, 8, 2, 0, 0, 0)
    data = np.clip(pixels, 0, 255).astype('u1')
    rows = b''.join(b'\0'+row.tobytes() for row in data)
    return b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',header)+chunk(b'IDAT',zlib.compress(rows))+chunk(b'IEND',b'')


def texture(n, shell):
    rng = np.random.default_rng(129)
    noise = rng.standard_normal((n, n), dtype='f')
    streak = gaussian_filter(noise, (n/140, .9), mode='wrap')
    grain = streak / streak.std() + noise*.27
    if shell:
        grain = noise*.3 - 4*gaussian_filter((noise > 3.1).astype('f'), 1.3)*10
    tone = np.round(231+grain*12)*1.
    yield png(np.stack([tone]*3, -1))
    v, u = np.gradient(grain)
    yield png(np.stack([128-17*u, 128+17*v, np.full_like(v, 253)], -1))


def pack(m, path, detail):
    data = bytearray()
    nodes, views, accessors, meshes = [], [], [], []
    doc = dict(asset=dict(version='2.0', generator='Orchard wildlife'), nodes=nodes,
               bufferViews=views, accessors=accessors, meshes=meshes, scene=0)

    def view(raw):
        data.extend(bytes(-len(data)%4))
        views.append(dict(buffer=0, byteOffset=len(data), byteLength=len(raw)))
        data.extend(raw)
        return len(views)-1

    def attribute(arr, fmt='f', bounds=False):
        arr = np.asarray(arr, dtype=fmt)
        count, width = arr.shape
        a = dict(bufferView=view(arr.tobytes()), count=count,
                 type={1:'SCALAR', 2:'VEC2', 3:'VEC3', 4:'VEC4', 16:'MAT4'}[width],
                 componentType={'f':5126, 'I':5125, 'B':5121}[fmt])
        if bounds:
            a.update(min=arr.min(0).tolist(), max=arr.max(0).tolist())
        accessors.append(a)
        return len(accessors)-1

    names = list(m.joints)
    bind = []
    for name, (origin, parent) in m.joints.items():
        node = dict(name=name)
        if parent:
            nodes[names.index(parent)].setdefault('children', []).append(len(nodes))
            node['translation'] = (origin-m.joints[parent][0]).tolist()
        inv = np.eye(4)
        inv[3,:3] = -origin
        bind.append(inv.ravel())
        nodes.append(node)
    doc['skins'] = [dict(joints=list(range(len(names))), inverseBindMatrices=attribute(bind))]
    shell = m.kind == 'beetle'
    resolution = 2048 if m.hi else 1024 if m.kind == 'bear' else 512
    doc['images'] = [dict(bufferView=view(p), mimeType='image/png') for p in texture(resolution, shell)]
    doc['textures'] = [dict(source=i) for i in range(2)]
    coat = dict(baseColorTexture=dict(index=0), roughnessFactor=.37 if shell else .82,
                metallicFactor=.55 if shell else 0.)
    doc['materials'] = [
        dict(name='Carapace' if shell else 'Fur', pbrMetallicRoughness=coat, normalTexture=dict(index=1, scale=.58)),
        dict(name='Glaze', pbrMetallicRoughness=dict(roughnessFactor=.21, metallicFactor=.13)),
        dict(name='Matte', pbrMetallicRoughness=dict(roughnessFactor=.82, metallicFactor=0.))]
    roots = [0]
    count = 0
    for key, parts in m.parts.items():
        offset = 0
        elements = []
        for attrs, faces in parts:
            elements.append(faces+offset)
            count += len(faces)
            offset += len(attrs[0])
        attrs = {}
        semantics = ['POSITION','NORMAL','COLOR_0','JOINTS_0','WEIGHTS_0','TEXCOORD_0']
        for i, semantic in enumerate(semantics):
            values = np.vstack([a[i] for a, _ in parts])
            attrs[semantic] = attribute(values, 'B' if i == 3 else 'f', i == 0)
        indices = attribute(np.vstack(elements).reshape(-1,1), 'I')
        material = {'coat':0, 'gloss':1, 'matte':2, 'cargo':2}[key]
        roots.append(len(nodes))
        nodes.append(dict(name='Fruit' if key == 'cargo' else key.title(), mesh=len(meshes), skin=0))
        meshes.append(dict(primitives=[dict(attributes=attrs, indices=indices, material=material)]))
    doc.update(buffers=[dict(byteLength=len(data))], scenes=[dict(nodes=roots)])
    meta = json.dumps(doc, separators=(',', ':')).encode()
    meta += b' '*(-len(meta)%4)
    data.extend(bytes(-len(data)%4))
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open('wb') as out:
        out.write(struct.pack('<4sIII4s', b'glTF',2,28+len(meta)+len(data), len(meta),b'JSON'))
        out.write(meta)
        out.write(struct.pack('<I4s',len(data),b'BIN\0'))
        out.write(data)
    print(m.kind, detail, count, flush=True)
