#!/usr/bin/env python3
"""Gli olivi del Salento: tronco corto, grosso e attorcigliato a più corde, con solchi; chioma piena di rametti a
foglie strette (atlante foglie.webp). Scrive modelli/vegetazione-ulivi.glb e cuoce gli impostori in mondo/verde/imp/.

Da godot/:  /percorso/python-con-bpy materiali/vegetazione/olivi.py
"""
import math, os, sys
import numpy as np
import bpy

QUI = os.path.dirname(os.path.abspath(__file__))
GODOT = os.path.dirname(os.path.dirname(QUI))
sys.path.insert(0, os.path.join(GODOT, "..", "app-sorgenti", "nonna-ninetta-3d"))
import impostori

TRIANGOLI_TRONCO = 2200
CARTE = 640


def curva(punti, n):
    """spline di Catmull-Rom per i punti dati, n campioni"""
    P = np.array([punti[0]] + list(punti) + [punti[-1]], float)
    fuori = []
    for k in range(n):
        t = k / (n - 1) * (len(punti) - 1)
        i = min(int(t), len(punti) - 2)
        u = t - i
        a, b, c, d = P[i], P[i + 1], P[i + 2], P[i + 3]
        fuori.append(0.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - 3 * c + d - a) * u ** 3))
    return np.array(fuori)


class Maglia:
    def __init__(self):
        self.V, self.F, self.UV = [], [], []

    def tubo(self, asse, raggi, lati, seme, solchi=0.22, torci=1.6):
        """tubo a sezione irregolare: coste che salgono a spirale, nodi qua e là"""
        r = np.random.default_rng(seme)
        fase = r.uniform(0, 6.3, 4)
        base = len(self.V)
        lungo = 0.0
        lati_u = None
        for k, p in enumerate(asse):
            if k:
                lungo += np.linalg.norm(p - asse[k - 1])
            t = asse[min(k + 1, len(asse) - 1)] - asse[max(k - 1, 0)]
            t /= np.linalg.norm(t)
            if lati_u is None:
                lati_u = np.cross(t, [1.0, 0.0, 0.0])
            lati_u -= t * np.dot(lati_u, t)
            lati_u /= np.linalg.norm(lati_u)
            w = np.cross(t, lati_u)
            for i in range(lati + 1):
                a = 2 * math.pi * (i % lati) / lati
                g = a + lungo * torci
                k_r = 1 + solchi * math.sin(3 * g + fase[0]) + solchi * 0.6 * math.sin(5 * g - lungo * 4 + fase[1])
                k_r *= 1 + 0.18 * max(0.0, math.sin(lungo * 7 + fase[2] + math.sin(a + fase[3]) * 2)) ** 3
                self.V.append(p + (lati_u * math.cos(a) + w * math.sin(a)) * raggi[k] * k_r)
                giri = max(1, round(raggi[0] * 2 * math.pi / 0.7))
                self.UV.append((i / lati * giri, lungo / 0.7))
        for k in range(len(asse) - 1):
            for i in range(lati):
                a = base + k * (lati + 1) + i
                b = a + lati + 1
                self.F.append((a, a + 1, b + 1, b))


def albero(seme):
    r = np.random.default_rng(seme)
    legno = Maglia()
    punte = []
    giro0 = r.uniform(0, 6.3)
    # il ceppo: tre corde intrecciate, larghe al piede, che salgono storte e si aprono nelle branche
    for s in range(3):
        a = giro0 + s * 2.094 + r.uniform(-0.3, 0.3)
        d = lambda q, rr: np.array([math.cos(q) * rr, math.sin(q) * rr, 0.0])
        alto = r.uniform(1.05, 1.45)
        apre = r.uniform(0.6, 0.95)
        punti = [d(a, 0.46) + [0, 0, -0.12], d(a + 0.35, 0.2) + [0, 0, 0.3], d(a + 1.1, 0.17) + [0, 0, 0.75],
                 d(a + 1.5, 0.3) + [0, 0, alto], d(a + 1.55, apre) + [0, 0, alto + 0.55]]
        asse = curva(punti, 13)
        raggi = np.interp(np.linspace(0, 1, len(asse)), [0, 0.15, 0.5, 1], [0.3, 0.2, 0.17, 0.11])
        legno.tubo(asse, raggi, 12, seme * 10 + s, 0.24, 2.2)
        cima = asse[-1]
        # due branche per corda, che si dividono ancora
        for b in range(2):
            v = a + 1.55 + r.uniform(0.2, 0.9) * (1 if b else -1)
            fine = cima + d(v, r.uniform(0.7, 1.35)) + [0, 0, r.uniform(0.5, 1.25) if b else r.uniform(0.15, 0.7)]
            mezzo = (cima + fine) / 2 + r.normal(0, 0.16, 3)
            ramo = curva([cima - [0, 0, 0.08], mezzo, fine], 6)
            legno.tubo(ramo, np.linspace(0.1, 0.035, 6), 6, seme * 100 + s * 2 + b, 0.18, 2.0)
            punte += [fine, ramo[3]]
            for _ in range(2):
                q = ramo[int(r.integers(2, 6))]
                p = q + d(v + r.normal(0, 1.1), r.uniform(0.3, 0.75)) + [0, 0, r.uniform(-0.1, 0.65)]
                legno.tubo(curva([q, (q + p) / 2 + r.normal(0, 0.1, 3), p], 4), np.linspace(0.04, 0.012, 4), 3, seme + b, 0.1, 1.0)
                punte.append(p)
    punte.append(np.mean(punte, 0) + [0, 0, 0.55])
    punte = np.array(punte)
    centro = punte.mean(0) - [0, 0, 0.35]
    # la chioma: carte attorno alle punte, col picciolo verso il ramo e la punta in fuori
    V, F, UV, NN, COL = [], [], [], [], []
    lontane = np.linalg.norm(punte - centro, axis=1).max() + 0.4
    for c in range(CARTE):
        q = punte[c % len(punte)]
        scarto = r.normal(0, 1, 3)
        scarto /= np.linalg.norm(scarto)
        p = q + scarto * r.uniform(0.05, 0.5) * [1, 1, 0.7]
        su = (p - q) * 1.6 + (p - centro) * 0.35 + r.normal(0, 0.22, 3) + [0, 0, 0.12]
        su /= np.linalg.norm(su)
        lato = np.cross(su, r.normal(0, 1, 3))
        lato /= np.linalg.norm(lato)
        L = r.uniform(0.4, 0.56)
        a, b = lato * L * 0.5, su * L * 0.5
        rad = p - centro
        rad /= np.linalg.norm(rad) + 1e-9
        n0 = np.cross(a, b)
        n0 /= np.linalg.norm(n0) + 1e-9
        if np.dot(n0, rad) < 0:
            n0 = -n0
        nn = rad * 0.7 + n0 * 0.3 + [0, 0, 0.15]
        nn /= np.linalg.norm(nn)
        cella = int(r.choice([0, 1, 2, 3], p=[0.32, 0.3, 0.3, 0.08]))
        u0, u1 = cella / 4, cella / 4 + 0.25
        i = len(V)
        angoli = [p - a - b, p + a - b, p + a + b, p - a + b]
        V += angoli
        F.append((i, i + 1, i + 2, i + 3))
        UV += [(u0, 0.75), (u1, 0.75), (u1, 1.0), (u0, 1.0)]
        NN += [nn] * 4
        for x in angoli:
            fuori = min(1.0, np.linalg.norm(x - centro) / lontane)
            t = max(0.0, min(1.0, (fuori - 0.2) / 0.65))
            luce = (0.58 + 0.42 * t * t * (3 - 2 * t)) * (0.86 + 0.14 * max(0.0, min(1.0, 0.5 + (x[2] - centro[2]) / lontane)))
            COL.append((luce, luce, luce, 1.0))
    return legno, (V, F, UV, NN, COL)


def materiale(nome, immagine, alfa):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(os.path.join(QUI, immagine))
    b = nt.nodes["Principled BSDF"]
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    if alfa:
        nt.links.new(t.outputs["Alpha"], b.inputs["Alpha"])
    return m


def oggetto(nome, V, F, UV, mat):
    me = bpy.data.meshes.new(nome)
    me.from_pydata([tuple(v) for v in V], [], F)
    me.update()
    lay = me.uv_layers.new(name="UVMap")
    lay.data.foreach_set("uv", np.array([UV[i] for f in F for i in f], float).ravel())
    me.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    foglie = materiale("foglie", "foglie.webp", True)
    corteccia = materiale("corteccia", "corteccia_ulivo.webp", False)
    piante = []
    for n in range(3):
        legno, (V, F, UV, NN, COL) = albero(41 + n * 7)
        tr = oggetto("ulivo%d_tronco" % n, legno.V, legno.F, [(u, v) for u, v in legno.UV], corteccia)
        tri = sum(len(p.vertices) - 2 for p in tr.data.polygons)
        if tri > TRIANGOLI_TRONCO:
            mod = tr.modifiers.new("riduci", "DECIMATE")
            mod.ratio = TRIANGOLI_TRONCO / tri
            bpy.context.view_layer.objects.active = tr
            bpy.ops.object.modifier_apply(modifier=mod.name)
        fo = oggetto("ulivo%d_foglie" % n, V, F, UV, foglie)
        fo.data.normals_split_custom_set([tuple(NN[l.vertex_index]) for l in fo.data.loops])
        ca = fo.data.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
        ca.data.foreach_set("color", np.array([COL[l.vertex_index] for l in fo.data.loops]).ravel())
        piante.append((tr, fo))
        print("ulivo", n, "tronco", sum(len(p.vertices) - 2 for p in tr.data.polygons), "foglie", len(F) * 2)
    bpy.ops.export_scene.gltf(filepath=os.path.join(GODOT, "modelli", "vegetazione-ulivi.glb"), export_format="GLB",
                              export_image_format="NONE", export_materials="EXPORT", export_normals=True,
                              export_tangents=True, export_yup=True)
    if "--senza-impostori" in sys.argv:
        return
    imp = os.path.join(GODOT, "mondo", "verde", "imp")
    for n, (tr, fo) in enumerate(piante):
        nome = "ulivo%d" % n
        impostori.cuoci(nome, [tr, fo], imp, N=8, px=128, px_n=64, leggera=True)
        # la qualità leggera usa viste da 96 px
        from PIL import Image
        Image.open(os.path.join(imp, nome + "-imp.webp")).resize((768, 768), Image.LANCZOS).save(
            os.path.join(imp, nome + "-imp-leggera.webp"), quality=76, alpha_quality=85, method=6, exact=True)
        os.remove(os.path.join(imp, nome + "-imp-l.webp"))


main()
