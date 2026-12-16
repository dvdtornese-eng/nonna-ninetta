"""Controllo degli appoggi e delle compenetrazioni nella scena degli interni (D-93).

  /home/claude/bvenv/bin/python3 controllo_appoggi.py -- interni.blend

Legge il blend salvato da interni.py (LAV/interni.blend) e, per ogni oggetto di primo livello (mobili, oggetti,
rame, piatti, la «casa» intera), dice:
- SOSPESO: nessuna superficie entro 1,2 cm sotto i suoi punti più bassi (raggio verso il basso, contro tutti gli altri);
- SOTTO: la base è sotto il pavimento (z < 0);
- compenetrazione: coppie di oggetti con triangoli che si intersecano, e quanti vertici di uno stanno dentro l'altro.

Limiti: la «casa» è un oggetto solo e i suoi pezzi non si vedono separati (i tratti di muro e di volta non
condividono vertici): gli oggetti dentro la casa, come i vasi su una mensola procedurale, si controllano con le foto.
Sospesi di proposito (appesi, finestre di cielo, pannelli di luce, pentola del fuoco sul treppiede) vanno letti a mano.
"""
import bpy, sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree

SALTA = ("ST_", "CAM_", "L_", "TOCCO_")
SOGLIA_APPOGGIO = 0.012     # m: sotto questa distanza una superficie regge l'oggetto


def gruppi():
    """un gruppo per oggetto di primo livello: vertici nel mondo, triangoli e BVH"""
    G = {}
    for o in bpy.data.objects:
        if o.parent is not None or o.name.startswith(SALTA):
            continue
        ms = [c for c in [o] + list(o.children_recursive) if c.type == 'MESH' and c.data and len(c.data.polygons)]
        if not ms:
            continue
        verts, polys = [], []
        for m in ms:
            off = len(verts); mw = m.matrix_world
            verts += [mw @ v.co for v in m.data.vertices]
            polys += [tuple(off + i for i in p.vertices) for p in m.data.polygons]
        G[o.name] = dict(v=verts, bvh=BVHTree.FromPolygons(verts, polys),
                         mn=Vector(map(min, *verts)), mx=Vector(map(max, *verts)))
    return G


def contatti(g):
    """i punti più bassi dell'oggetto, a campione (al massimo 80)"""
    zmin = g["mn"].z
    pts = [p for p in g["v"] if p.z < zmin + 0.01]
    return pts[::max(1, len(pts) // 80)]


def appoggio(nome, G):
    """distanza minima sotto i punti di contatto verso un'altra superficie (None se non c'è)"""
    g = G[nome]; migliore = None
    for p in contatti(g):
        for altro, h in G.items():
            if altro == nome:
                continue
            if not (h["mn"].x - 0.05 <= p.x <= h["mx"].x + 0.05 and h["mn"].y - 0.05 <= p.y <= h["mx"].y + 0.05):
                continue
            hit = h["bvh"].ray_cast(p + Vector((0, 0, 1e-4)), Vector((0, 0, -1)), 6.0)
            if hit[0] is None:
                continue
            d = (p.z + 1e-4) - hit[0].z
            if d < -1e-4:            # il raggio parte dentro h: lo dice la compenetrazione
                continue
            if migliore is None or d < migliore[0]:
                migliore = (d, altro)
    return migliore


def dentro(p, bvh):
    """vero se il punto sta dentro il solido (parità dei raggi verso l'alto)"""
    n = 0; o = p + Vector((0, 0, 1e-5)); d = Vector((0, 0, 1))
    for _ in range(300):
        hit = bvh.ray_cast(o, d, 20.0)
        if hit[0] is None:
            break
        n += 1; o = hit[0] + d * 1e-5
    return n % 2 == 1


def main():
    file_blend = sys.argv[sys.argv.index("--") + 1]
    bpy.ops.wm.open_mainfile(filepath=file_blend)
    G = gruppi()
    print(f"oggetti controllati: {len(G)}")

    print("\n== appoggio")
    for nome in sorted(G):
        zmin = G[nome]["mn"].z
        m = appoggio(nome, G)
        if zmin < -0.005:
            print(f"  SOTTO    {nome:34s} base z={zmin:.3f}")
        elif zmin > 0.012 and (m is None or m[0] > SOGLIA_APPOGGIO):
            where = "nessun appoggio" if m is None else f"il più vicino è {m[1]} a {m[0]*100:.1f} cm"
            print(f"  SOSPESO  {nome:34s} base z={zmin:.3f}  {where}")

    print("\n== compenetrazione (triangoli che si intersecano; vertici campione dentro l'altro)")
    nomi = sorted(G)
    for i, a in enumerate(nomi):
        for b in nomi[i + 1:]:
            A, B = G[a], G[b]
            if not (A["mn"].x <= B["mx"].x and B["mn"].x <= A["mx"].x and A["mn"].y <= B["mx"].y
                    and B["mn"].y <= A["mx"].y and A["mn"].z <= B["mx"].z and B["mn"].z <= A["mx"].z):
                continue
            tri = A["bvh"].overlap(B["bvh"])
            if not tri:
                continue
            sa = A["v"][::max(1, len(A["v"]) // 150)]; sb = B["v"][::max(1, len(B["v"]) // 150)]
            ina = sum(1 for p in sa if B["mn"].x <= p.x <= B["mx"].x and B["mn"].y <= p.y <= B["mx"].y
                      and B["mn"].z <= p.z <= B["mx"].z and dentro(p, B["bvh"]))
            inb = sum(1 for p in sb if A["mn"].x <= p.x <= A["mx"].x and A["mn"].y <= p.y <= A["mx"].y
                      and A["mn"].z <= p.z <= A["mx"].z and dentro(p, A["bvh"]))
            print(f"  {a:30s} x {b:30s} triangoli {len(tri):5d}  vertici di {a} dentro {b}: {ina}/{len(sa)}"
                  f"  viceversa: {inb}/{len(sb)}")


main()
