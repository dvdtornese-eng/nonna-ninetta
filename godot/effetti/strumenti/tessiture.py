#!/usr/bin/env python3
"""L'atlante delle particelle (512×512, 4×4 celle da 128): sbuffo a 8 fotogrammi che si sfrangia (celle 0-7),
goccia 8, bagliore 9, scheggia 10, granello 11, foglia 12, seme 13, anello 14, piuma 15.
Uso: python3 -I godot/effetti/strumenti/tessiture.py godot/effetti/tessiture/atlante.png"""
import sys
import numpy as np
from PIL import Image

N = 128
y, x = np.mgrid[0:N, 0:N] / (N - 1) * 2 - 1
r = np.hypot(x, y)
rng = np.random.RandomState(7)

def rumore(f, sx=0.0, sy=0.0):
    g = rng.rand(64, 64)
    def a(f, dx, dy):
        u, v = (x + 1) * 0.5 * f + dx, (y + 1) * 0.5 * f + dy
        i, j = np.floor(u).astype(int), np.floor(v).astype(int)
        fu, fv = u - i, v - j
        fu, fv = fu * fu * (3 - 2 * fu), fv * fv * (3 - 2 * fv)
        q = lambda p, k: g[k % 64, p % 64]
        return (q(i, j) * (1 - fu) + q(i + 1, j) * fu) * (1 - fv) + (q(i, j + 1) * (1 - fu) + q(i + 1, j + 1) * fu) * fv
    return (a(f, sx, sy) * 0.6 + a(f * 2.1, sy * 2 + 7, sx * 2) * 0.28 + a(f * 4.3, 3, 11) * 0.12)

def liscio(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

atlante = np.zeros((N * 4, N * 4, 4))

def cella(n, alfa, chiaro=1.0):
    cy, cx = divmod(n, 4)
    c = np.zeros((N, N, 4))
    c[..., :3] = np.clip(np.broadcast_to(chiaro, (N, N)), 0, 1)[..., None]
    c[..., 3] = np.clip(alfa, 0, 1) * liscio(1.0, 0.93, r)
    atlante[cy * N:(cy + 1) * N, cx * N:(cx + 1) * N] = c

# lo sbuffo: un grumo di macchie tonde che gonfia e si rompe
centri = [(rng.uniform(-0.35, 0.35), rng.uniform(-0.35, 0.35), rng.uniform(0.3, 0.5)) for _ in range(9)]
for f in range(8):
    t = f / 7
    d = np.zeros((N, N))
    for cx_, cy_, pr in centri:
        k = 0.85 + 0.45 * t
        d += np.clip(1 - (np.hypot(x - cx_ * k, y - cy_ * k) / (pr * (0.9 + 0.35 * t))) ** 2, 0, 1)
    rum = rumore(5, t * 1.6, -t * 1.1)
    fine = rumore(9, -t * 2.2, t * 1.7)     # sfilacci: senza, a schermo pareva un batuffolo pieno
    dens = np.clip(d * 0.5, 0, 1) * liscio(1.0, 0.2, r * (0.75 + 0.6 * rumore(3.5, t, t)))
    alfa = liscio(0.0 + 0.3 * t, 1.1 + 0.25 * t, dens + (rum - 0.5) * (1.0 + 0.5 * t) + (fine - 0.5) * 0.6) * (0.4 + 0.8 * rum) * liscio(0.95, 0.05, r)
    cella(f, alfa, 0.82 + 0.3 * rumore(4, -t, t) - 0.12 * y)
# goccia: corpo quasi trasparente, bordo e un punto di luce
cella(8, liscio(0.62, 0.5, r) * 0.55 + liscio(0.34, 0.5, r) * liscio(0.66, 0.5, r) * 0.45 + liscio(0.2, 0.05, np.hypot(x + 0.18, y + 0.2)), 0.75 + liscio(0.25, 0.05, np.hypot(x + 0.18, y + 0.2)))
cella(9, np.exp(-r * r * 14) + np.clip(1 - r, 0, 1) ** 2 * 0.35)
# scheggia: un pezzetto spigoloso, con un lato più chiaro
sch = np.maximum.reduce([x * 0.9 + y * 0.35, -x * 0.8 + y * 0.5, -y * 0.95 - x * 0.2, y * 0.7 + x * 0.1, -x * 0.5 - y * 0.6])
cella(10, liscio(0.55, 0.48, sch), 0.75 + 0.25 * liscio(0.1, -0.1, x * 0.6 + y) + 0.1 * (rumore(9) - 0.5))
cella(11, liscio(0.7, 0.25, r + (rumore(5) - 0.5) * 0.45))
# foglia: a mandorla con la nervatura
v = y - 0.12 * x * x
hw = 0.42 * np.clip(1 - x * x, 0, 1) ** 0.8
cella(12, liscio(0.0, 0.05, hw - np.abs(v)) * (np.abs(x) < 0.97), 0.8 + 0.25 * liscio(-0.3, 0.3, v) - 0.35 * liscio(0.05, 0.0, np.abs(v)) + 0.2 * (rumore(8) - 0.5))
cella(13, liscio(1.0, 0.85, np.hypot(x * 1.2, y * 2.4)), 0.85 - 0.3 * y)
# anello degli spruzzi
cella(14, liscio(0.5, 0.74, r) * liscio(0.94, 0.78, r) + liscio(0.7, 0.0, r) * 0.08)
# piuma: rachide e barbe
hw = 0.3 * np.clip(1 - x * x, 0, 1) ** 0.7
barbe = 0.72 + 0.28 * np.sin((x * 2.2 - np.abs(y) * 1.3) * 26)
cella(15, liscio(0.0, 0.08, hw - np.abs(y - 0.08 * x * x)) * barbe + liscio(0.035, 0.01, np.abs(y - 0.08 * x * x)) * (np.abs(x) < 0.95))

# il colore anche dove l'alfa è zero, sennò le mipmap scuriscono i bordi
Image.fromarray((atlante * 255 + 0.5).astype(np.uint8), "RGBA").save(sys.argv[1], optimize=True)
