"""Loft cross sections along the spine or a curved limb. Y up, +Z forward."""
import numpy as np
from scipy.interpolate import PchipInterpolator

X, Y, Z = np.eye(3)


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-10)


def rgb(code):
    return (np.array(list(bytes.fromhex(code))) / 255.) ** 1.41


class Sculpt:
    def __init__(self, kind, detail):
        self.kind = kind
        self.hi = detail != 'battle'
        self.scale = {'raw': 3.75, 'gallery': 3.2, 'battle': 1.39 if kind == 'bear' else 1.09 if kind == 'beetle' else 1}[detail]
        self.joints = {}
        self.parts = {}
        self.bone('Spine', (0, 0, 0), None)

    def bone(self, name, pos, parent='Spine'):
        self.joints[name] = (np.array(pos), parent)

    def surface(self, pts, color, bone, finish='coat', shading=None):
        m, n, _ = pts.shape
        tangent = np.roll(pts, -1, 1) - np.roll(pts, 1, 1)
        normals = unit(np.cross(tangent, np.gradient(pts, axis=0)))
        uv = np.stack(np.meshgrid(np.arange(n+1)/n, np.linspace(0, 1, m)), -1)
        colors = np.broadcast_to(rgb(color), pts.shape).copy()
        if shading is not None:
            colors *= shading
        joints = np.zeros((m, n, 4))
        weights = np.zeros_like(joints)
        weights[..., 0] = 1
        if isinstance(bone, tuple):
            for i, name in enumerate(bone[:2]):
                joints[..., i] = list(self.joints).index(name)
            weights[..., 1] = bone[2](pts)
            weights[..., 0] -= weights[..., 1]
        else:
            joints[..., 0] = list(self.joints).index(bone)
        attrs = [np.concatenate([a, a[:, :1]], 1) for a in (pts, normals, colors, joints, weights)]
        attrs.append(uv)
        k = (np.arange(m-1)[:, None] * (n+1) + np.arange(n)).ravel()
        faces = (k[:, None] + np.array([0, 1, n+1, 1, n+2, n+1])).reshape(-1, 3)
        key = 'cargo' if bone == 'Cargo' else finish
        self.parts.setdefault(key, []).append(([a.reshape(-1, a.shape[-1]) for a in attrs], faces))

    def ball(self, pos, radii, color, bone='Spine', res=9, tilt=0., yaw=0., finish='coat', notch=False):
        n = max(5, round(res * self.scale))
        m = max(4, round(n * .61))
        u, v = np.meshgrid(np.arange(n) * 2*np.pi/n, np.linspace(.003, np.pi-.003, m))
        r = np.sin(v)
        x, y, z = r*np.cos(u)*radii[0], r*np.sin(u)*radii[1], -np.cos(v)*radii[2]
        if notch:
            y -= .31*radii[1]*np.exp(-((u-1.17)/.15)**2)*r
        x, y = x*np.cos(tilt)-y*np.sin(tilt), y*np.cos(tilt)+x*np.sin(tilt)
        z, x = z*np.cos(yaw)-x*np.sin(yaw), x*np.cos(yaw)+z*np.sin(yaw)
        pts = np.stack([x, y, z], -1) + pos
        self.surface(pts, color, bone, finish)

    def loft(self, rows, color, bone='Spine', res=18, stripe=0.):
        # Each row is z, center height, half width, half height.
        rows = np.array(rows)
        z = np.linspace(*rows[[0,-1], 0], round(res*self.scale))
        h, w, b = PchipInterpolator(rows[:,0], rows[:,1:])(z).T
        n = round(res * 1.5 * self.scale)
        u = np.arange(n) * 2*np.pi/n
        x = w[:,None]*np.cos(u)
        y = h[:,None]+b[:,None]*np.sin(u)
        shade = 1 - stripe*np.maximum(np.sin(u), 0)**9
        shade -= .28*np.maximum(-np.sin(u), 0)**3
        pts = np.stack([x, y, np.broadcast_to(z[:,None], x.shape)], -1)
        self.surface(pts, color, bone, shading=shade[None,:,None])

    def tube(self, points, widths, color, bone='Spine', res=6, finish='coat', flat=1.):
        path = np.array(points)
        u = np.linspace(0, len(path)-1, max(len(path), round(len(path)*self.scale)))
        spline = PchipInterpolator(np.arange(len(path)), np.column_stack([path, widths]))
        coords = spline(u)
        centers, r = coords[:, :3], np.maximum(.0005, coords[:, 3])
        axis = unit(np.gradient(centers, axis=0))
        ref = np.eye(3)[np.abs(axis).max(0).argmin()]
        a = unit(np.cross(axis, ref))
        b = np.cross(axis, a)
        n = max(4, round(res*self.scale))
        angle = np.arange(n)[None,:,None]*2*np.pi/n
        ring = a[:,None]*np.cos(angle)+flat*b[:,None]*np.sin(angle)
        pts = centers[:,None]+r[:,None,None]*ring
        if widths[-1] > .012:
            pts = np.concatenate([pts, centers[-1]+.0002*ring[-1:]])
        if widths[0] > .012:
            pts = np.concatenate([centers[0]+.0002*ring[:1], pts])
        self.surface(pts, color, bone, finish)


def bananas(m, height, z):
    if 'Cargo' not in m.joints:
        m.bone('Cargo', (0, height, z))
    for i in range(-1, 2):
        base = np.array([0, height, z+i*.094])
        path = [base+v for v in [(-.2,.15,0),(-.14,.04,0),(0,0,0),(.16,.05,0),(.21,.16,0)]]
        m.tube(path, [.014,.052,.061,.047,.015], 'ffcc14', 'Cargo', 8)
        m.ball(path[-1], (.021,.026,.018), '70511d', 'Cargo', 6)
