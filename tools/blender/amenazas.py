"""Mallas de Tumansk. Ejecutar desde la raíz con Python 3.12, numpy, scipy,
scikit-image y fast-simplification. Coordenadas glTF en metros, Y arriba.
Los dos mutantes miran hacia -Z. El equipo usa las poses de reposo de Blender.
"""

import json
import struct
import sys
from pathlib import Path

import fast_simplification as fs
import gestos
import numpy as np
from scipy.ndimage import map_coordinates
from skimage.measure import marching_cubes

ROOT = Path("assets/models")
V = np.array


def rgb(h):
    c = V(list(bytes.fromhex(h)), float) / 255
    return np.where(c < 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def unit(v):
    return v / np.maximum(1e-12, np.linalg.norm(v, axis=-1, keepdims=True))


def chunk(data, tag):
    data += b" " * (-len(data) % 4)
    return struct.pack("<I", len(data)) + tag + data


class Model:
    def __init__(self, name, base=None):
        self.name = name
        self.bin = bytearray()
        self.data = {
            "asset": {"version": "2.0", "generator": "Tumansk"},
            "scene": 0,
            "scenes": [{"nodes": [0]}],
            "nodes": [
                {"name": name, "children": [1]},
                {"name": "esqueleto", "children": []},
            ],
            "meshes": [],
            "accessors": [],
            "materials": [],
            "bufferViews": [],
        }
        self.joints = {}
        self.centers = {}
        if base:
            raw = (ROOT / (base + ".glb")).read_bytes()
            end = 20 + struct.unpack_from("<I", raw, 12)[0]
            self.data = json.loads(raw[20:end])
            self.bin = bytearray(raw[end + 8 :])
            self.joints = {
                self.data["nodes"][v]["name"]: i
                for i, v in enumerate(self.data["skins"][0]["joints"])
            }
            self.data["nodes"][self.data["scenes"][0]["nodes"][0]]["name"] = name
        self.parts = []

    def add(self, a, kind="VEC3", dtype="f"):
        a = np.ascontiguousarray(a, dtype=dtype)
        self.bin.extend(bytes(-len(self.bin) % 4))
        views = self.data["bufferViews"]
        views.append({"buffer": 0, "byteOffset": len(self.bin), "byteLength": a.nbytes})
        self.bin.extend(a.tobytes())
        acc = {
            "bufferView": len(views) - 1,
            "count": len(a),
            "type": kind,
            "componentType": {"f": 5126, "H": 5123, "I": 5125}[dtype],
        }
        if kind == "VEC3":
            acc.update(min=a.min(axis=0).tolist(), max=a.max(axis=0).tolist())
        self.data["accessors"].append(acc)
        return len(self.data["accessors"]) - 1

    def bone(self, key, at, parent=None):
        self.joints[key] = len(self.joints)
        self.centers[key] = V(at, dtype=float)
        n = self.data["nodes"]
        n[1 if not parent else self.joints[parent] + 2]["children"].append(len(n))
        n.append(
            {
                "name": key,
                "translation": (
                    self.centers[key] - self.centers.get(parent, 0)
                ).tolist(),
                "children": [],
            }
        )

    def part(self, p, f, c, bone):
        p = V(p, dtype=float)
        f = V(f, dtype=int)
        if isinstance(c, str):
            c = rgb(c)
        c = np.broadcast_to(c, p.shape)
        joint = np.zeros((len(p), 4), dtype="H")
        w = np.zeros_like(joint, dtype=float)
        if isinstance(bone, str):
            joint[:, 0] = self.joints[bone]
            w[:, 0] = 1
        else:
            weights = bone(*p.T)
            keys = list(weights)
            a = np.array([np.broadcast_to(weights[k], (len(p),)) for k in keys]).T
            slots = np.argsort(-a, axis=1)[:, :4]
            joint[:, : slots.shape[1]] = V([self.joints[k] for k in keys])[slots]
            w[:, : slots.shape[1]] = np.take_along_axis(a, slots, axis=1)
            w /= w.sum(axis=1)[:, None]
        self.parts.append((p, f, c, joint, w))

    def loft(self, bone, col, points, radii, n=10, ref=None):
        pts = V(points, float)
        dirs = unit(np.gradient(pts, axis=0))
        if ref is None:
            ref = np.eye(3)[np.argmin(abs(dirs[0]))]
        u = unit(np.cross(dirs, ref))
        v = np.cross(dirs, u)
        r = V(radii)
        if r.ndim == 0:
            r = np.full(len(pts), r)
        if r.ndim == 1:
            r = np.stack((r, r), 1)
        a = np.arange(n) * 2 * np.pi / n
        verts = (
            pts[:, None]
            + (u * r[:, :1])[:, None] * np.cos(a)[None, :, None]
            + (v * r[:, 1:])[:, None] * np.sin(a)[None, :, None]
        ).reshape(-1, 3)
        faces = []
        for i in range(len(pts) - 1):
            for j in range(n):
                k = i * n + j
                l = i * n + (j + 1) % n
                faces.extend(((k, l, k + n), (l, l + n, k + n)))
        end = (len(pts) - 1) * n
        for j in range(1, n - 1):
            faces.extend(((0, j + 1, j), (end, end + j, end + j + 1)))
        self.part(verts, faces, col, bone)

    def oval(self, bone, col, at, dims, n=12):
        a = np.linspace(-1.5, 1.5, n // 2 + 1)
        x, y, z = at
        self.loft(
            bone,
            col,
            [(x, y + v * dims[1], z) for v in np.sin(a)],
            np.cos(a)[:, None] * V([dims[0], dims[2]]),
            n,
            (0, 0, 1),
        )

    def box(self, bone, col, at, size, angle=0):
        u = V([np.cos(angle), np.sin(angle), 0]) * size[0] / 2
        v = V([-np.sin(angle), np.cos(angle), 0]) * size[1] / 2
        w = V([0, 0, size[2] / 2])
        for a, b, c in [(u, v, w), (v, w, u), (w, u, v)]:
            for s in [-1, 1]:
                o = V(at) + a * s
                self.part(
                    [o - b - c * s, o + b - c * s, o + b + c * s, o - b + c * s],
                    [(0, 1, 2), (2, 3, 0)],
                    col,
                    bone,
                )

    def save(self, material="piel"):
        g = self.data
        if self.centers:
            binds = np.tile(np.eye(4), (len(self.centers), 1, 1))
            binds[:, 3, :3] = -np.array(list(self.centers.values()))
            g["skins"] = [
                {
                    "joints": list(range(2, 2 + len(self.centers))),
                    "inverseBindMatrices": self.add(binds, "MAT4"),
                    "skeleton": 2,
                }
            ]
        offsets = np.cumsum([0] + [len(a[0]) for a in self.parts])
        f = np.concatenate([p[1] + o for p, o in zip(self.parts, offsets)])
        p, c, j, w = (np.concatenate([a[i] for a in self.parts]) for i in (0, 2, 3, 4))
        a, b, d = p[f].transpose(1, 0, 2)
        norm = np.zeros_like(p)
        normals = np.cross(b - a, d - a)
        for i in range(3):
            np.add.at(norm, f[:, i], normals)
        norm = unit(norm)
        norm[np.linalg.norm(norm, axis=1) < 0.5] = (0, 1, 0)
        attrs = {
            "POSITION": self.add(p),
            "NORMAL": self.add(norm),
            "COLOR_0": self.add(np.clip(c, 0, 1)),
            "JOINTS_0": self.add(j, "VEC4", "H"),
            "WEIGHTS_0": self.add(w, "VEC4"),
        }
        prim = {
            "attributes": attrs,
            "indices": self.add(f.flatten(), "SCALAR", "I"),
            "material": len(g["materials"]),
        }
        g["materials"].append({"name": material})
        g["meshes"].append({"name": self.name, "primitives": [prim]})
        arm = next(n for n in g["nodes"] if n["name"] == "esqueleto")
        arm["children"].append(len(g["nodes"]))
        g["nodes"].append(
            {"name": "detalle_" + self.name, "mesh": len(g["meshes"]) - 1, "skin": 0}
        )
        for node in g["nodes"]:
            if node.get("children") == []:
                del node["children"]
        g["buffers"] = [{"byteLength": len(self.bin)}]
        body = chunk(json.dumps(g, separators=(",", ":")).encode(), b"JSON") + chunk(
            bytes(self.bin), b"BIN\0"
        )
        (ROOT / (self.name + ".glb")).write_bytes(
            struct.pack("<4sII", b"glTF", 2, len(body) + 12) + body
        )
        print(self.name, len(f), "triángulos nuevos", flush=True)


class Clay:
    """Unión suave de volúmenes musculares. Se extrae una única piel articulada."""

    def __init__(self, low, high, step):
        self.low = V(low)
        self.step = step
        self.field = np.full(
            np.ceil((V(high) - self.low) / step).astype(int), 0.5, dtype="f"
        )

    def shape(self, a, b, r, t=None, k=0.024, cut=False):
        a, b = V(a), V(b)
        if t is None:
            t = r
        r, t = np.broadcast_to(r, 3), np.broadcast_to(t, 3)
        margin = np.maximum(r, t) + max(0.075, k * 2)
        left = np.maximum(
            0, ((np.minimum(a, b) - margin - self.low) / self.step).astype(int)
        )
        right = np.minimum(
            self.field.shape,
            ((np.maximum(a, b) + margin - self.low) / self.step).astype(int),
        )
        where = tuple(slice(l, h) for l, h in zip(left, right))
        grid = np.ogrid[where]
        xyz = [(grid[i] * self.step + self.low[i] - a[i]).astype("f") for i in range(3)]
        axis = b - a
        u = np.clip(
            sum(xyz[i] * float(axis[i]) for i in range(3))
            / max(1e-8, float(axis @ axis)),
            0,
            1,
        )
        size = [float(r[i]) + u * float(t[i] - r[i]) for i in range(3)]
        dist = (
            np.sqrt(
                sum(((xyz[i] - u * float(axis[i])) / size[i]) ** 2 for i in range(3))
            )
            - 1
        ) * np.minimum(np.minimum(*size[:2]), size[2])
        old = self.field[where]
        sign = -1 if cut else 1
        old[:] = sign * (
            np.minimum(old * sign, dist)
            - np.maximum(k - np.abs(old * sign - dist), 0) ** 2 / (4 * k)
        )

    def lump(self, a, r, **kw):
        self.shape(a, a, r, **kw)

    def bake(self, m, count, paint, bones):
        p, f, *_ = marching_cubes(
            self.field, 0, gradient_direction="ascent", allow_degenerate=False
        )
        p, f = fs.simplify(p.astype(float), f, target_count=count)
        p = self.low + p * self.step
        a, b, d = p[f].transpose(1, 0, 2)
        if (a * np.cross(b, d)).sum() < 0:
            f = f[:, ::-1]
        normals = np.zeros_like(p)
        a, b, d = p[f].transpose(1, 0, 2)
        for i in range(3):
            np.add.at(normals, f[:, i], np.cross(b - a, d - a))
        normals = unit(normals)
        # Oclusión de cavidades y manchas a dos escalas en la pose de reposo.
        ao = np.ones(len(p))
        for length in (0.025, 0.065, 0.12):
            sdf = map_coordinates(
                self.field,
                ((p + normals * length - self.low) / self.step).T,
                order=1,
                mode="nearest",
            )
            ao -= np.clip(1 - sdf / length, 0, 1) * 0.22
        x, y, z = p.T
        grain = (
            np.sin(34 * x + np.sin(65 * z)) * np.cos(64 * y - 17 * z) * 0.12
            + np.sin(110 * z + 139 * y - 89 * x) * 0.066
        )
        color = paint(x, y, z) * (ao * (1 + grain))[:, None]
        m.part(p, f, color, bones)


def fade(x, a, b):
    w = np.clip((x - a) / (b - a), 0, 1)
    return w * w * (3 - 2 * w)


def mix(a, b, fac):
    a = rgb(a) if isinstance(a, str) else a
    b = rgb(b) if isinstance(b, str) else b
    return a + (b - a) * fac[:, None]


BONE = "d2c09f"
DARK = "251c24"
SCAR = "884a40"
NAIL = "413438"


def talon(m, bone, p, side, length, direction=1):
    x, y, z = p
    m.loft(
        bone,
        "92877a",
        [
            p,
            (x + 0.018 * side, y - 0.045, z + direction * length * 0.45),
            (x + 0.021 * side, y - 0.042, z + direction * length * 0.61),
            (x + 0.029 * side, y - 0.066, z + direction * length * 0.89),
        ],
        [0.023, 0.016, 0.017, 0.011],
        7,
    )
    m.loft(
        bone,
        NAIL,
        [
            (x + 0.029 * side, y - 0.061, z + direction * length * 0.84),
            (x + 0.029 * side, y - 0.066, z + direction * length),
            (x + 0.026 * side, y - 0.084, z + direction * length * 1.12),
        ],
        [0.012, 0.008, 0.001],
        7,
    )


def caller():
    m = Model("llamador")
    m.bone("Root", (0, 0, 0))
    m.bone("Spine", (0, 0.8, 0.14), "Root")
    m.bone("Head", (0, 1.10, -0.63), "Spine")
    m.bone("Voice", (0, 0.895, -0.85), "Head")
    m.bone("Jaw", (0, 1.02, -0.9), "Head")
    c = Clay((-0.84, -0.12, -1.4), (0.84, 1.58, 1.11), 0.009)
    c.shape(
        (0, 0.83, 0.53),
        (0, 0.87, -0.32),
        (0.148, 0.12, 0.18),
        (0.245, 0.293, 0.28),
        k=0.085,
    )
    c.lump((0, 0.766, 0.55), (0.23, 0.196, 0.238), k=0.075)
    c.shape((0, 0.92, 0.34), (0, 1.201, -0.37), 0.072, 0.14, k=0.09)
    c.shape(
        (0, 1.13, -0.35),
        (0, 1.116, -0.824),
        (0.233, 0.218, 0.225),
        (0.145, 0.131, 0.154),
        k=0.075,
    )
    c.lump((0, 1.147, -0.882), (0.192, 0.189, 0.25), k=0.062)
    c.lump((0, 1.096, -1.051), (0.121, 0.111, 0.124), k=0.043)
    for j in range(11):
        c.lump(
            (0, 1.34 - 0.036 * j, -0.384 + 0.094 * j),
            (0.045, 0.06 - 0.0018 * j, 0.053),
            k=0.026,
        )
    for s, h in ((-1, "L"), (1, "R")):
        c.shape(
            (s * 0.16, 1.219, -0.41), (s * 0.312, 1.036, -0.452), 0.131, 0.175, k=0.065
        )
        c.shape(
            (s * 0.165, 1.15, -0.67), (s * 0.12, 1.025, -1.036), 0.091, 0.054, k=0.047
        )
        c.shape(
            (s * 0.153, 1.22, -0.99), (s * 0.048, 1.179, -1.132), 0.046, 0.041, k=0.02
        )
        c.lump((s * 0.113, 1.144, -1.09), (0.074, 0.052, 0.082), cut=True, k=0.01)
        c.lump((s * 0.027, 1.083, -1.166), (0.016, 0.033, 0.025), cut=True, k=0.006)
        for j in range(6):
            v = 0.229 - 0.019 * j
            c.shape(
                (s * v, 0.95 - 0.011 * j, -0.21 + 0.109 * j),
                (s * v * 0.69, 0.706 + 0.017 * j, -0.126 + 0.11 * j),
                0.036,
                0.022,
                k=0.029,
            )
        for front in (True, False):
            prefix = ("Arm" if front else "Leg") + h
            a = (0.314 * s, 1.027, -0.443) if front else (0.192 * s, 0.776, 0.579)
            b = (0.561 * s, 0.601, -0.168) if front else (0.328 * s, 0.404, 0.393)
            d = (0.469 * s, 0.134, -0.723) if front else (0.336 * s, 0.211, 0.805)
            foot = (d[0], 0.084, -0.818 if front else 0.642)
            m.bone(prefix, a, "Spine" if front else "Root")
            m.bone(prefix + "B", b, prefix)
            m.bone(prefix + "Foot", d, prefix + "B")
            c.shape(a, b, 0.154 if front else 0.14, 0.076, k=0.044)
            c.lump(b, (0.083, 0.085, 0.10), k=0.019)
            c.shape(b, d, 0.076 if front else 0.061, 0.046, k=0.028)
            c.shape(
                b,
                tuple(V(b) * 0.65 + V(d) * 0.35),
                0.065,
                0.094 if front else 0.065,
                k=0.021,
            )
            c.shape(d, foot, 0.057, (0.089, 0.056, 0.09), k=0.023)
            c.lump((foot[0], 0.071, foot[2] - 0.042), (0.109, 0.052, 0.117), k=0.021)
            for j in range(4):
                talon(
                    m,
                    prefix + "Foot",
                    (foot[0] + (j - 1.5) * 0.051, 0.091, foot[2] - 0.094),
                    (j - 1.5),
                    (0.199 if front else 0.146) - 0.035 * abs(j - 1.5),
                    -1,
                )
        # Pabellones con pliegues de cartílago.
        for i in range(3):
            at = (s * (0.169 + i * 0.014), 1.13 - i * 0.052, -0.866)
            m.loft(
                "Head",
                "986359",
                [
                    at,
                    (s * 0.247, 1.168 - i * 0.052, -0.826),
                    (s * 0.281, 1.231 - i * 0.058, -0.762),
                    (s * 0.315, 1.284 - i * 0.072, -0.69),
                ],
                [0.047, 0.039, 0.024, 0.002],
                9,
            )
            m.loft(
                "Head",
                "573539",
                [
                    (s * 0.176, 1.13 - i * 0.052, -0.922),
                    (s * 0.253, 1.17 - i * 0.052, -0.862),
                    (s * 0.289, 1.25 - i * 0.068, -0.76),
                ],
                [0.017, 0.019, 0.003],
                7,
            )
        m.oval("Head", "151119", (s * 0.104, 1.144, -1.057), (0.055, 0.034, 0.042))
        m.oval("Head", "f0b755", (s * 0.102, 1.142, -1.099), (0.014, 0.009, 0.007))
        m.oval("Head", DARK, (s * 0.028, 1.08, -1.159), (0.014, 0.024, 0.01))
    # Boca hundida y doble fila de dientes irregulares.
    m.oval("Head", "1a1118", (0, 0.995, -1.048), (0.142, 0.088, 0.114), 20)
    m.oval("Jaw", "905b50", (0, 0.926, -1.019), (0.15, 0.06, 0.145), 18)
    for i in range(-7, 8):
        x = i * 0.017
        z = -1.153 + 0.058 * (i / 7) ** 2
        for up in [True, False]:
            a = 1.036 if up else 0.948
            dy = (-1 if up else 1) * (
                0.039 + 0.014 * np.sin(i * 21.3) + 0.029 * (abs(i) == 5)
            )
            m.loft(
                "Head" if up else "Jaw",
                BONE,
                [
                    (x, a, z),
                    (x * 0.98, a + dy * 0.5, z - 0.008),
                    (x * 0.95, a + dy, z + 0.006),
                ],
                [0.009, 0.006, 0.0006],
                6,
            )

    def skin(x, y, z):
        col = mix("594951", "94948a", fade(y, 0.21, 1.33))
        spot = (
            np.sin(x * 41 + np.sin(z * 27))
            + np.sin(y * 42 + z * 18)
            + np.sin(z * 49 + y * 11)
        )
        col = mix(col, "524449", fade(spot, 0.52, 2.76) * 0.68)
        col = mix(
            col,
            "463641",
            fade(abs(x), 0.18, 0.1) * fade(z, -0.91, -1.096) * fade(y, 1.22, 1.175),
        )
        col = mix(col, "453237", fade(abs(x), 0.48, 0.38) * fade(y, 0.32, 0.05))
        scar = abs(y - 1.24 - x * 0.5 + 0.012 * np.sin(44 * z))
        col = mix(col, "79544d", fade(scar, 0.032, 0.006) * fade(z, -0.38, -0.6))
        col = mix(col, "5c4650", fade(abs(x), 0.42, 0.56) * fade(y, 0.74, 0.56))
        col = mix(col, "473137", fade(z, -0.83, -1.09) * fade(y, 1.086, 1.018))
        return mix(
            col,
            "dbc9a7",
            fade(abs(x), 0.062, 0)
            * fade(y, 1.242 - z * 0.32 - 0.093, 1.28 - z * 0.32 - 0.093),
        )

    def rig(x, y, z):
        head = fade(z, -0.56, -0.782) * fade(y, 0.48, 0.88)
        out = {"Head": head}
        free = 1 - head
        for s, h in ((-1, "L"), (1, "R")):
            for front in (True, False):
                prefix = ("Arm" if front else "Leg") + h
                d = fade(s * x, 0.168 if front else 0.08, 0.365 if front else 0.237)
                mask = fade(z, 0.149, -0.08) if front else fade(z, 0.149, 0.335)
                w = free * (1 - (1 - d) * fade(y, 0.25, 0.56)) * mask * (s * x > 0)
                free = free - w
                joint = fade(y, 0.72, 0.478) if front else fade(y, 0.51, 0.32)
                foot = fade(y, 0.209, 0.117) if front else fade(y, 0.28, 0.162)
                out[prefix] = w * (1 - joint) * (1 - foot)
                out[prefix + "B"] = w * joint * (1 - foot)
                out[prefix + "Foot"] = w * foot
        out["Spine"] = free * fade(z, 0.56, -0.12)
        out["Root"] = free - out["Spine"]
        return out

    c.bake(m, 19300, skin, rig)
    # Saco gular con vasos visibles y pliegues radiales.
    bag = Clay((-0.365, 0.308, -1.25), (0.365, 1.12, -0.449), 0.009)
    bag.lump((0, 0.697, -0.855), (0.262, 0.282, 0.249))
    bag.shape((0, 0.74, -0.814), (0, 0.946, -0.872), 0.216, 0.168, k=0.058)
    for j in range(14):
        a = j * np.pi / 7
        bag.shape(
            (0.251 * np.cos(a), 0.713, -0.855 + 0.236 * np.sin(a)),
            (0.21 * np.cos(a), 0.535, -0.855 + 0.206 * np.sin(a)),
            0.022,
            0.017,
            k=0.022,
        )

    def bladder(x, y, z):
        v = np.arctan2(z + 0.855, x)
        col = mix("552e38", "b4654b", fade(y, 0.465, 0.794))
        return mix(
            col,
            "632d32",
            np.clip(
                0.72 * np.cos(14 * v + np.sin(y * 19) * 0.55)
                + 0.55 * np.sin(33 * v + 12 * y),
                0,
                1,
            ),
        )

    bag.bake(m, 4000, bladder, "Voice")
    m.save()


def tenant():
    m = Model("inquilino")
    m.bone("Root", (0, 0, 0))
    m.bone("Spine", (0, 0.9, 0.13), "Root")
    m.bone("Neck", (0, 1.855, 0.048), "Spine")
    m.bone("Head", (0, 2.137, -0.336), "Neck")
    c = Clay((-1.068, -0.08, -1.16), (1.068, 2.53, 0.49), 0.009)
    c.shape(
        (0, -0.213, 0.156),
        (0.066, 0.445, 0.012),
        (0.119, 0.161, 0.126),
        (0.137, 0.149, 0.117),
        k=0.07,
    )
    c.shape(
        (0.066, 0.445, 0.012),
        (-0.039, 0.859, 0.187),
        (0.137, 0.149, 0.117),
        (0.169, 0.146, 0.132),
        k=0.06,
    )
    c.shape(
        (-0.039, 0.879, 0.187),
        (0, 1.35, 0.14),
        (0.156, 0.116, 0.123),
        (0.111, 0.14, 0.101),
        k=0.06,
    )
    for s in [-1, 1]:
        c.shape(
            (s * 0.134 - 0.026, 0.945, 0.176),
            (s * 0.085, 1.27, 0.135),
            0.031,
            0.022,
            k=0.012,
        )
        c.shape(
            (s * 0.113 - 0.027, 0.813, 0.132),
            (s * 0.105 + 0.061, 0.465, -0.004),
            0.041,
            0.032,
            k=0.017,
        )
        for j in range(6):
            c.lump(
                (s * 0.101 - 0.018 + j * 0.014, 0.804 - j * 0.104, 0.138 - j * 0.017),
                (0.031, 0.059, 0.056),
                k=0.023,
            )
    c.shape(
        (0, 1.286, 0.14),
        (0, 1.744, 0.078),
        (0.114, 0.117, 0.112),
        (0.224, 0.24, 0.163),
        k=0.058,
    )
    c.shape((0, 1.76, 0.125), (0, 2.111, -0.119), 0.13, 0.091, k=0.077)
    c.shape((0, 2.111, -0.119), (0, 2.16, -0.373), 0.091, 0.084, k=0.046)
    c.lump((0, 2.19, -0.391), (0.158, 0.209, 0.19), k=0.043)
    c.shape(
        (0, 2.121, -0.483),
        (0, 1.945, -0.499),
        (0.1, 0.1, 0.101),
        (0.066, 0.051, 0.061),
        k=0.03,
    )
    c.shape(
        (0, 2.039, -0.558),
        (0, 1.954, -0.553),
        (0.031, 0.031, 0.054),
        (0.028, 0.018, 0.033),
        cut=True,
        k=0.008,
    )
    for j in range(12):
        c.lump(
            (0, 0.955 + 0.085 * j, 0.253 - 0.006 * j), (0.035, 0.047, 0.043), k=0.024
        )
    for s, h in [(-1, "L"), (1, "R")]:
        a = (s * 0.268, 1.803, 0.04)
        b = (s * 0.84, 0.949, 0.045)
        d = (s * 0.474, 0.125, -0.693)
        m.bone("Arm" + h, a, "Spine")
        m.bone("Elbow" + h, b, "Arm" + h)
        m.bone("Wrist" + h, d, "Elbow" + h)
        c.shape((0, 1.734, 0.04), a, 0.109, 0.092, k=0.071)
        c.shape(a, b, 0.078, 0.05, k=0.036)
        c.lump(b, 0.07, k=0.025)
        c.shape(b, d, 0.054, 0.033, k=0.027)
        c.shape(b, V(b) * 0.71 + V(d) * 0.29, 0.049, 0.063, k=0.016)
        c.shape(d, (s * 0.425, 0.081, -0.791), 0.045, (0.089, 0.047, 0.11), k=0.02)
        for j in range(5):
            talon(
                m,
                "Wrist" + h,
                (s * (0.416 + (j - 2) * 0.041), 0.088, -0.824 + 0.058 * (j == 0)),
                s * (j - 2) * 1.52,
                0.276 - 0.041 * abs(j - 2) - 0.063 * (j == 0),
                -1,
            )
        # Tendones, clavículas y costillas bajo la piel.
        c.shape(
            (s * 0.067, 2.127, -0.348),
            (s * 0.141, 1.825, -0.031),
            0.026,
            0.029,
            k=0.021,
        )
        c.shape(
            (s * 0.031, 1.736, -0.11), (s * 0.238, 1.841, -0.027), 0.037, 0.029, k=0.026
        )
        for j in range(7):
            x = 0.212 - 0.013 * j
            y = 1.725 - 0.061 * j
            c.shape(
                (s * x, y, 0.021 + 0.009 * j),
                (s * x * 0.73, y - 0.07, -0.06 + 0.016 * j),
                0.024,
                0.023,
                k=0.014,
            )
            c.shape(
                (s * x * 0.73, y - 0.07, -0.06 + 0.016 * j),
                (s * 0.023, y - 0.048, -0.1 + 0.019 * j),
                0.023,
                0.016,
                k=0.016,
            )
        c.shape(
            (s * 0.13, 2.144, -0.464), (s * 0.061, 2.015, -0.519), 0.055, 0.025, k=0.02
        )
        c.shape(
            (s * 0.033, 2.158, -0.558),
            (s * 0.116, 2.196, -0.509),
            0.033,
            0.029,
            k=0.012,
        )
        c.lump((s * 0.077, 2.121, -0.544), (0.054, 0.041, 0.052), cut=True, k=0.013)
        m.oval("Head", "514441", (s * 0.073, 2.122, -0.512), (0.041, 0.022, 0.031))
        m.oval("Head", "cac2a8", (s * 0.076, 2.122, -0.541), (0.022, 0.007, 0.009))
        for j in range(4):
            m.oval(
                "Head",
                "51433e",
                (s * (0.152 - 0.004 * j), 2.216 - j * 0.042, -0.372),
                (0.009, 0.022, 0.012),
                9,
            )
        m.loft(
            "Head",
            "958571",
            [
                (s * 0.123, 2.134, -0.416),
                (s * 0.177, 2.12, -0.367),
                (s * 0.182, 2.184, -0.303),
                (s * 0.166, 2.26, -0.286),
            ],
            [0.031, 0.026, 0.019, 0.004],
            9,
        )
    for side in [-1, 1]:
        for j in range(3):
            x = side * (0.047 + 0.018 * j)
            m.loft(
                "Head",
                "5a3e3c",
                [
                    (x, 2.113, -0.546),
                    (x + 0.004, 2.071, -0.55 + 0.009 * j),
                    (x + 0.012 * side, 2.007 + j * 0.018, -0.536 + 0.005 * j),
                ],
                [0.006, 0.004, 0.0008],
                6,
            )
    m.oval("Head", "292025", (0, 1.997, -0.519), (0.034, 0.059, 0.023))
    for j in range(7):
        m.loft(
            "Neck",
            "baaa91",
            [
                (0, 2.247 - 0.018 * j, -0.221 + 0.039 * j),
                (0, 2.279 - 0.017 * j, -0.204 + 0.039 * j),
                (0, 2.309 - 0.015 * j, -0.162 + 0.042 * j),
            ],
            [0.021, 0.013, 0.002],
            7,
        )

    def skin(x, y, z):
        col = mix("544754", "c2bcaa", fade(y, 0.17, 1.82))
        spot = (
            np.cos(z * 62 + np.cos(y * 36))
            + np.cos(38 * x + 29 * y)
            + np.cos(z * 47 + x * 55)
        )
        col = mix(col, "775246", fade(spot, 1.2, 2.65) * 0.55)
        col = mix(col, "51424f", fade(z, -0.27, -0.49) * fade(y, 2.29, 2.13))
        col = mix(col, "633c35", fade(y, 0.375, 0.18) * fade(abs(x), 0.24, 0.42))
        col = mix(col, "a48370", fade(abs(x), 0.65, 0.88) * 0.78)
        col = mix(col, "625255", fade(z, -0.46, -0.541) * fade(y, 2.151, 2.095))
        return mix(
            col,
            "887466",
            np.maximum(0, np.cos(101 * y + x * 18 + np.sin(z * 29)))
            * fade(y, 1.91, 1.72)
            * fade(y, 1.18, 1.36)
            * 0.44,
        )

    def rig(x, y, z):
        out = {}
        left = np.ones_like(y)
        for s, h in [(-1, "L"), (1, "R")]:
            w = fade(s * x, 0.19, 0.376)
            low = fade(y, 1.045, 0.821)
            hand = fade(y, 0.226, 0.096)
            out["Arm" + h] = w * (1 - low)
            out["Elbow" + h] = w * low * (1 - hand)
            out["Wrist" + h] = w * hand
            left -= w
        head = fade(z, -0.261, -0.398)
        neck = fade(y, 1.82, 2.01)
        out["Head"] = left * head
        out["Neck"] = left * (1 - head) * neck
        out["Spine"] = left * (1 - head) * (1 - neck) * fade(y, 0.82, 1.37)
        out["Root"] = left * (1 - head) * (1 - neck) * (1 - fade(y, 0.82, 1.37))
        return out

    c.bake(m, 20900, skin, rig)
    m.save()


def dog(coat):
    m = Model("jauria_" + coat, "perro_" + coat)
    fur, light, leather = {
        "vieja": ("524c47", "ab9f8c", "8e3b28"),
        "pardo": ("544032", "957052", "685039"),
        "negro": ("2e2a28", "736961", "47453b"),
    }[coat]
    old = coat == "vieja"
    rng = np.random.default_rng(302)
    # Collar deshilachado, placa numerada y hebilla.
    neck = V([0, 0.883, 0.441])
    axis = unit(V([0, 0.76, 0.65]))
    for d, r, length, hue in [
        (0, 0.123, 0.059, leather),
        (-0.028, 0.125, 0.009, "342822"),
        (0.028, 0.125, 0.009, "372929"),
    ]:
        m.loft(
            "Neck",
            hue,
            [neck + axis * (d - length / 2), neck + axis * (d + length / 2)],
            r,
            20,
        )
    for j in range(12):
        a = j * np.pi / 6
        m.oval(
            "Neck",
            "ad9063",
            neck + V([0.122 * np.cos(a), -0.078 * np.sin(a), 0.093 * np.sin(a)]),
            (0.008, 0.009, 0.009),
            8,
        )
    m.loft("Neck", "9e8a6e", [(0, 0.814, 0.536), (0, 0.772, 0.551)], 0.006)
    m.loft("Neck", "b49a68", [(0, 0.754, 0.546), (0, 0.754, 0.561)], 0.029, 8)
    m.box("Neck", "3b2f28", (0, 0.755, 0.562), (0.023, 0.006, 0.004))
    for side, hand in [(1, "Left"), (-1, "Right")]:
        s = side
        # Pómulos y mechones del cuello, orientados hacia la cruz.
        for j in range(10):
            a = 0.2 * j - 0.92
            p = (
                neck
                + V([s * 0.091 * np.cos(a), 0.081 * np.sin(a), -0.08 * np.sin(a)])
                - axis * 0.073
            )
            m.loft(
                "Neck",
                light if j % 4 == 0 else fur,
                [
                    p,
                    p + V([s * 0.036, 0.023, -0.079]),
                    p + V([s * 0.031, 0.054 * np.sin(a) - 0.014, -0.142]),
                ],
                [0.033, 0.024, 0.001],
                7,
            )
        for j in range(6):
            p = V([s * 0.069, 0.976 - 0.009 * j, 0.584 - 0.015 * j])
            m.loft(
                "Head",
                light if j % 2 == 0 else fur,
                [
                    p,
                    p + V([s * 0.033, 0.016, -0.022]),
                    p + V([s * 0.054, -0.025, -0.065]),
                ],
                [0.022, 0.017, 0.002],
                7,
            )
        m.oval("Head", "251e1c", (s * 0.060, 1.008, 0.646), (0.024, 0.019, 0.027))
        m.oval(
            "Head",
            "d9c98a" if old and s == 1 else "ecae48",
            (s * 0.067, 1.007, 0.664),
            (0.011, 0.011, 0.012),
        )
        m.oval("Head", "121112", (s * 0.071, 1.006, 0.672), (0.006, 0.007, 0.006), 8)
        m.oval("Head", "fdf4d0", (s * 0.069, 1.011, 0.676), (0.003, 0.003, 0.003), 8)
        m.loft(
            "Head",
            fur,
            [
                (s * 0.031, 1.016, 0.684),
                (s * 0.066, 1.03, 0.642),
                (s * 0.085, 1.036, 0.589),
            ],
            [0.012, 0.019, 0.012],
        )
        m.loft(
            "Head",
            light,
            [
                (s * 0.029, 1.023, 0.677),
                (s * 0.068, 1.047, 0.631),
                (s * 0.094, 1.041, 0.588),
            ],
            [0.005, 0.01, 0.001],
        )
        m.oval("Head", fur, (s * 0.032, 0.946, 0.766), (0.027, 0.027, 0.045))
        m.loft(
            "Head",
            "ded3b8",
            [
                (s * 0.04, 0.931, 0.747),
                (s * 0.041, 0.902, 0.741),
                (s * 0.033, 0.885, 0.728),
            ],
            [0.009, 0.006, 0.0008],
            7,
        )
        m.loft(
            "Jaw",
            "d6c7a9",
            [(s * 0.031, 0.9, 0.704), (s * 0.036, 0.931, 0.71)],
            [0.008, 0.001],
            7,
        )
        for j in range(3):
            m.loft(
                "Head",
                "362c27",
                [
                    (s * 0.048, 0.949 + j * 0.006, 0.768),
                    (s * 0.086, 0.936 + j * 0.009, 0.732),
                    (s * 0.104, 0.934 + j * 0.008, 0.698),
                ],
                [0.0015, 0.001, 0.0003],
                5,
            )
        for back in [False, True]:
            bone = hand + ("Foot" if back else "Hand")
            for j in range(-1, 2):
                point = (
                    s * (0.13 if back else 0.12) + j * 0.026,
                    0.024,
                    0.388 * (-1) if back else 0.391,
                )
                m.oval(bone, light if old else fur, point, (0.018, 0.022, 0.036), 8)
                m.loft(
                    bone,
                    "211e1a",
                    [
                        point,
                        (point[0], 0.014, point[2] + 0.04),
                        (point[0], 0.004, point[2] + 0.054),
                    ],
                    [0.012, 0.007, 0.001],
                    6,
                )
        if old and s == 1:
            for i in range(3):
                m.loft(
                    "Head",
                    "c7a994",
                    [
                        (0.02 + i * 0.012, 1.059, 0.598),
                        (0.049 + i * 0.009, 1.023, 0.661),
                        (0.052 + i * 0.009, 0.982, 0.677),
                    ],
                    [0.003, 0.005, 0.002],
                    6,
                )
    # Pelaje junto a los corvejones y músculos de la cruz.
    for side, hand in [(1, "Left"), (-1, "Right")]:
        for j in range(7):
            x = side * (0.116 + 0.012 * np.sin(j))
            m.loft(
                hand + "UpperArm",
                fur if j % 3 else light,
                [
                    (x, 0.766, 0.302 - 0.024 * j),
                    (x * 1.34, 0.694, 0.29 - 0.024 * j),
                    (x * 1.44, 0.595 + 0.067 * np.sin(j), 0.25 - 0.024 * j),
                ],
                [0.035, 0.021, 0.0008],
                7,
            )
            m.loft(
                hand + "UpperLeg",
                fur,
                [
                    (x, 0.697, -0.428 + 0.015 * j),
                    (x * 1.33, 0.62, -0.462 + 0.015 * j),
                    (x * 1.34, 0.533 + 0.04 * np.cos(j), -0.45 + 0.017 * j),
                ],
                [0.035, 0.022, 0.0008],
                7,
            )
    for i in range(40):
        x, z = rng.uniform(-0.086, 0.086), rng.uniform(-0.27, 0.37)
        y = 0.838 - 0.059 * abs(x / 0.086)
        m.loft(
            "Chest" if z > 0.07 else "Spine",
            light if i % 6 == 0 else fur,
            [
                (x, y, z),
                (x * 1.1, y + 0.039, z - 0.012),
                (x * 1.2, y + rng.uniform(0.052, 0.083), z - 0.086),
            ],
            [0.024, 0.019, 0.0008],
            6,
        )
    scale = {"vieja": 1.06, "pardo": 1, "negro": 0.97}[coat]
    for p, *_ in m.parts:
        p *= scale
    gestos.pack(m, coat)
    m.save("pelo")


def scavenger(guard):
    m = Model(
        "vigia" if guard else "saqueador",
        "persona_chatarrero" if guard else "jugador_chico",
    )
    gestos.patrol(m, guard)
    metal = "474c49"
    brass = "b08c58"
    charcoal = "22252b"
    olive = "585641" if guard else "434b48"
    cloth = "71573d" if guard else "53372b"
    # Pasamontañas, casco remachado y pantalla con juntas de goma.
    h = "Head"
    base = 1.491 if guard else 1.462

    def p(x, y, z):
        return (x, base + y, z)

    m.loft(
        h,
        "353536" if guard else "323036",
        [p(0, y, 0) for y in [-0.021, 0.04, 0.117, 0.16, 0.214]],
        [(0.084, 0.1), (0.095, 0.104), (0.101, 0.114), (0.121, 0.123), (0.084, 0.098)],
        24,
        (0, 0, 1),
    )
    if not guard:
        m.loft(
            h,
            olive,
            [p(0, y, -0.002) for y in [0.123, 0.138, 0.211, 0.252, 0.279, 0.283]],
            [
                (0.159, 0.161),
                (0.15, 0.152),
                (0.141, 0.143),
                (0.101, 0.109),
                (0.053, 0.059),
                (0.008, 0.011),
            ],
            24,
            (0, 0, 1),
        )
        for r, y, c in [
            (0.16, 0.129, "232827"),
            (0.15, 0.169, cloth),
            (0.149, 0.187, brass),
        ]:
            m.loft(h, c, [p(0, y - 0.005, -0.002), p(0, y + 0.005, -0.002)], r, 24)
        for j in range(12):
            a = j * np.pi / 6
            m.oval(
                h,
                brass,
                p(0.15 * np.cos(a), 0.169, 0.15 * np.sin(a)),
                (0.006, 0.006, 0.006),
                8,
            )
    else:
        m.loft(
            h,
            "565141",
            [p(0, y, -0.015) for y in [0.123, 0.213, 0.251, 0.264]],
            [(0.126, 0.141), (0.129, 0.138), (0.096, 0.126), (0.038, 0.058)],
            18,
            (0, 0, 1),
        )
        m.oval(h, cloth, p(0, 0.155, 0.027), (0.137, 0.039, 0.141))
    for s in [-1, 1]:
        m.oval(h, olive, p(s * 0.102, 0.079, -0.025), (0.033, 0.096, 0.067))
        for z, r, c in [
            (0.079, 0.056, charcoal),
            (0.118, 0.049, metal),
            (0.133, 0.041, "15191e"),
            (0.142, 0.035, "31545d"),
        ]:
            m.loft(
                h, c, [p(0.055 * s, 0.103, z), p(0.057 * s, 0.103, z + 0.016)], r, 16
            )
        m.box(
            h,
            "a1c3be",
            p(0.057 * s - 0.007, 0.112, 0.159),
            (0.042, 0.005, 0.002),
            -0.46,
        )
        m.box(
            h,
            "698f8c",
            p(0.057 * s + 0.003, 0.102, 0.159),
            (0.028, 0.003, 0.002),
            -0.46,
        )
        if not guard:
            for r, z, c in [
                (0.037, 0.06, metal),
                (0.042, 0.093, olive),
                (0.044, 0.139, charcoal),
                (0.035, 0.15, metal),
            ]:
                m.loft(
                    h, c, [p(0.081 * s, 0.018, z), p(0.1 * s, 0.014, z + 0.028)], r, 14
                )
            for j in range(4):
                m.box(
                    h,
                    "1d2123",
                    p(0.1 * s, 0.001 + j * 0.009, 0.179),
                    (0.043, 0.004, 0.003),
                )
    if guard:
        for i in range(5):
            m.oval(
                h,
                ("53362d", "7f4535")[i % 2],
                p(0, 0.054 - i * 0.022, 0.01),
                (0.112, 0.025, 0.121),
            )
    else:
        m.oval(h, metal, p(0, 0.025, 0.091), (0.07, 0.074, 0.061))
        for z, r, c in [
            (0.131, 0.045, "202526"),
            (0.159, 0.04, "847357"),
            (0.166, 0.034, "303331"),
        ]:
            m.loft(h, c, [p(0, 0.012, z), p(0, 0.012, z + 0.017)], r, 16)
        for j in range(4):
            m.box(h, "18191a", p(0, j * 0.011 - 0.005, 0.184), (0.044, 0.005, 0.003))
    # Correajes de lona sobre el abrigo y cartucheras.
    for s in [-1, 1]:
        k = 0.027 if guard else 0
        for z, width, col in [(0.137, 0.046, cloth), (0.15, 0.027, "846b49")]:
            m.box(
                "Chest", col, (s * 0.12, 1.256 + k, z), (width, 0.302, 0.022), -0.15 * s
            )
        m.box("Chest", brass, (s * 0.12, 1.239 + k, 0.164), (0.059, 0.048, 0.014))
        m.box("Chest", cloth, (s * 0.12, 1.239 + k, 0.173), (0.048, 0.025, 0.009))
        for j in range(2):
            x = s * (0.046 + 0.09 * j)
            m.box("Spine", olive, (x, 1.046, 0.156 - j * 0.029), (0.082, 0.124, 0.068))
            m.box("Spine", cloth, (x, 1.078, 0.19 - j * 0.029), (0.084, 0.048, 0.016))
            m.oval("Spine", brass, (x, 1.06, 0.2 - j * 0.029), (0.008, 0.008, 0.005), 8)
        if guard:
            for z, r, c in [
                (0.193, 0.035, charcoal),
                (0.193, 0.04, metal),
                (0.193, 0.03, "232724"),
            ]:
                m.loft(
                    "Optica",
                    c,
                    [(s * 0.049, 1.236 + k, z), (s * 0.049, 1.118 + k, z)],
                    r,
                    14,
                )
            m.loft(
                "Optica",
                charcoal,
                [(s * 0.049, 1.235 + k, 0.193), (s * 0.049, 1.266 + k, 0.193)],
                0.027,
                12,
            )
            m.loft(
                "Chest",
                "34312a",
                [(s * 0.092, 1.418, 0.132), (s * 0.069, 1.225, 0.191)],
                0.008,
            )
        else:
            m.oval(
                "LeftUpperArm" if s > 0 else "RightUpperArm",
                olive,
                (s * 0.206, 1.311, -0.011),
                (0.095, 0.114, 0.107),
            )
            for j in range(3):
                m.loft(
                    "LeftUpperArm" if s > 0 else "RightUpperArm",
                    "9c683e",
                    [
                        (s * (0.208 + 0.014 * j), 1.312 - 0.017 * j, -0.106),
                        (s * (0.26 + 0.01 * j), 1.316 - 0.017 * j, -0.085),
                    ],
                    0.007,
                    7,
                )
    if guard:
        m.box("Optica", charcoal, (0, 1.203, 0.195), (0.11, 0.045, 0.045))
        m.box("Chest", olive, (0, 1.24, -0.205), (0.36, 0.426, 0.17))
        m.box("Chest", cloth, (0, 1.33, -0.294), (0.37, 0.122, 0.034))
        for s in [-1, 1]:
            m.box("Chest", charcoal, (s * 0.11, 1.247, -0.317), (0.034, 0.364, 0.018))
    else:
        m.box("Chest", charcoal, (-0.098, 1.31, 0.195), (0.088, 0.139, 0.054))
        m.loft(
            "Chest", charcoal, [(-0.128, 1.348, 0.181), (-0.173, 1.572, 0.177)], 0.005
        )
        for j in range(5):
            m.box(
                "Chest", metal, (-0.098, 1.326 - 0.009 * j, 0.224), (0.07, 0.003, 0.005)
            )
        m.box("Chest", brass, (-0.096, 1.353, 0.224), (0.049, 0.013, 0.004))
    # Herramienta de desguace sujeta al cinturón.
    m.loft("Hips", "744731", [(0.205, 0.988, 0.041), (0.224, 0.495, -0.064)], 0.021)
    m.box("Hips", metal, (0.219, 0.93, 0.084), (0.054, 0.081, 0.19), 0.03)
    m.box("Hips", "a49b87", (0.219, 0.93, 0.179), (0.038, 0.103, 0.014))
    m.box("Hips", cloth, (0.217, 0.849, 0.038), (0.056, 0.043, 0.104))
    m.save("ropa")


if __name__ == "__main__":
    if not sys.argv[1:] or "mutantes" in sys.argv:
        caller()
        tenant()
    if not sys.argv[1:] or "equipo" in sys.argv:
        scavenger(False)
        scavenger(True)
        for coat in ["vieja", "pardo", "negro"]:
            dog(coat)
