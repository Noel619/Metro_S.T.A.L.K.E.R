"""Movimientos de los modelos equipados, en el espacio +Z de los GLB base."""

import copy

import numpy as np
from scipy.spatial.transform import Rotation as R
from scipy.spatial.transform import Slerp


def floats(m, idx):
    a = m.data["accessors"][idx]
    view = m.data["bufferViews"][a["bufferView"]]
    dim = {"SCALAR": 1, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
    start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
    return (
        np.frombuffer(m.bin, "<f4", a["count"] * dim, start)
        .reshape(-1, dim)
        .astype(float)
    )


def channels(m, clip):
    return {
        (m.data["nodes"][c["target"]["node"]]["name"], c["target"]["path"]): clip[
            "samplers"
        ][c["sampler"]]
        for c in clip["channels"]
    }


def read(m, sampler, times, path):
    t = floats(m, sampler["input"]).ravel()
    v = floats(m, sampler["output"])
    if path == "rotation":
        return Slerp(t, R.from_quat(v))(np.clip(times, t[0], t[-1]))
    return np.stack([np.interp(times, t, x) for x in v.T], axis=1)


def write(m, sampler, clock, data):
    if isinstance(data, R):
        data = data.as_quat()
        # Un solo hemisferio entre muestras sucesivas.
        flip = np.sum(data[1:] * data[:-1], axis=1) < 0
        data[1:] *= np.cumprod(np.where(flip, -1, 1))[:, None]
    sampler.update(
        input=clock,
        output=m.add(data, "VEC" + str(data.shape[1])),
        interpolation="LINEAR",
    )


def ease(x, a, b):
    u = np.clip((x - a) / (b - a), 0, 1)
    return u * u * (3 - 2 * u)


def pack(m, coat):
    delay, alert = {"vieja": (0.0, 1.15), "pardo": (0.17, 0.73), "negro": (0.36, 0.96)}[
        coat
    ]
    for clip in m.data["animations"]:
        mode = clip["name"].split("-")[0]
        tracks = channels(m, clip)
        clock = max(
            (s["input"] for s in tracks.values()),
            key=lambda idx: m.data["accessors"][idx]["count"],
        )
        t = floats(m, clock).ravel()
        u = t / t[-1]
        phase = (u - delay) * np.pi * 2
        rest = mode in ("vigilar", "quieto", "echado", "olfatear")
        envelope = np.sin(np.pi * u) ** 2 if mode in ("aullar", "morder") else 1.0

        def bend(name, axis, angle, tracks=tracks, t=t, clock=clock, envelope=envelope):
            s = tracks[name, "rotation"]
            q = read(m, s, t, "rotation")
            write(
                m,
                s,
                clock,
                q * R.from_euler(axis, (angle * envelope)[:, None], degrees=True),
            )

        for ear, side in [("LeftEar", 1), ("RightEar", -1)]:
            # La oreja más cercana reacciona primero. El lado roto vibra menos.
            x = (u - delay - 0.083 * side) % 1.0
            flick = (ease(x, 0.24, 0.29) - ease(x, 0.29, 0.38)) - 0.48 * (
                ease(x, 0.36, 0.4) - ease(x, 0.4, 0.48)
            )
            strength = 0.45 if coat == "vieja" and side == 1 else 1.0
            bend(
                ear,
                "x",
                strength
                * ((-24 if rest else -7) * flick + 4 * np.sin(phase + 0.65 * side)),
            )
        for k in range(3):
            wave = phase - 0.61 * k
            bend(
                "Tail" + str(k + 1),
                "z",
                (3.7 if rest else 2.3)
                * alert
                * (np.sin(wave) + 0.45 * np.sin(2 * wave - 0.3)),
            )
        if mode in ("vigilar", "quieto"):
            listen = ease(u, 0.22, 0.32) - ease(u, 0.63, 0.78)
            bend("Head", "y", alert * (12 * listen + 2 * np.sin(phase)))
            bend("Neck", "z", alert * (6 * np.sin(phase) + 3 * np.sin(2 * phase)))
            bend("Jaw", "x", 3 + 2.8 * np.sin(phase * 5 + 0.38 * np.cos(phase)))
        if mode == "olfatear":
            bend("Head", "z", alert * 11 * np.sin(phase))
        if mode == "aullar":
            bend("Jaw", "x", 5 * np.sin(phase * 6))
            bend("Head", "z", 7 * np.sin(phase))


def norm(x):
    return x / np.maximum(1e-9, np.linalg.norm(x, axis=-1, keepdims=True))


def aim(a, b):
    a, b = norm(a), norm(b)
    return R.from_quat(np.column_stack((np.cross(a, b), 1 + (a * b).sum(axis=1))))


def optics(m):
    skin = m.data["skins"][0]
    chest = m.joints["Chest"]
    nodes = m.data["nodes"]
    nodes[skin["joints"][chest]]["children"].append(len(nodes))
    m.joints["Optica"] = len(skin["joints"])
    skin["joints"].append(len(nodes))
    nodes.append({"name": "Optica"})
    binds = floats(m, skin["inverseBindMatrices"])
    skin["inverseBindMatrices"] = m.add(np.vstack([binds, binds[chest]]), "MAT4")
    for clip in m.data["animations"]:
        for path, base in [
            ("rotation", R.identity(2)),
            ("translation", np.zeros((2, 3))),
        ]:
            clock = next(
                s["input"]
                for s in clip["samplers"]
                if m.data["accessors"][s["input"]]["count"] == 2
            )
            clip["channels"].append(
                {
                    "sampler": len(clip["samplers"]),
                    "target": {"node": len(nodes) - 1, "path": path},
                }
            )
            sampler = {}
            write(m, sampler, clock, base)
            clip["samplers"].append(sampler)


def patrol(m, guard):
    if guard:
        optics(m)
    clips = m.data["animations"]
    new = copy.deepcopy(next(c for c in clips if c["name"] == "reposo-loop"))
    new["name"] = "avistar" if guard else "transmitir"
    clips.append(new)
    tracks = channels(m, new)
    clock = tracks["Hips", "translation"]["input"]
    t = floats(m, clock).ravel()
    nodes = m.data["nodes"]
    skin = m.data["skins"][0]
    binds = floats(m, skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    parent = {nodes[i]["name"]: n["name"] for n in nodes for i in n.get("children", [])}
    pos, rot = {}, {}
    grip = ease(t, 0.05, 0.67) - ease(t, 3.34, 3.97)
    raise_up = ease(t, 0.65, 1.23) - ease(t, 2.81, 3.38)
    scan = ease(t, 1.14, 1.66) - 1.92 * ease(t, 1.92, 2.62) + 0.92 * ease(t, 2.75, 3.2)
    yaw = scan * 24 if guard else -18 * grip + scan * 9
    for name in m.joints:
        p = parent[name]
        local = read(m, tracks[name, "rotation"], t, "rotation")
        offset = read(m, tracks[name, "translation"], t, "translation")
        rot[name] = rot[p] * local if p in rot else local
        pos[name] = pos[p] + rot[p].apply(offset) if p in rot else offset
        if name in ("Chest", "Head"):
            amount = 0.34 if name == "Chest" else 0.66
            pitch = -3 * raise_up if guard else 15 * grip + 4 * scan
            rot[name] = (
                R.from_euler(
                    "yx", np.stack([amount * yaw, amount * pitch], axis=1), degrees=True
                )
                * rot[name]
            )
            write(m, tracks[name, "rotation"], clock, rot[p].inv() * rot[name])

    def frame(name, point):
        local = binds[m.joints[name]]
        return pos[name] + rot[name].apply(local[:3, :3] @ point + local[:3, 3])

    w = raise_up[:, None]
    arc = 4 * w * (1 - w)
    if guard:
        # Los oculares se fijan al casco al acabar la elevación.
        center = np.array([0, 1.203, 0.193])
        pivot = (
            frame("Chest", center) * (1 - w)
            + frame("Head", [0, 1.594, 0.258]) * w
            + arc * [0, 0, 0.104]
        )
        rel = (
            rot["Chest"].inv()
            * rot["Head"]
            * R.from_matrix(binds[m.joints["Head"], :3, :3])
            * R.from_euler("x", -90, degrees=True)
            * R.from_matrix(binds[m.joints["Chest"], :3, :3]).inv()
        )
        turn = R.from_rotvec(w * rel.as_rotvec())
        origin = binds[m.joints["Chest"]] @ np.r_[center, 1]
        write(m, tracks["Optica", "rotation"], clock, turn)
        write(
            m,
            tracks["Optica", "translation"],
            clock,
            rot["Chest"].inv().apply(pivot - pos["Chest"]) - turn.apply(origin[:3]),
        )

    for side, sign in [("Right", -1), ("Left", 1)]:
        if not guard and sign == 1:
            continue
        upper, lower, hand = [side + k for k in ("UpperArm", "LowerArm", "Hand")]
        base = pos[upper]
        a = pos[lower] - base
        b = pos[hand] - pos[lower]
        weight = grip[:, None]
        if guard:
            end = (
                pivot
                + (1 - w) * [0.136 * sign, -0.079, 0.009]
                + w
                * rot["Head"].apply(
                    binds[m.joints["Head"], :3, :3] @ [0.136 * sign, -0.079, 0.009]
                )
            )
        else:
            end = frame("Chest", [-0.149, 1.244, 0.274])
        wrist = (
            pos[hand] * (1 - weight)
            + weight * end
            + 4 * weight * (1 - weight) * [0.052 * sign, 0.004, 0.112]
        )
        # Triángulo hombro, codo, muñeca. El codo sale hacia fuera al doblarse.
        axis = norm(wrist - base)
        pole = np.array([0.74 * sign, -1, -0.26])
        pole = norm(pole - (axis @ pole)[:, None] * axis)

        def length(x):
            return np.linalg.norm(x, axis=1, keepdims=True)

        d = np.minimum(length(wrist - base), length(a) + length(b) - 0.00001)
        along = (length(a) ** 2 - length(b) ** 2 + d * d) / (2 * d)
        elbow = along * axis + np.sqrt(np.maximum(0, length(a) ** 2 - along**2)) * pole
        # Se mezcla al principio para evitar saltos si el brazo está casi recto.
        q = aim(a, elbow)
        top = R.from_rotvec(q.as_rotvec() * ease(weight, 0, 0.52)) * rot[upper]
        q = aim(b, d * axis - elbow)
        bottom = R.from_rotvec(q.as_rotvec() * ease(weight, 0, 0.52)) * rot[lower]
        palm = bottom * rot[lower].inv() * rot[hand]
        direction = palm.apply([0.0, 1.0, 0.0])
        goal = np.broadcast_to(
            [-0.64 * sign, 0.86, 0.30 if guard else -0.21], direction.shape
        )
        palm = R.from_rotvec(aim(direction, goal).as_rotvec() * weight) * palm
        write(m, tracks[upper, "rotation"], clock, rot[parent[upper]].inv() * top)
        write(m, tracks[lower, "rotation"], clock, top.inv() * bottom)
        write(m, tracks[hand, "rotation"], clock, bottom.inv() * palm)
