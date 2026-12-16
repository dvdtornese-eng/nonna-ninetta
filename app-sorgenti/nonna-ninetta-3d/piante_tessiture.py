"""9 · Tessiture delle piante, disegnate da zero (nessuna immagine di terzi).

  /home/claude/bvenv/bin/python piante_tessiture.py <cartella di lavoro>

- foglie.webp: atlante 1024×1024 a 4×4 caselle con trasparenza. Riga 1: rametti d'ulivo (l'ultimo con le olive);
  riga 2: foglie di vite (2), di fico, grappolo d'uva; riga 3: mandorlo (foglie, fiori), melograno, geranio;
  riga 4: erba verde, erba secca, foglia di cicoria, macchia (lentisco).
- corteccia.webp/-n: corteccia d'ulivo a placche e fessure, 1 m; si ripete.
- pala.webp/-n: pala di fico d'India con le areole e le spine.
Le foglie si disegnano al doppio e si rimpiccioliscono (bordi morbidi); dove non c'è foglia il colore è quello medio
della casella, così i bordi non scuriscono quando il browser rimpicciolisce la tessitura.
"""
import os, sys, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rumore import fbm, voronoi, normali, colore, sl, salva_rgba, salva_normali

out = sys.argv[1] if len(sys.argv) > 1 else "."
S = 512                      # lato della casella nel disegno grande (2048 in tutto)
rg = np.random.default_rng(11)
big = Image.new("RGBA", (4 * S, 4 * S), (0, 0, 0, 0))
dr = ImageDraw.Draw(big)

def tinta(c, v=12):
    return tuple(int(np.clip(x + rg.normal(0, v), 0, 255)) for x in c) + (255,)

def foglia(ox, oy, ang, L, W, col, forma="lancia", denti=0, costola=None):
    """foglia dalla base (ox, oy) verso ang (radianti, 0 = su): due metà con toni diversi e la nervatura"""
    t = np.linspace(0, 1, 28)
    if forma == "lancia": w = W * np.sin(np.pi * t) ** 0.85 * (1 - 0.35 * t)
    elif forma == "ovale": w = W * np.sin(np.pi * np.clip(t, 0, 1)) ** 0.5
    else: w = W * (np.sin(np.pi * t) ** 0.7) * (1 + 0.35 * np.sin(t * 9 * np.pi)) * (1 - 0.2 * t)   # cicoria, ondulata
    if denti: w = w * (1 + 0.12 * np.abs(np.sin(t * denti * np.pi)))
    d = np.array([math.sin(ang), -math.cos(ang)]); p = np.array([math.cos(ang), math.sin(ang)])
    asse = np.array([ox, oy]) + np.outer(t * L, d) + np.outer(np.sin(np.pi * t) * L * 0.06, p)
    sx = asse + w[:, None] * p; dx = asse - w[:, None] * p
    c1 = tinta(col, 10); c2 = tuple(max(0, x - 18) for x in c1[:3]) + (255,)
    dr.polygon([tuple(q) for q in np.vstack([asse, sx[::-1]])], fill=c1)
    dr.polygon([tuple(q) for q in np.vstack([asse, dx[::-1]])], fill=c2)
    cc = costola or tuple(min(255, x + 35) for x in c1[:3]) + (255,)
    dr.line([tuple(q) for q in asse[:-4]], fill=cc, width=max(1, int(W / 6)))

def palmata(cx, cy, R, col, lobi=5, prof=0.3, ang0=0.0):
    """foglia palmata (vite, fico, geranio): contorno a lobi dentellati e nervature a raggiera"""
    th = np.linspace(0, 2 * np.pi, 220, endpoint=False)
    r = R * (1 - prof + prof * np.abs(np.cos(lobi / 2 * (th - ang0)))) * (1 + 0.04 * np.sin(th * 46))
    r *= np.where(np.abs(((th - ang0 + np.pi) % (2 * np.pi)) - np.pi) > 2.75, 0.55, 1.0)    # il seno del picciolo
    pts = [(cx + r[i] * math.sin(th[i]), cy - r[i] * math.cos(th[i])) for i in range(len(th))]
    c = tinta(col, 10); dr.polygon(pts, fill=c)
    for k in range(lobi):
        a = ang0 + np.pi + (k - (lobi - 1) / 2) * (2 * np.pi / (lobi + 1.4))
        dr.line([(cx, cy), (cx + 0.85 * R * math.sin(a + np.pi), cy - 0.85 * R * math.cos(a + np.pi))],
                fill=tuple(min(255, x + 30) for x in c[:3]) + (255,), width=4)

def rametto(cx, cy, cella, H, col, Lf, Wf, coppie=7, rami=2, forma="lancia", denti=0, apertura=0.75):
    """rametto con foglie opposte e qualche ramo laterale"""
    ox, oy = cella[0] * S + cx, cella[1] * S + cy
    def ramo(x, y, ang, L, n, liv):
        pts = [(x, y)]
        for i in range(1, 13):
            a = ang + 0.25 * math.sin(i * 0.7 + liv)
            pts.append((pts[-1][0] + math.sin(a) * L / 12, pts[-1][1] - math.cos(a) * L / 12))
        dr.line(pts, fill=(92, 78, 60, 255), width=max(2, 7 - 3 * liv))
        for i in range(n):
            q = pts[min(12, 2 + int(10 * i / n))]; s = 1 - 0.35 * i / n
            for sgn in (-1, 1):
                foglia(q[0], q[1], ang + sgn * (apertura + rg.normal(0, 0.12)), Lf * s * rg.uniform(0.85, 1.1), Wf * s, col, forma, denti)
        foglia(pts[-1][0], pts[-1][1], ang + rg.normal(0, 0.1), Lf * 0.8, Wf * 0.8, col, forma, denti)
        return pts
    pts = ramo(ox, oy, rg.normal(0, 0.12), H, coppie, 0)
    for k in range(rami):
        q = pts[3 + 3 * k]; sgn = 1 if k % 2 else -1
        ramo(q[0], q[1], sgn * rg.uniform(0.5, 0.8), H * 0.5, max(2, coppie // 2), 1)

def cella_bg(c, r, col):
    big.paste(col + (0,), (c * S, r * S, (c + 1) * S, (r + 1) * S))

# --- riga 0: ulivo (foglie strette, sopra verde scuro, sotto argento) ---
for c in range(4):
    cella_bg(c, 0, (96, 108, 80))
    for k in range(3 if c < 3 else 2):
        rametto(rg.uniform(170, 340), 505, (c, 0), rg.uniform(330, 460), (70, 86, 54), rg.uniform(75, 100), 11, coppie=8, rami=2, apertura=0.65)
        # qualche rametto mostra il rovescio argentato
        if k != 1: rametto(rg.uniform(150, 360), 505, (c, 0), rg.uniform(250, 380), (128, 138, 112), rg.uniform(70, 90), 10, coppie=6, rami=1, apertura=0.6)
    if c == 3:
        for _ in range(14):
            x, y = 3 * S + rg.uniform(110, 400), rg.uniform(120, 420)
            dr.ellipse([x - 9, y - 12, x + 9, y + 12], fill=tinta((48, 36, 52), 8))
            dr.ellipse([x - 3, y - 7, x + 1, y - 3], fill=(120, 110, 130, 255))
# --- riga 1: vite, vite, fico, uva ---
for c in (0, 1):
    cella_bg(c, 1, (100, 140, 60))
    for k in range(6):
        cx, cy = c * S + rg.uniform(130, 380), S + rg.uniform(120, 380)
        dr.line([(cx, cy), (cx + rg.normal(0, 40), cy + 90)], fill=(140, 70, 50, 255), width=5)
        palmata(cx, cy, rg.uniform(85, 120), (88, 138, 52) if c == 0 else (104, 150, 62), 5, 0.32, rg.normal(0, 0.4))
cella_bg(2, 1, (70, 108, 48))
for k in range(4):
    palmata(2 * S + rg.uniform(150, 360), S + rg.uniform(150, 360), rg.uniform(120, 160), (64, 104, 44), 5, 0.55, rg.normal(0, 0.5))
cella_bg(3, 1, (70, 40, 70))
dr.line([(3 * S + 256, S + 20), (3 * S + 256, S + 120)], fill=(90, 110, 50, 255), width=8)
for i in range(130):
    v = rg.random() ** 0.8; y = S + 90 + v * 380; w = (1 - v) * 150 + 25
    x = 3 * S + 256 + rg.uniform(-w, w); r = rg.uniform(17, 22)
    c0 = tinta((66, 30, 70), 10); dr.ellipse([x - r, y - r, x + r, y + r], fill=c0)
    dr.ellipse([x - r * 0.5, y - r * 0.6, x - r * 0.1, y - r * 0.2], fill=(150, 120, 160, 255))
# --- riga 2: mandorlo foglie, mandorlo fiori, melograno, geranio ---
cella_bg(0, 2, (100, 130, 66))
for k in range(3): rametto(rg.uniform(170, 340), 505, (0, 2), rg.uniform(330, 440), (96, 132, 62), 105, 17, coppie=6, rami=2, denti=14)
cella_bg(1, 2, (235, 215, 220))
for k in range(3):
    x0, y0 = S + rg.uniform(170, 340), 2 * S + 505
    pts = [(x0, y0)]
    for i in range(10): pts.append((pts[-1][0] + rg.normal(0, 14), pts[-1][1] - 44))
    dr.line(pts, fill=(70, 50, 45, 255), width=8)
    for q in pts[2:]:
        for _ in range(3):
            x, y = q[0] + rg.normal(0, 34), q[1] + rg.normal(0, 26)
            for p in range(5):
                a = p * 1.2566 + rg.normal(0, 0.1); px, py = x + 13 * math.cos(a), y + 13 * math.sin(a)
                dr.ellipse([px - 11, py - 11, px + 11, py + 11], fill=tinta((248, 232, 238), 6))
            dr.ellipse([x - 5, y - 5, x + 5, y + 5], fill=(214, 110, 140, 255))
cella_bg(2, 2, (80, 130, 52))
for k in range(4): rametto(rg.uniform(160, 350), 505, (2, 2), rg.uniform(300, 430), (72, 130, 46), 62, 14, coppie=9, rami=2, forma="ovale", apertura=0.9)
for _ in range(3):
    x, y = 2 * S + rg.uniform(140, 370), 2 * S + rg.uniform(140, 330)
    dr.ellipse([x - 30, y - 30, x + 30, y + 30], fill=(196, 58, 40, 255)); dr.polygon([(x - 10, y - 28), (x, y - 46), (x + 10, y - 28)], fill=(170, 50, 36, 255))
cella_bg(3, 2, (90, 120, 60))
for k in range(6):
    cx, cy = 3 * S + rg.uniform(130, 380), 2 * S + rg.uniform(250, 420)
    palmata(cx, cy, rg.uniform(60, 85), (74, 122, 52), 7, 0.12, 0)
    dr.ellipse([cx - 30, cy - 30, cx + 30, cy + 30], outline=(58, 84, 40, 255), width=7)
for k in range(4):
    cx, cy = 3 * S + rg.uniform(140, 370), 2 * S + rg.uniform(80, 220)
    dr.line([(cx, cy), (cx + rg.normal(0, 20), cy + 160)], fill=(80, 120, 50, 255), width=5)
    for _ in range(26):
        a, r = rg.uniform(0, 6.3), 46 * math.sqrt(rg.random()); x, y = cx + r * math.cos(a), cy + r * math.sin(a)
        dr.ellipse([x - 11, y - 11, x + 11, y + 11], fill=tinta((212, 34, 42), 10))
# --- riga 3: erba verde, erba secca, cicoria, lentisco ---
for c, cols in ((0, [(56, 90, 32), (68, 104, 38), (84, 114, 44)]), (1, [(146, 130, 86), (126, 112, 74), (160, 146, 100)])):
    cella_bg(c, 3, cols[0])
    for k in range(70):
        x0 = c * S + 256 + rg.normal(0, 55); y0 = 4 * S - 4; h = rg.uniform(230, 500); a = rg.normal(0, 0.28); b = rg.normal(0, 0.5)
        t = np.linspace(0, 1, 14); xs = x0 + np.sin(a) * h * t + b * 60 * t * t; ys = y0 - np.cos(a) * h * t
        w = 9 * (1 - t) + 1
        col = cols[k % 3]
        for i in range(13):
            cc = tuple(int(col[j] * (0.62 + 0.38 * t[i]) + (22 if c == 0 else 8) * t[i] ** 3) for j in range(3)) + (255,)
            dr.line([(xs[i], ys[i]), (xs[i + 1], ys[i + 1])], fill=cc, width=int(w[i]) + 1)
        if c == 1 and k % 6 == 0:
            dr.ellipse([xs[-1] - 6, ys[-1] - 18, xs[-1] + 6, ys[-1] + 4], fill=(205, 186, 130, 255))
cella_bg(2, 3, (70, 120, 50))
foglia(2 * S + 256, 4 * S - 6, 0.0, 490, 120, (66, 122, 48), "cicoria", 0, (206, 214, 176, 255))
cella_bg(3, 3, (60, 90, 44))
for k in range(4): rametto(rg.uniform(160, 350), 505, (3, 3), rg.uniform(300, 430), (54, 84, 40), 42, 15, coppie=10, rami=3, forma="ovale", apertura=1.1)

# rimpicciolisco e riempio il colore sotto la trasparenza con quello medio delle foglie vicine
im = big.resize((1024, 1024), Image.LANCZOS)
a = np.asarray(im).astype(float) / 255
rgb, al = a[..., :3], a[..., 3]
pre = rgb * al[..., None]
num = np.stack([np.asarray(Image.fromarray((pre[..., i] * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(10))) for i in range(3)], -1) / 255
den = np.asarray(Image.fromarray((al * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(10))) / 255
fond = num / np.maximum(den[..., None], 1e-3)
rgb = np.where(al[..., None] > 0.02, rgb / np.maximum(al[..., None], 1e-3) * (al[..., None] > 0.02), fond)
salva_rgba(os.path.join(out, "foglie.webp"), np.clip(rgb, 0, 1), al, q=88)

# --- corteccia d'ulivo: placche allungate, fessure profonde, licheni ---
n = 512
d1, d2, idc = voronoi(21, 9, n, 1.0)
u = (np.arange(n) * 3) % n                                   # placche strette e lunghe: la tessera si ripete 3 volte in largo
pl = sl(d2 - d1, 0.0, 0.3)[:, u] ** 0.55
f = fbm(22, 2.2, 2, n); f2 = fbm(23, 1.6, 6, n)
h = 0.75 * pl + 0.12 * f + 0.05 * f2
tono = (np.random.default_rng(24).uniform(-1, 1, 81)[idc])[:, u]
lich = sl(fbm(25, 2.4, 3, n), 0.9, 1.6) * pl
c = colore((0.40, 0.37, 0.33), ((0.20, 0.16, 0.13), 1 - pl), ((0.52, 0.50, 0.45), sl(tono, 0.2, 1) * pl * 0.6),
           ((0.58, 0.60, 0.48), lich * 0.7), n=n)
c *= (0.92 + 0.08 * f2)[..., None]
Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(os.path.join(out, "corteccia.webp"), quality=82, method=6)
salva_normali(os.path.join(out, "corteccia-n.webp"), normali(h, 6.0))

# --- pala di fico d'India: verde con areole in file diagonali, spine e qualche macchia ---
n = 256
uu, vv = np.meshgrid((np.arange(n) + 0.5) / n, (np.arange(n) + 0.5) / n)
g = fbm(31, 2.4, 1, n)
h = np.zeros((n, n)); m = np.zeros((n, n))
for i in range(12):
    for j in range(8):
        cx = (i + 0.5 * (j % 2)) / 12; cz = (j + 0.5) / 8
        dx = (uu - cx + 0.5) % 1 - 0.5; dz = (vv - cz + 0.5) % 1 - 0.5
        d = np.hypot(dx * 12 * 1.0, dz * 8 * 1.6)
        h = np.maximum(h, np.clip(1 - d / 0.22, 0, 1)); m = np.maximum(m, (d < 0.13).astype(float))
c = colore((0.36, 0.52, 0.25), ((0.46, 0.60, 0.30), sl(g, 0, 2) * 0.6), ((0.55, 0.52, 0.36), sl(g, 1.4, 2.6) * 0.5),
           ((0.82, 0.78, 0.62), m), n=n)
Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(os.path.join(out, "pala.webp"), quality=84, method=6)
salva_normali(os.path.join(out, "pala-n.webp"), normali(0.6 * h + 0.05 * g, 5.0))
print("tessiture delle piante scritte in", out)
