#!/usr/bin/env python3
"""La mappa del viso (nonna/viso_uv.png): per ogni punto dell'immagine della nonna che sta sul viso dice dove si trova
sulla testa a riposo (R = x, G = altezza, B = 1). Il modello non ha forme né ossa del viso: con questa lo shader
`viso.gdshader` disegna palpebre e bocca. Si rilancia se cambia il modello: /home/claude/venv-bpy/v/bin/python nonna/mappa_viso.py
(serve bpy con numpy). I riquadri qui sotto devono restare uguali a quelli dello shader."""
import struct
import zlib
from pathlib import Path

import bpy
import numpy as np

QUI = Path(__file__).resolve().parent
LATO = 1024
X0, LX = -0.06, 0.12  # m, riquadro del viso nel modello non scalato
Z0, LZ = 1.47, 0.12

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(QUI.parent / "modelli" / "nonna-ninetta.glb"))
o = bpy.data.objects["Mesh_0"]
me = o.data
me.calc_loop_triangles()
M = np.array(o.matrix_world)
v = np.array([p.co for p in me.vertices]) @ M[:3, :3].T + M[:3, 3]
uv = np.array([u.uv for u in me.uv_layers[0].data])
img = np.zeros((LATO, LATO, 3), np.uint8)
for t in me.loop_triangles:
    p = v[list(t.vertices)]
    # solo il davanti del viso: in Blender il davanti è -Y
    if p[:, 2].max() < Z0 or p[:, 2].min() > Z0 + LZ or abs(p[:, 0]).min() > LX / 2 or p[:, 1].max() > -0.02:
        continue
    q = uv[list(t.loops)] * LATO
    q[:, 1] = LATO - q[:, 1]
    # un margine di 1,5 punti intorno: ai bordi delle isole il filtro non pesca il nero
    x0, y0 = np.floor(q.min(0) - 2).astype(int).clip(0, LATO - 1)
    x1, y1 = np.ceil(q.max(0) + 2).astype(int).clip(0, LATO - 1)
    gx, gy = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
    d = (q[1, 1] - q[2, 1]) * (q[0, 0] - q[2, 0]) + (q[2, 0] - q[1, 0]) * (q[0, 1] - q[2, 1])
    if abs(d) < 1e-9 or not gx.size:
        continue
    a = ((q[1, 1] - q[2, 1]) * (gx - q[2, 0]) + (q[2, 0] - q[1, 0]) * (gy - q[2, 1])) / d
    b = ((q[2, 1] - q[0, 1]) * (gx - q[2, 0]) + (q[0, 0] - q[2, 0]) * (gy - q[2, 1])) / d
    c = 1 - a - b
    lato = np.array([np.linalg.norm(q[1] - q[2]), np.linalg.norm(q[2] - q[0]), np.linalg.norm(q[0] - q[1])])
    soglia = -1.5 * lato / abs(d)
    dentro = (a >= soglia[0]) & (b >= soglia[1]) & (c >= soglia[2])
    sotto = img[y0:y1, x0:x1]
    # il margine non copre ciò che è già dentro un altro triangolo
    pieno = (a >= 0) & (b >= 0) & (c >= 0)
    scrivi = pieno | (dentro & (sotto[..., 2] == 0))
    x = a * p[0, 0] + b * p[1, 0] + c * p[2, 0]
    z = a * p[0, 2] + b * p[1, 2] + c * p[2, 2]
    sotto[scrivi] = np.stack([(x - X0) / LX * 255, (z - Z0) / LZ * 255, np.full_like(x, 255)], -1).clip(0, 255).round()[scrivi]


def pezzo(tipo: bytes, dati: bytes) -> bytes:
    return struct.pack(">I", len(dati)) + tipo + dati + struct.pack(">I", zlib.crc32(tipo + dati))


righe = b"".join(b"\0" + img[i].tobytes() for i in range(LATO))
(QUI / "viso_uv.png").write_bytes(b"\x89PNG\r\n\x1a\n" + pezzo(b"IHDR", struct.pack(">IIBBBBB", LATO, LATO, 8, 2, 0, 0, 0))
    + pezzo(b"IDAT", zlib.compress(righe, 9)) + pezzo(b"IEND", b""))
print("scritta", (QUI / "viso_uv.png").stat().st_size, "byte")
