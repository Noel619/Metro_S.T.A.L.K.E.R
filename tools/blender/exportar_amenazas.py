import json
import struct
from pathlib import Path

import numpy as np
from amenazas import Model, chunk, rgb

dest = Path("build/GLB")
dest.mkdir(exist_ok=True)
clips = json.loads(Path("build/poses.json").read_text())
for name in [
    "llamador",
    "inquilino",
    "vigia",
    "saqueador",
    "jauria_negro",
    "jauria_pardo",
    "jauria_vieja",
]:
    m = Model(name, name)
    g = m.data
    for mat in g["materials"]:
        color = (
            rgb("733c2c" if name == "vigia" else "513f30").tolist() + [1.0]
            if mat["name"] == "prenda_jugador"
            else [1.0] * 4
        )
        mat["pbrMetallicRoughness"] = {
            "baseColorFactor": color,
            "roughnessFactor": 0.85,
            "metallicFactor": 0,
        }
    for node in g["nodes"]:
        if node["name"] == "mascarilla" or node["name"] == "cara":
            node.pop("mesh", None)
            node.pop("skin", None)
    for clip, tracks in clips.get(name, {}).items():
        anim = {"name": clip, "channels": [], "samplers": []}
        total = len(next(iter(tracks.values()))["rotation"])
        time = m.add(np.arange(total) / 30, "SCALAR")
        g["accessors"][time].update(min=[0], max=[(total - 1) / 30])
        for bone, track in tracks.items():
            idx = next(i for i, node in enumerate(g["nodes"]) if node["name"] == bone)
            for key, frames in track.items():
                values = np.asarray(frames)
                if np.max(abs(values - values[0])) < 1e-6:
                    continue
                out = m.add(values, "VEC4" if key == "rotation" else "VEC3")
                anim["channels"].append(
                    {
                        "sampler": len(anim["samplers"]),
                        "target": {"node": idx, "path": key},
                    }
                )
                anim["samplers"].append(
                    {"input": time, "output": out, "interpolation": "LINEAR"}
                )
        g.setdefault("animations", []).append(anim)
    g["buffers"] = [{"byteLength": len(m.bin)}]
    body = chunk(json.dumps(g, separators=(",", ":")).encode(), b"JSON") + chunk(
        bytes(m.bin), b"BIN\0"
    )
    (dest / (name + ".glb")).write_bytes(
        struct.pack("<4sII", b"glTF", 2, len(body) + 12) + body
    )
    print(name, len(g["animations"]))
