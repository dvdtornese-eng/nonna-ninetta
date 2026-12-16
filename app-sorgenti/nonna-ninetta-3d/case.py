"""9 · Le case della masseria rimodellate pulite sulle forme del modello Meshy di Davide.

  run.sh case.py <cartella di lavoro> <cartella dei modelli del gioco> [px della tessitura, 4096]

La maglia Meshy delle case (4600 triangoli per 70 × 95 m) da vicino era fusa: muri storti, spigoli strappati, buchi.
Qui la rifaccio con le stesse misure, rilevate dal modello Meshy (rilievo dall'alto ogni 10 cm e prospetti dei sei
lati, vedi LEGGIMI): le tre ali a U con i terrazzi e i parapetti, le due torri sul tetto, il contrafforte a scarpa a
nord, il portale del cortile con i pilastri, l'arco e il fastigio, i muri bassi del cortile, i comignoli; porte e
finestre dove le aveva Meshy, con le cornici di pietra leccese, i davanzali e le persiane.

Colori e grana sono shader di Blender (rumore, mattoni per le chianche dei terrazzi), cotti in una sola tessitura
insieme all'ombra di contatto (occlusione ambientale): nel gioco resta un materiale solo, come prima, e la grana
dell'intonaco di mondo.js ci si stende sopra. Scrive masseria-edifici.glb (tessitura piena) e
masseria-edifici-leggera.glb (metà), e in LAV case.blend per controllo.
"""
import bpy, bmesh, os, sys, math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import *

a = argomenti(); lav, dest = a[:2]; PX = int(a[2]) if len(a) > 2 else 4096
pulisci()
PIEDE = -1.3                       # i muri partono sotto terra: il terreno qui va da -0,8 a +0,45

# ------------------------------------------------------------------ materiali (solo per la cottura)
def nodo(nt, tipo, **kw):
    n = nt.nodes.new(tipo)
    for k, v in kw.items():
        if k in n.inputs: n.inputs[k].default_value = v
        else: setattr(n, k, v)
    return n

def mat_rumore(nome, c1, c2, scala=3.0, stira=(1, 1, 1), dettaglio=6, ruvido=0.9, strisce=None):
    """colore fra c1 e c2 secondo un rumore in coordinate dell'oggetto (stirato: venature, colature)"""
    m = bpy.data.materials.new(nome); m.use_nodes = True; nt = m.node_tree; lk = nt.links
    bsdf = nt.nodes["Principled BSDF"]; bsdf.inputs["Roughness"].default_value = ruvido
    tc = nodo(nt, "ShaderNodeTexCoord"); mp = nodo(nt, "ShaderNodeMapping"); mp.inputs["Scale"].default_value = stira
    lk.new(tc.outputs["Object"], mp.inputs["Vector"])
    nz = nodo(nt, "ShaderNodeTexNoise", Scale=scala, Detail=dettaglio, Roughness=0.62)
    lk.new(mp.outputs["Vector"], nz.inputs["Vector"])
    cr = nodo(nt, "ShaderNodeValToRGB"); cr.color_ramp.elements[0].color = (*c1, 1); cr.color_ramp.elements[1].color = (*c2, 1)
    cr.color_ramp.elements[0].position = 0.3; cr.color_ramp.elements[1].position = 0.72
    lk.new(nz.outputs["Fac"], cr.inputs["Fac"])
    uscita = cr.outputs["Color"]
    if strisce:    # colature verticali sotto i parapetti e i davanzali: rumore molto stirato in verticale
        cs, quanto = strisce
        mp2 = nodo(nt, "ShaderNodeMapping"); mp2.inputs["Scale"].default_value = (2.2, 2.2, 0.12)
        lk.new(tc.outputs["Object"], mp2.inputs["Vector"])
        n2 = nodo(nt, "ShaderNodeTexNoise", Scale=4.0, Detail=3, Roughness=0.5); lk.new(mp2.outputs["Vector"], n2.inputs["Vector"])
        r2 = nodo(nt, "ShaderNodeMapRange", **{"From Min": 0.52, "From Max": 0.78, "To Min": 0.0, "To Max": quanto})
        lk.new(n2.outputs["Fac"], r2.inputs["Value"])
        mx = nodo(nt, "ShaderNodeMix", data_type="RGBA"); mx.inputs[7].default_value = (*cs, 1)
        lk.new(r2.outputs["Result"], mx.inputs[0]); lk.new(uscita, mx.inputs[6]); uscita = mx.outputs[2]
    lk.new(uscita, bsdf.inputs["Base Color"])
    return m

def mat_chianche(nome):
    """lastrico dei terrazzi: lastre di pietra chiara a corsi sfalsati (Brick Texture), fughe grigie"""
    m = bpy.data.materials.new(nome); m.use_nodes = True; nt = m.node_tree; lk = nt.links
    bsdf = nt.nodes["Principled BSDF"]; bsdf.inputs["Roughness"].default_value = 0.85
    tc = nodo(nt, "ShaderNodeTexCoord")
    nz = nodo(nt, "ShaderNodeTexNoise", Scale=2.5, Detail=5); lk.new(tc.outputs["Object"], nz.inputs["Vector"])
    c1 = nodo(nt, "ShaderNodeValToRGB"); c1.color_ramp.elements[0].color = (0.70, 0.66, 0.58, 1); c1.color_ramp.elements[1].color = (0.84, 0.80, 0.71, 1)
    lk.new(nz.outputs["Fac"], c1.inputs["Fac"])
    br = nodo(nt, "ShaderNodeTexBrick", offset=0.5, squash=1.0, squash_frequency=1)
    br.inputs["Scale"].default_value = 1.6; br.inputs["Mortar Size"].default_value = 0.012; br.inputs["Brick Width"].default_value = 0.62
    br.inputs["Row Height"].default_value = 0.31; br.inputs["Bias"].default_value = 0.0
    br.inputs["Mortar"].default_value = (0.50, 0.48, 0.44, 1)
    lk.new(tc.outputs["Object"], br.inputs["Vector"]); lk.new(c1.outputs["Color"], br.inputs["Color1"])
    c2 = nodo(nt, "ShaderNodeMix", data_type="RGBA"); c2.inputs[0].default_value = 0.12; c2.inputs[7].default_value = (0.6, 0.57, 0.5, 1)
    lk.new(c1.outputs["Color"], c2.inputs[6]); lk.new(c2.outputs[2], br.inputs["Color2"])
    lk.new(br.outputs["Color"], bsdf.inputs["Base Color"])
    return m

def mat_calce():
    """la calce dei muri (E2, D-64): sopra il rumore e le colature di mat_rumore, in coordinate dell'oggetto (Z = altezza
    dal suolo delle soglie): lo zoccolo sporco alla base (40-80 cm, bordo irregolare), l'umido che sale a chiazze fino a
    ~1,2 m, qualche scrostatura dove la calce è caduta e si vede la pietra, e crepe sottili, rade."""
    m = mat_rumore("calce", (0.88, 0.845, 0.77), (0.965, 0.945, 0.895), scala=1.4, strisce=((0.74, 0.70, 0.62), 0.55))
    nt = m.node_tree; lk = nt.links; bsdf = nt.nodes["Principled BSDF"]
    uscita = bsdf.inputs["Base Color"].links[0].from_socket
    tc = [n for n in nt.nodes if n.type == "TEX_COORD"][0]
    sx = nodo(nt, "ShaderNodeSeparateXYZ"); lk.new(tc.outputs["Object"], sx.inputs[0])
    def rumore(scala, dett=4):
        n = nodo(nt, "ShaderNodeTexNoise", Scale=scala, Detail=dett, Roughness=0.6); lk.new(tc.outputs["Object"], n.inputs["Vector"]); return n.outputs["Fac"]
    def quota(fac, quanto):          # Z spostata dal rumore: il bordo non è una riga dritta
        q = nodo(nt, "ShaderNodeMath", operation="MULTIPLY_ADD"); lk.new(fac, q.inputs[0]); q.inputs[1].default_value = quanto
        lk.new(sx.outputs["Z"], q.inputs[2]); return q.outputs[0]
    def soglia(v, da, a, alto=1.0):
        r = nodo(nt, "ShaderNodeMapRange", **{"From Min": da, "From Max": a, "To Min": 0.0, "To Max": alto}); r.clamp = True
        lk.new(v, r.inputs["Value"]); return r.outputs["Result"]
    def per(x, y):
        k = nodo(nt, "ShaderNodeMath", operation="MULTIPLY"); lk.new(x, k.inputs[0]); lk.new(y, k.inputs[1]); return k.outputs[0]
    def mescola(f, a, colore):
        mx = nodo(nt, "ShaderNodeMix", data_type="RGBA"); mx.inputs[7].default_value = (*colore, 1)
        lk.new(f, mx.inputs[0]); lk.new(a, mx.inputs[6]); return mx.outputs[2]
    # umido che sale: chiazze sopra lo zoccolo, fino a ~1,2 m
    um = per(soglia(quota(rumore(0.9, 5), 0.9), 1.9, 0.8, 0.75), soglia(rumore(2.6, 6), 0.36, 0.6))
    uscita = mescola(um, uscita, (0.64, 0.60, 0.52))
    # macchie larghe e tenui: nessun tratto di muro di 2 × 2 m resta tutto uguale
    ml = soglia(rumore(0.45, 3), 0.44, 0.68, 0.6)
    uscita = mescola(ml, uscita, (0.78, 0.75, 0.68))
    # zoccolo sporco di terra e schizzi
    zo = soglia(quota(rumore(1.8, 6), 0.35), 0.8, 0.55, 0.92)
    uscita = mescola(zo, uscita, (0.54, 0.49, 0.41))
    # scrostature: la calce caduta lascia vedere la pietra (rade)
    sc = soglia(rumore(2.2, 8), 0.635, 0.665, 0.9)
    uscita = mescola(sc, uscita, (0.69, 0.59, 0.45))
    # crepe sottili: bordi delle celle di Voronoi, solo dove un rumore largo le lascia
    vo = nodo(nt, "ShaderNodeTexVoronoi", feature="DISTANCE_TO_EDGE"); vo.inputs["Scale"].default_value = 1.3
    lk.new(tc.outputs["Object"], vo.inputs["Vector"])
    cr = per(soglia(vo.outputs["Distance"], 0.03, 0.0, 0.75), soglia(rumore(0.7, 2), 0.6, 0.66))
    uscita = mescola(cr, uscita, (0.46, 0.43, 0.39))
    lk.new(uscita, bsdf.inputs["Base Color"])
    return m

M = {
    "calce": mat_calce(),
    "pietra": mat_rumore("pietra", (0.74, 0.62, 0.45), (0.86, 0.77, 0.60), scala=6.0, dettaglio=8),
    "persiana": mat_rumore("persiana", (0.11, 0.23, 0.17), (0.20, 0.36, 0.27), scala=9.0, stira=(1, 1, 0.08)),
    "porta": mat_rumore("porta", (0.22, 0.13, 0.07), (0.36, 0.23, 0.13), scala=12.0, stira=(1, 1, 0.06)),
    "vetro": mat_rumore("vetro", (0.04, 0.05, 0.06), (0.10, 0.12, 0.13), scala=2.0, ruvido=0.3),
    "buio": mat_rumore("buio", (0.13, 0.11, 0.09), (0.22, 0.19, 0.16), scala=2.0),
    "terrazzo": mat_chianche("terrazzo"),
}
ORDINE = list(M)

# ------------------------------------------------------------------ costruzione (coordinate del gioco: Y in alto)
pezzi = []          # (vertici [(x,y,z) gioco], facce [(i...)], materiali per faccia)
tagli = {}          # nome dell'ala -> lista di prismi da scavare

def B(p): return (p[0], -p[2], p[1])

def scatola(x0, x1, y0, y1, z0, z1, mat="calce", sopra=None, sotto=False):
    """parallelepipedo; sopra = materiale della faccia in alto; la faccia sotto si toglie (sta sotto terra)"""
    v = [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1), (x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)]
    f = [(4, 7, 6, 5), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    mm = [sopra or mat, mat, mat, mat, mat]
    if sotto: f.append((0, 3, 2, 1)); mm.append(mat)
    pezzi.append((v, f, mm))

def facciata(asse, c, verso):
    """da coordinate di facciata (u lungo il muro, y, n fuori dal muro) al gioco"""
    if asse == "z": return lambda u, y, n: (u, y, c + verso * n)
    return lambda u, y, n: (c + verso * n, y, u)

def prisma(profilo, f, n0, n1, mat="calce", chiudi=True):
    """profilo [(u, y)] in senso antiorario visto da fuori, estruso da n0 a n1 lungo la normale della facciata"""
    k = len(profilo)
    v = [f(u, y, n1) for u, y in profilo] + [f(u, y, n0) for u, y in profilo]
    # verso delle facce: lo sistema bmesh (recalc normals) dopo
    fc = [tuple(range(k)), tuple(range(2 * k - 1, k - 1, -1))] if chiudi else []
    fc += [(i, (i + 1) % k, k + (i + 1) % k, k + i) for i in range(k)]
    pezzi.append((v, fc, [mat] * len(fc)))

def arco_profilo(u0, u1, ys, freccia, passi=20, basso=PIEDE - 0.5):
    """vano con arco ribassato (o a tutto sesto se freccia = mezza luce): rettangolo fino all'imposta, poi l'arco"""
    s = (u1 - u0) / 2; R = (s * s + freccia * freccia) / (2 * freccia); cu = (u0 + u1) / 2; cy = ys + freccia - R
    a0 = math.asin(min(1, s / R))
    arco = [(cu + R * math.sin(t), cy + R * math.cos(t)) for t in np.linspace(a0, -a0, passi)]
    return [(u0, basso), (u1, basso)] + arco + [(u0, basso)][:0]

def anello_arco(f, u0, u1, ys, freccia, spessore, n0, n1, mat="pietra", passi=20):
    """la ghiera di pietra intorno a un arco: una fascia curva che sporge dal muro"""
    s = (u1 - u0) / 2; R = (s * s + freccia * freccia) / (2 * freccia); cu = (u0 + u1) / 2; cy = ys + freccia - R
    a0 = math.asin(min(1, s / R)); T = np.linspace(-a0, a0, passi)
    dentro = [(cu + R * math.sin(t), cy + R * math.cos(t)) for t in T]
    fuori = [(cu + (R + spessore) * math.sin(t), cy + (R + spessore) * math.cos(t)) for t in T]
    for i in range(passi - 1):
        prisma([dentro[i], dentro[i + 1], fuori[i + 1], fuori[i]], f, n0, n1, mat)

def ala(nome, x0, x1, z0, z1, tetto, parapetto, lati, spessore=0.32, base=PIEDE):
    """un corpo di fabbrica: muri fino al terrazzo (lastrico), cornice di pietra, parapetto con la copertina.
    lati: per ogni lato (N, S, O, E) gli intervalli dove sta il parapetto"""
    scatola(x0, x1, base, tetto, z0, z1, "calce", sopra="terrazzo", sotto=True); tagli.setdefault(nome, [])
    p = tetto + parapetto; e = spessore
    # cornice: fascia di pietra sporgente sotto il terrazzo, tutto intorno
    # (i pezzi non si sovrappongono negli angoli: due facce sullo stesso piano tremolano e nella cottura vengono nere)
    for (ax0, ax1, az0, az1) in [(x0 - .09, x1 + .09, z0 - .09, z0 + .2), (x0 - .09, x1 + .09, z1 - .2, z1 + .09),
                                 (x0 - .09, x0 + .2, z0 + .2, z1 - .2), (x1 - .2, x1 + .09, z0 + .2, z1 - .2)]:
        scatola(ax0, ax1, tetto - .42, tetto - .12, az0, az1, "pietra")
    for lato, intervalli in lati.items():
        for (t0, t1) in intervalli:
            if lato in "OE": t0, t1 = max(t0, z0 + e), min(t1, z1 - e)       # i lati corti stanno fra quelli lunghi
            if lato == "N": box = (t0, t1, z0, z0 + e)
            elif lato == "S": box = (t0, t1, z1 - e, z1)
            elif lato == "O": box = (x0, x0 + e, t0, t1)
            else: box = (x1 - e, x1, t0, t1)
            scatola(box[0], box[1], tetto - .01, p, box[2], box[3], "calce")
            # copertina di pietra sul parapetto, un filo più larga
            if lato in "NS": scatola(box[0] - .04, box[1] + .04, p, p + .07, box[2] - .04, box[3] + .04, "pietra")
            else: scatola(box[0] - .04, box[1] + .04, p, p + .07, box[2] + .04, box[3] - .04, "pietra")
            # doccioni: i gocciolatoi di pietra che buttano l'acqua del terrazzo fuori dal muro, ogni 7 m circa
            # [DA VERIFICARE con Davide: Meshy non li mostra, scelti a occhio]
            L = (t1 - t0); k = max(1, int(L / 7))
            for i in range(k):
                t = t0 + (i + .5) * L / k
                if lato == "N": scatola(t - .09, t + .09, tetto + .02, tetto + .2, z0 - .45, z0 + .05, "pietra")
                elif lato == "S": scatola(t - .09, t + .09, tetto + .02, tetto + .2, z1 - .05, z1 + .45, "pietra")
                elif lato == "O": scatola(x0 - .45, x0 + .05, tetto + .02, tetto + .2, t - .09, t + .09, "pietra")
                else: scatola(x1 - .05, x1 + .45, tetto + .02, tetto + .2, t - .09, t + .09, "pietra")

def apertura(nome, asse, c, verso, u, w, y0, h, tipo="finestra", fondo=0.32, arco=None):
    """porta o finestra in una facciata: vano scavato, cornice di pietra, davanzale, persiane o porta di legno"""
    f = facciata(asse, c, verso); u0, u1 = u - w / 2, u + w / 2; y1 = y0 + h
    if arco:     # vano ad arco (porticati): ys = imposta, freccia
        tagli[nome].append((arco_profilo(u0, u1, arco[0], arco[1], basso=y0), f, -fondo, .6))
        prisma([(u0, y0), (u1, y0), (u1, arco[0] + arco[1]), (u0, arco[0] + arco[1])], f, -fondo + .02, -fondo + .06, "buio")
        anello_arco(f, u0, u1, arco[0], arco[1], .34, -.02, .07)
        for uu in (u0 - .34, u1):      # piedritti di pietra
            prisma([(uu, y0), (uu + .34, y0), (uu + .34, arco[0]), (uu, arco[0])], f, -.02, .06, "pietra")
        # la porta grande in fondo al porticato
        pw = min(2.0, w * .4)
        prisma([(u - pw / 2, y0), (u + pw / 2, y0), (u + pw / 2, y0 + 2.45), (u - pw / 2, y0 + 2.45)], f, -fondo + .06, -fondo + .12, "porta")
        return
    tagli[nome].append(([(u0, y0), (u1, y0), (u1, y1), (u0, y1)], f, -fondo, .6))
    cf = .17                                                      # cornice: stipiti e architrave
    prisma([(u0 - cf, y0), (u0, y0), (u0, y1), (u0 - cf, y1)], f, -.02, .05, "pietra")
    prisma([(u1, y0), (u1 + cf, y0), (u1 + cf, y1), (u1, y1)], f, -.02, .05, "pietra")
    prisma([(u0 - cf - .05, y1), (u1 + cf + .05, y1), (u1 + cf + .05, y1 + .24), (u0 - cf - .05, y1 + .24)], f, -.02, .08, "pietra")
    if tipo == "finestra":
        prisma([(u0 - .12, y0 - .09), (u1 + .12, y0 - .09), (u1 + .12, y0), (u0 - .12, y0)], f, -fondo, .13, "pietra")   # davanzale
        prisma([(u0, y0), (u1, y0), (u1, y1), (u0, y1)], f, -fondo + .04, -fondo + .07, "vetro")
        # telaio a croce
        prisma([(u - .03, y0), (u + .03, y0), (u + .03, y1), (u - .03, y1)], f, -fondo + .07, -fondo + .11, "persiana")
        prisma([(u0, y0 + h * .62), (u1, y0 + h * .62), (u1, y0 + h * .62 + .05), (u0, y0 + h * .62 + .05)], f, -fondo + .07, -fondo + .11, "persiana")
        # persiane aperte contro il muro, a lamelle (tre fasce in rilievo) [DA VERIFICARE: colore verde scelto a occhio]
        for s0, s1 in ((u0 - cf - w / 2, u0 - cf - .01), (u1 + cf + .01, u1 + cf + w / 2)):
            prisma([(s0, y0 + .02), (s1, y0 + .02), (s1, y1 - .02), (s0, y1 - .02)], f, .0, .04, "persiana")
            for j in range(int(h / .11)):
                yy = y0 + .06 + j * .11
                prisma([(s0 + .04, yy), (s1 - .04, yy), (s1 - .04, yy + .035), (s0 + .04, yy + .035)], f, .04, .055, "persiana")
    else:
        prisma([(u0, y0), (u1, y0), (u1, y1), (u0, y1)], f, -fondo + .05, -fondo + .1, "porta")
        # specchiature della porta: due riquadri in rilievo per anta
        for (a0, a1) in ((u0 + .08, u - .04), (u + .04, u1 - .08)):
            for (b0, b1) in ((y0 + .25, y0 + h * .45), (y0 + h * .52, y1 - .2)):
                prisma([(a0, b0), (a1, b0), (a1, b1), (a0, b1)], f, -fondo + .1, -fondo + .13, "porta")
        prisma([(u0 - .05, y0 - .02), (u1 + .05, y0 - .02), (u1 + .05, y0 + .1), (u0 - .05, y0 + .1)], f, -fondo, .12, "pietra")   # soglia

# ---- la scala (10/12): il plastico Meshy a ×50 ha pianta, alberi e distanze giuste, ma porte, finestre e muri
# alti quasi il doppio (una porta del cortile di Meshy verrebbe di 5 m, una finestra di 2,8 m) e accanto alla nonna
# (1,62 m) le case sembravano di giganti. La pianta resta quella di Meshy; le altezze dei corpi restano nelle
# proporzioni di Meshy ma ×0,78 (un piano solo a ovest e a est, due a nord); porte, finestre, portale e muri del
# cortile hanno misure da casa vera. [DA VERIFICARE con Davide: misure tipiche, non rilevate su una masseria vera]
PAR = 0.95                         # parapetto dei terrazzi (era 1,2)

# ---- le tre ali (pianta dal rilievo Meshy: case a U aperte a sud, cortile in mezzo)
ala("ovest", -9.75, 0.2, -38.0, -9.65, 5.55, PAR, {"N": [(-9.75, 0.2)], "S": [(-9.75, 0.2)], "O": [(-38.0, -9.65)], "E": [(-27.2, -9.65)]})
ala("nord", 0.2, 21.4, -38.0, -27.2, 7.65, PAR, {"N": [(0.2, 10.2), (19.4, 21.4)], "S": [(0.2, 21.4)], "O": [(-38.0, -27.2)], "E": [(-38.0, -27.2)]})
ala("est", 21.4, 31.6, -38.1, -2.8, 6.1, PAR, {"N": [(21.4, 31.6)], "S": [(21.4, 31.6)], "O": [(-27.2, -2.8)], "E": [(-38.1, -22.4), (-11.9, -2.8)]})
# torre a est (più alta, sporge dal fianco) e stanza sul terrazzo dell'ala nord
ala("torre-est", 27.3, 32.2, -22.4, -11.9, 7.3, 0.4, {"N": [(27.3, 32.2)], "S": [(27.3, 32.2)], "O": [(-22.4, -11.9)], "E": [(-22.4, -11.9)]}, spessore=.28)
# (la base appena sotto il terrazzo dell'ala nord: due facce sullo stesso piano tremolerebbero)
ala("torre-nord", 10.2, 19.4, -38.0, -35.8, 8.6, 0.3, {"N": [(10.2, 19.4)], "S": [(10.2, 19.4)], "O": [(-38.0, -35.8)], "E": [(-38.0, -35.8)]}, spessore=.25, base=7.6)

# ---- contrafforte a scarpa sul fianco nord (nel modello Meshy un cuneo che sale quasi al terrazzo)
f = facciata("x", 10.0, 1)
prof = [(-38.0, PIEDE), (-40.6, PIEDE), (-38.6, 7.45), (-38.0, 7.45)]
pezzi.append(([(10.0, y, z) for z, y in prof] + [(13.4, y, z) for z, y in prof],
              [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3)], ["calce"] * 5))
scatola(9.92, 13.48, 7.45, 7.57, -38.68, -37.9, "pietra")

# ---- comignoli (1,6-1,9 m sopra il terrazzo dell'ala nord)
for (cx, cz, top) in [(9.2, -35.2, 9.55), (20.6, -37.4, 9.25)]:
    scatola(cx - .55, cx + .55, 7.0, top - .3, cz - .55, cz + .55, "calce")
    scatola(cx - .68, cx + .68, top - .3, top - .2, cz - .68, cz + .68, "pietra")
    scatola(cx - .5, cx - .3, top - .2, top, cz - .5, cz + .5, "calce"); scatola(cx + .3, cx + .5, top - .2, top, cz - .5, cz + .5, "calce")
    scatola(cx - .68, cx + .68, top, top + .08, cz - .68, cz + .68, "pietra")

# ---- il cortile: muri bassi e il portale (pilastri, arco a tutto sesto, fastigio mistilineo, pigne di pietra)
# [DA VERIFICARE con Davide: Meshy dà solo il cuneo del fastigio; profilo a S e pigne scelti a occhio]
# muri del cortile alti 3 m, pilastri 5,6 m, arco a tutto sesto largo 3,6 m (passa un carro), chiave a 4,4 m
for (x0, x1) in ((3.25, 7.85), (18.15, 21.4)):
    scatola(x0, x1, PIEDE, 3.0, -8.0, -7.5, "calce")
    scatola(x0 - .03, x1, 3.0, 3.12, -8.07, -7.43, "pietra")
for (x0, x1) in ((7.85, 10.25), (15.75, 18.15)):
    scatola(x0, x1, PIEDE, 5.6, -8.45, -7.05, "calce")
    scatola(x0 - .08, x1 + .08, 5.6, 5.9, -8.53, -6.97, "pietra")               # capitello
    scatola(x0 - .02, x1 + .02, PIEDE, 0.5, -8.47, -7.03, "pietra")             # zoccolo
    cx = (x0 + x1) / 2
    scatola(cx - .28, cx + .28, 5.9, 6.12, -8.03, -7.47, "pietra")              # base della pigna
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=.3, location=B((cx, 6.45, -7.75)))
    s = bpy.context.active_object; s.scale = (1, 1, 1.25); s.data.materials.append(M["pietra"]); s["pezzo"] = 1
fp = facciata("z", -7.75, 1)
# muro dell'arco fra i pilastri, poi il vano a tutto sesto (luce 3,6 m da 11,2 a 14,8; imposta a 2,6 m, chiave a 4,4 m)
prisma([(10.25, PIEDE), (15.75, PIEDE), (15.75, 5.6), (10.25, 5.6)], fp, -.42, .42, "calce")
tagli["portale"] = [(arco_profilo(11.2, 14.8, 2.6, 1.8, passi=28), fp, -.6, .6)]
anello_arco(fp, 11.2, 14.8, 2.6, 1.8, .34, -.47, .47, passi=28)
prisma([(10.25, 5.3), (15.75, 5.3), (15.75, 5.6), (10.25, 5.6)], fp, -.5, .5, "pietra")           # cornicione
# fastigio: profilo a S che sale dai pilastri alla cimasa al centro (7,35 m), come il cuneo del modello Meshy
sx = []
for t in np.linspace(0, 1, 18):
    u = 10.25 + t * 2.2
    y = 5.9 + 1.45 * (t * t * (3 - 2 * t)) + 0.12 * math.sin(t * math.pi * 2) * (1 - t)
    sx.append((u, y))
destra = [(26.0 - u, y) for (u, y) in sx]                  # da 15.75 a 13.55
sinistra = list(reversed(sx))                                # da 12.45 a 10.25
prof = [(10.25, 5.6), (15.75, 5.6)] + destra + sinistra
prisma(prof, fp, -.3, .3, "calce")
# cimasa di pietra sul fastigio: piccoli blocchi lungo il bordo
bordo = destra + sinistra
for i in range(len(bordo) - 1):
    (u0, y0), (u1, y1) = bordo[i], bordo[i + 1]
    nx, ny = -(y1 - y0), (u1 - u0); L = math.hypot(nx, ny) or 1; nx, ny = nx / L * .1, ny / L * .1
    if ny < 0: nx, ny = -nx, -ny
    prisma([(u0, y0 - .02), (u1, y1 - .02), (u1 + nx, y1 + ny), (u0 + nx, y0 + ny)], fp, -.36, .36, "pietra")
scatola(12.78, 13.22, 7.33, 7.51, -7.97, -7.53, "pietra")
bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=.25, location=B((13.0, 7.73, -7.75)))
s = bpy.context.active_object; s.scale = (1, 1, 1.25); s.data.materials.append(M["pietra"]); s["pezzo"] = 1

# ---- porte e finestre (posizioni dai prospetti Meshy; misure da casa salentina: porte 1,3-1,5 × 2,3-2,4,
# porte grandi del cortile 1,6-2,0 × 2,6-2,75, finestre del piano terra 1,1 × 1,2-1,45 col davanzale a 1,1-1,5 m,
# finestre del primo piano col davanzale a 4,9-5,1 m) [DA VERIFICARE: misure tipiche, non rilevate su una masseria vera]
A = apertura
A("ovest", "x", -9.75, -1, -34.5, 1.1, 1.16, 1.28); A("ovest", "x", -9.75, -1, -26.6, 1.3, 0.0, 2.3, "porta")
A("ovest", "x", -9.75, -1, -21.0, 1.5, 0.0, 2.4, "porta"); A("ovest", "x", -9.75, -1, -13.0, 1.1, 1.1, 1.2)
A("ovest", "x", 0.2, 1, -12.5, 4.0, 0.0, 0, arco=(2.0, 1.2), fondo=2.4); A("ovest", "x", 0.2, 1, -21.1, 1.3, 0.0, 2.3, "porta")
A("ovest", "z", -9.65, 1, -5.0, 1.1, 1.28, 1.2); A("ovest", "z", -38.0, -1, -4.9, 1.1, 1.34, 1.28)
A("nord", "z", -38.0, -1, 5.0, 1.1, 1.4, 1.36); A("nord", "z", -38.0, -1, 16.0, 1.1, 5.0, 1.25)
A("nord", "z", -27.2, 1, 4.9, 1.6, 0.0, 2.6, "porta"); A("nord", "z", -27.2, 1, 11.4, 2.0, 0.0, 2.75, "porta")
A("nord", "z", -27.2, 1, 8.0, 1.0, 5.1, 1.2); A("nord", "z", -27.2, 1, 16.5, 1.0, 5.1, 1.2)
A("est", "z", -38.1, -1, 25.7, 1.1, 1.5, 1.36); A("est", "z", -2.8, 1, 25.6, 1.2, 1.4, 1.45)
A("est", "x", 21.4, -1, -16.5, 8.4, 0.0, 0, arco=(2.5, 1.7), fondo=2.6); A("est", "x", 21.4, -1, -5.7, 0.9, 1.4, 1.1)
A("est", "x", 31.6, 1, -4.4, 0.9, 1.28, 1.28); A("est", "x", 31.6, 1, -9.6, 0.9, 1.28, 1.28)
A("est", "x", 31.6, 1, -30.0, 0.9, 1.28, 1.28)
A("torre-est", "x", 32.2, 1, -17.1, 1.0, 4.9, 1.2); A("torre-est", "z", -11.9, 1, 29.75, 1.0, 4.9, 1.2)
# cornici di pietra sopra le porte grandi del cortile (timpano piatto)
fn = facciata("z", -27.2, 1)
for (u, w, h) in ((4.9, 1.6, 2.6), (11.4, 2.0, 2.75)):
    prisma([(u - w / 2 - .45, h + .24), (u + w / 2 + .45, h + .24), (u + w / 2 + .45, h + .42), (u - w / 2 - .45, h + .42)], fn, -.02, .16, "pietra")
    prisma([(u - w / 2 - .3, h + .42), (u + w / 2 + .3, h + .42), (u, h + .95)], fn, -.02, .1, "pietra")

# ------------------------------------------------------------------ dalle liste ai mesh, poi i vani scavati
def crea(nome, v, f, mm):
    me = bpy.data.meshes.new(nome); me.from_pydata([B(p) for p in v], [], f)
    for m in ORDINE: me.materials.append(M[m])
    for i, p in enumerate(me.polygons): p.material_index = ORDINE.index(mm[i])
    ob = bpy.data.objects.new(nome, me); bpy.context.collection.objects.link(ob)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    return ob

oggetti = [crea(f"p{i}", *p) for i, p in enumerate(pezzi)]
oggetti += [o for o in bpy.data.objects if o.get("pezzo")]
def scava(bersaglio, lista):
    if not lista: return
    cut = []
    for prof, f, n0, n1 in lista:
        k = len(prof); v = [f(u, y, n1) for u, y in prof] + [f(u, y, n0) for u, y in prof]
        fc = [tuple(range(k)), tuple(range(2 * k - 1, k - 1, -1))] + [(i, (i + 1) % k, k + (i + 1) % k, k + i) for i in range(k)]
        c = crea("taglio", v, fc, ["calce"] * len(fc)); cut.append(c)
    col = bpy.data.collections.new("tagli"); bpy.context.scene.collection.children.link(col)
    for c in cut:
        for u in c.users_collection: u.objects.unlink(c)
        col.objects.link(c)
    md = bersaglio.modifiers.new("vani", "BOOLEAN"); md.operation = "DIFFERENCE"; md.solver = "EXACT"
    md.operand_type = "COLLECTION"; md.collection = col
    bpy.context.view_layer.objects.active = bersaglio
    bpy.ops.object.modifier_apply(modifier=md.name)
    for c in cut: bpy.data.objects.remove(c)
    bpy.data.collections.remove(col)

# ritrovo l'oggetto di ogni ala: è il pezzo creato da scatola() come prima cosa in ala(), in quell'ordine
corpi = [o for o in oggetti if len(o.data.polygons) == 6 and o.data.polygons[0].material_index == ORDINE.index("terrazzo")]
for nome, ob in zip(["ovest", "nord", "est", "torre-est", "torre-nord"], corpi):
    scava(ob, tagli.get(nome, []))
# il vano del portale si scava nel muro dell'arco (il prisma «calce» da 10,25 a 15,75)
muro_arco = [o for o in oggetti if o.name.startswith("p") and len(o.data.vertices) == 8
             and abs(min(v.co.x for v in o.data.vertices) - 10.25) < .01 and abs(max(v.co.x for v in o.data.vertices) - 15.75) < .01
             and max(v.co.z for v in o.data.vertices) > 5.5 and min(v.co.z for v in o.data.vertices) < 0][0]
scava(muro_arco, tagli["portale"])

# ------------------------------------------------------------------ un oggetto solo, UV, cottura
bpy.ops.object.select_all(action="DESELECT")
for o in bpy.data.objects:
    if o.type == "MESH": o.select_set(True)
bpy.context.view_layer.objects.active = corpi[0]
bpy.ops.object.join(); ob = bpy.context.active_object; ob.name = "masseria"
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bm = bmesh.new(); bm.from_mesh(ob.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
# via le facce sotto terra che guardano in giù (fondi delle scatole) e quelle interamente sotto il piede
via = [f for f in bm.faces if f.normal.z < -0.9 and f.calc_center_median().z < PIEDE + .05]
bmesh.ops.delete(bm, geom=via, context="FACES")
bm.to_mesh(ob.data); bm.free()
print("case: vertici", len(ob.data.vertices), "facce", len(ob.data.polygons))
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0015, area_weight=0.0, scale_to_bounds=False)
bpy.ops.object.mode_set(mode="OBJECT")

# il terreno del gioco, solo per l'ombra di contatto (E2): i raggi dell'occlusione lo urtano alla base dei muri
ter = os.path.join(dest, "terreno.glb")
if os.path.exists(ter):
    prima = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=ter)
    for o in set(bpy.data.objects) - prima: o.hide_render = False
bpy.ops.object.select_all(action="DESELECT")
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1)
def cuoci(tipo, nome, campioni, colore=False):
    img = bpy.data.images.new(nome, PX, PX, alpha=False); img.colorspace_settings.name = "sRGB" if colore else "Non-Color"
    for m in M.values():
        nt = m.node_tree; t = nt.nodes.get("cottura") or nt.nodes.new("ShaderNodeTexImage"); t.name = "cottura"; t.image = img
        nt.nodes.active = t
    sc.cycles.samples = campioni
    if tipo == "DIFFUSE": bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"}, margin=6)
    else: bpy.ops.object.bake(type=tipo, margin=6)
    a = np.array(img.pixels[:], np.float32).reshape(PX, PX, 4)[..., :3]
    return img, a
ob.select_set(True); bpy.context.view_layer.objects.active = ob
img_c, col = cuoci("DIFFUSE", "case-colore", 1, colore=True)
sc.world.light_settings.distance = 2.5
img_ao, ao = cuoci("AO", "case-ao", 48)
# i pixel di un'immagine a byte sono quelli salvati (sRGB): l'ombra si moltiplica lì, come farebbe un pittore
ao1 = ao[..., :1]
fin = col * (0.42 + 0.58 * np.power(np.clip(ao1, 0, 1), 0.85))
out = bpy.data.images.new("case", PX, PX, alpha=False); out.colorspace_settings.name = "sRGB"
px = np.concatenate([fin, np.ones((PX, PX, 1), np.float32)], -1); out.pixels[:] = px.ravel()
out.filepath_raw = os.path.join(lav, "case-colore.png"); out.file_format = "PNG"; out.save()

# materiale finale: la tessitura cotta e basta
ob.data.materials.clear()
mf = bpy.data.materials.new("masseria"); mf.use_nodes = True; nt = mf.node_tree
bs = nt.nodes["Principled BSDF"]; bs.inputs["Roughness"].default_value = 0.92
t = nt.nodes.new("ShaderNodeTexImage"); t.image = out; nt.links.new(t.outputs["Color"], bs.inputs["Base Color"])
ob.data.materials.append(mf)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(lav, "case.blend"))
esporta_glb(os.path.join(dest, "masseria-edifici.glb"), [ob], export_image_quality=82)
out.scale(PX // 2, PX // 2)
esporta_glb(os.path.join(dest, "masseria-edifici-leggera.glb"), [ob], export_image_quality=80)
print("fatto")
