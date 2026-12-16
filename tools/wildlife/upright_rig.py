"""Skin the six upright sculpts in foot-centred, unit-height coordinates."""

import numpy as np

# Hip, knee and ankle (height, forward); shoulder, elbow and palm (lateral, height, forward).
# The palm origin is the banana stem socket, inside the curled fingers.
LANDMARKS = {
    "mouse": (
        (0.398, -0.05),
        (0.242, -0.009),
        (0.073, -0.038),
        (0.132, 0.686, -0.049),
        (0.212, 0.554, -0.054),
        (0.244, 0.383, 0.037),
    ),
    "weasel": (
        (0.406, 0.025),
        (0.247, 0.096),
        (0.064, -0.033),
        (0.147, 0.727, -0.018),
        (0.232, 0.594, -0.032),
        (0.270, 0.451, 0.071),
    ),
    "beetle": (
        (0.350, -0.074),
        (0.202, -0.014),
        (0.058, -0.061),
        (0.205, 0.607, -0.025),
        (0.390, 0.515, 0.11),
        (0.498, 0.291, 0.224),
    ),
    "raccoon": (
        (0.350, 0.012),
        (0.205, 0.030),
        (0.060, -0.019),
        (0.196, 0.653, -0.025),
        (0.341, 0.535, 0.025),
        (0.417, 0.393, 0.126),
    ),
    "fox": (
        (0.405, -0.034),
        (0.239, -0.020),
        (0.067, -0.049),
        (0.131, 0.700, -0.038),
        (0.200, 0.586, -0.021),
        (0.240, 0.449, 0.064),
    ),
    "bear": (
        (0.382, -0.041),
        (0.229, -0.017),
        (0.073, -0.047),
        (0.241, 0.686, -0.042),
        (0.352, 0.533, -0.023),
        (0.393, 0.360, 0.095),
    ),
}
WIDTH = {"mouse": 0.113, "weasel": 0.145, "beetle": 0.232, "raccoon": 0.142, "fox": 0.089, "bear": 0.208}


def fade(start, end, value):
    t = np.clip((value - start) / (end - start), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def islands(weld, faces, mask):
    # Connected components of the clipped mesh, with duplicate UV vertices welded.
    edges = faces[:, [0, 1, 1, 2, 2, 0]].reshape(-1, 2)
    x, y = weld[edges[mask[edges].all(1)]].T
    parent = np.arange(len(weld))
    while len(x):
        np.minimum.at(parent, np.maximum(x, y), np.minimum(x, y))
        parent = parent[parent]
        x, y = parent[x], parent[y]
        different = x != y
        x, y = x[different], y[different]
    while not np.array_equal(parent, parent[parent]):
        parent = parent[parent]
    return np.where(mask, parent[weld], -1)


def rig(kind, points, faces, hd):
    hip, knee, ankle, shoulder, elbow, palm = LANDMARKS[kind]
    x, y, z = points.T
    r = abs(x)
    joints = {}
    weights = {}

    def bone(name, parent, position):
        joints[name] = (np.array(position), parent)

    bone("Root", None, [0, 0, 0])
    bone("Spine", "Root", [0, *hip])
    bone("Chest", "Spine", [0, 0.51, -0.025])
    neck = {"weasel": 0.78, "beetle": 0.67, "bear": 0.72}.get(kind, 0.735)
    bone("Neck", "Chest", [0, neck, 0.035])
    bone("Head", "Neck", [0, neck + 0.048, 0.059])
    chest = fade(hip[0] + 0.01, 0.61, y)
    throat = fade(neck - 0.045, neck + 0.09, y) * fade(0.23, 0.095, r)
    if kind == "beetle":
        throat *= fade(0.06, 0.19, z)
    weights["Head"] = throat * fade(neck, neck + 0.10, y)
    weights["Neck"] = throat - weights["Head"]
    weights["Chest"] = chest * (1.0 - throat)
    weights["Spine"] = 1.0 - chest

    def layer(parts, amount):
        for name in weights:
            weights[name] *= 1.0 - amount
        weights.update({name: w * amount for name, w in parts.items()})

    # Separate legs below the skirt, retain a soft transition around the belt.
    for side, sign in [("L", 1), ("R", -1)]:
        w = sign * WIDTH[kind]
        bone("Thigh" + side, "Spine", [w * 0.80, *hip])
        bone("Knee" + side, "Thigh" + side, [w, *knee])
        bone("Foot" + side, "Knee" + side, [w * 1.07, *ankle])
        foot = fade(ankle[0] + 0.055, ankle[0] - 0.034, y)
        shin = fade(knee[0] + 0.078, knee[0] - 0.068, y)
        leg = fade(hip[0] + 0.042, hip[0] - 0.080, y) * fade(-0.037, 0.037, x * sign)
        if kind in ("mouse", "fox", "bear"):
            leg *= 1.0 - 0.90 * fade(0.11, 0.01, r) * fade(0.13, 0.245, y)
        layer({"Thigh" + side: 1.0 - shin, "Knee" + side: shin - foot, "Foot" + side: foot}, leg)

    # Treat capes and the rigid backpack separately from limbs passing in front of them.
    if kind in ("fox", "weasel", "raccoon"):
        bone("Tail", "Spine", [0, 0.44, -0.105])
        bone("Tip", "Tail", [0, 0.40, -0.292])
        start = {"fox": -0.143, "raccoon": -0.12, "weasel": -0.097}[kind]
        t = fade(start + 0.026, start - 0.035, z)
        if kind != "fox":
            t *= fade(0.463, 0.374, y)
        else:
            t *= np.maximum(fade(0.64, 0.51, y), fade(0.16, 0.265, r))
        tip = fade(-0.19, -0.39, z)
        layer({"Tail": 1.0 - tip, "Tip": tip}, t)
    if kind == "raccoon":
        bone("Basket", "Chest", [0, 0.735, -0.315])
        layer({"Basket": 1.0}, fade(-0.121, -0.21, z) * fade(0.337, 0.418, y))
    if kind == "mouse":
        cloak = np.maximum(fade(-0.086, -0.139, z), fade(0.148, 0.20, r) * fade(0.36, 0.29, y))
        layer({"Spine": 1.0}, cloak * fade(0.59, 0.34, y))
    if kind == "bear":
        layer({"Spine": 1.0}, fade(-0.083, -0.147, z) * fade(0.57, 0.33, y))

    for side, sign in [("L", 1), ("R", -1)]:

        def mirror(p, sign=sign):
            return [p[0] * sign, *p[1:]]

        bone("Arm" + side, "Chest", mirror(shoulder))
        bone("Elbow" + side, "Arm" + side, mirror(elbow))
        bone("Palm" + side, "Elbow" + side, mirror(palm))
        sx, sy, _sz = shoulder
        ex, ey, _ez = elbow
        px, py, pz = palm
        edge = np.interp(y, [py, ey, sy, sy + 0.12], [px * 0.795, ex * 0.696, sx * 0.61, sx])
        arm = fade(edge - 0.024, edge + 0.022, x * sign) * fade(sy + 0.095, sy - 0.033, y)
        arm *= fade(py - 0.129, py - 0.07, y)
        if kind == "fox":
            arm *= fade(-0.126, -0.067, z)
        if kind == "bear":
            arm *= fade(-0.131, -0.062, z)
        if kind == "weasel" and sign == 1:
            arm = np.maximum(arm, fade(0.216, 0.248, x) * fade(0.245, 0.275, y) * fade(0.486, 0.425, y))
        if kind == "mouse":
            arm *= fade(-0.12, -0.052, z) * fade(0.324, 0.34, y)
        if kind == "raccoon":
            arm *= fade(-0.12, -0.055, z)
        if kind == "beetle":
            bone("Claw" + side, "Spine", [sign * 0.195, 0.45, -0.13])
            cutoff = np.interp(y, [0.14, 0.29, 0.36, 0.44], [0.428, 0.361, 0.343, 0.25])
            claw = fade(cutoff - 0.03, cutoff + 0.012, sign * x) * fade(0.12, 0.025, z)
            claw *= fade(0.625, 0.52, y)
            layer({"Claw" + side: 1.0}, claw)
            front = fade(0.047, 0.086, z + np.maximum(0, y - 0.423) * 1.22)
            arm = fade(edge - 0.018, edge + 0.015, sign * x) * fade(sy + 0.052, sy - 0.056, y) * front
        lower = fade(ey + 0.064, ey - 0.055, y + (ex - r) * 0.24)
        hand = fade(py + 0.075, py + 0.018, y)
        layer(
            {"Arm" + side: 1.0 - lower, "Elbow" + side: lower * (1.0 - hand), "Palm" + side: lower * hand},
            arm,
        )

    _, weld = np.unique(np.ascontiguousarray(points).view("V12").ravel(), return_inverse=True)
    weld = weld.ravel()
    # Split the silhouettes by topology where tails, boot heels and cloak hems overlap.
    triangles = faces.reshape(-1, 3)
    limit = {"mouse": 0.34, "weasel": 0.354, "beetle": 0.275, "raccoon": 0.26, "fox": 0.33, "bear": 0.294}[
        kind
    ]
    groups = islands(weld, triangles, y < limit)
    for side, sign in [("L", 1), ("R", -1)]:
        sole = (y < 0.027) & (x * sign > 0.02)
        group = np.bincount(groups[sole]).argmax()
        mask = (groups == group) * fade(limit, limit - 0.055, y)
        foot = fade(ankle[0] + 0.05, ankle[0] - 0.035, y)
        shin = fade(knee[0] + 0.078, knee[0] - 0.068, y)
        for key in weights:
            weights[key] *= 1.0 - mask
        weights["Thigh" + side] += mask * (1.0 - shin)
        weights["Knee" + side] += mask * (shin - foot)
        weights["Foot" + side] += mask * foot
    if kind in ("mouse", "weasel", "raccoon", "bear", "beetle"):
        cloth = (groups >= 0) & ~np.isin(groups, groups[y < 0.027])
        lock = fade(limit, limit - 0.039, y) * cloth
        if kind in ("weasel", "raccoon"):
            mask = lock * (z < 0.05)
            tip = fade(-0.19, -0.39, z)
            for key in weights:
                weights[key] *= 1.0 - mask
            weights["Tail"] += mask * (1.0 - tip)
            weights["Tip"] += mask * tip
        if kind in ("mouse", "bear", "beetle"):
            mask = lock * (r < (0.16 if kind == "beetle" else 0.30))
            for key in weights:
                weights[key] *= 1.0 - mask
            weights["Spine"] += mask
    # For each forearm, include the complete paw and anything held in that paw.
    edge = {"mouse": 0.175, "weasel": 0.213, "beetle": 0.35, "raccoon": 0.279, "fox": 0.177, "bear": 0.307}[
        kind
    ]
    arms = islands(weld, triangles, (r > edge) & (y < 0.61))
    for side, sign in [("L", 1), ("R", -1)]:
        d = (x - sign * px) ** 2 + (y - py) ** 2 + (z - pz) ** 2
        nearest = np.argmin(np.where(arms >= 0, d, 10.0))
        hand = fade(py + 0.075, py + 0.018, y)
        lower = fade(ey + 0.064, ey - 0.055, y + (ex - r) * 0.24)
        lock = (arms == arms[nearest]) * fade(edge, edge + 0.03, r) * fade(0.61, 0.565, y)
        for key in weights:
            weights[key] *= 1.0 - lock
        weights["Arm" + side] += lock * (1.0 - lower)
        weights["Elbow" + side] += lock * lower * (1.0 - hand)
        weights["Palm" + side] += lock * lower * hand
    # Diffuse across triangle edges to blend the joints.
    values = np.stack([np.broadcast_to(weights.get(n, 0.0), y.shape) for n in joints], 1).astype("f")
    a, b, c = weld[triangles].T
    src = triangles.T[[0, 1, 2, 1, 2, 0]].ravel()
    dst = np.hstack([b, c, a, a, b, c])
    divisor = np.maximum(np.bincount(dst), 1)
    for _ in range(5 if hd else 2):
        for i in range(values.shape[1]):
            v = values[:, i]
            if v.any():
                mean = np.bincount(dst, v[src]) / divisor
                v[:] = v * 0.42 + mean[weld] * 0.58
    ids = np.argpartition(-values, 3, axis=1)[:, :4]
    w = np.take_along_axis(values, ids, axis=1)
    w /= w.sum(1, keepdims=True)
    return joints, ids.astype("B"), w
