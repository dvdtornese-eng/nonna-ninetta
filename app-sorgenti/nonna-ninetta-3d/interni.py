"""17 · Gli interni della casa rifatti: cucina, sala e cantina con muri e volte veri, cotti in una tessitura.

  run.sh interni.py <cartella di lavoro> <cartella dei modelli del gioco> [px della tessitura, 4096]

Prima, una volta sola: interni_arredi.py ha separato dal vecchio interni.glb i mobili, gli oggetti e le postazioni
(Empty ST_*, CAM_*, L_*) in sorgenti/interni-arredi.glb. Qui si rifà tutto il resto intorno a loro, alle stesse misure,
così le postazioni della nonna, le camere, le luci e gli oggetti delle animazioni restano dove sono:

- cucina (x da -3,6 a 3,6): volta a stella (una vela con quattro lunette), chianche, zoccolo dipinto, focolare con il
  piano a 45 cm, gli stipiti e la mensola di pietra leccese, la cappa a calce annerita dal fumo, il treppiede sotto la
  pentola, i ciocchi e la brace; il forno a cupola nell'angolo, con la legnaia sotto; la pila di pietra sotto la
  finestra; la piattaia con i piatti dipinti; i rami appesi; peperoni, agli e pomodori appesi; capasa e orcio;
- sala (x da 3,95 a 9,4): volta a crociera, pavimento di cementine, finestra strombata, piatti appesi;
- cantina (x da -8,6 a -3,95): volta a botte e muri di tufo a vista, battuto, finestrella con l'inferriata, capasone,
  damigiana, il gancio del prosciutto;
- archi di pietra leccese fra le stanze, la porta con le ante aperte e la luce del cortile, i pannelli di cielo dietro
  le finestre (materiali «luce_porta» e «cielo_finestra»: li accende mondo.js secondo l'ora).

Muri, volte, pavimenti e quasi tutti gli oggetti nuovi sono un oggetto solo con un materiale solo: colore e grana sono
shader di Blender, cotti in una tessitura insieme all'ombra di contatto (occlusione ambientale, con i mobili presenti,
così sotto il tavolo e le botti il pavimento scurisce) e al fumo intorno al focolare e alla bocca del forno. A parte
restano solo il rame (lucido, con i riflessi), i piatti dipinti, la brace e i pannelli di luce.

Coordinate di Blender (Z in alto, origine al centro della cucina, a terra); nel gioco il GLB va nel gruppo INT così com'è.
Scrive interni.glb (tessitura PX) e interni-leggera.glb (metà), e in LAV interni.blend e interni-colore.png.
"""
import bpy, bmesh, math, os, sys
import numpy as np
from mathutils import Vector, Matrix
from mathutils.geometry import tessellate_polygon
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import *
from PIL import Image, ImageDraw

a = argomenti(); lav, dest = a[:2]; PX = int(a[2]) if len(a) > 2 else 4096
os.makedirs(lav, exist_ok=True)
pulisci()
arredi = importa(os.path.join(QUI, "sorgenti", "interni-arredi.glb"))
rg = np.random.default_rng(7)

# ---- la sala a misura della nonna (10/12, D-51). Tre mobili Poly Haven della sala erano 1,25-1,4 volte il vero:
# il tavolo col piano a 96 cm (la cucina ha 82,4), le due sedie alte (sedile a 58 cm) e la panca (sedile a 65 cm).
# Li riporto a un piano di 77 cm e a sedili di 45-48 cm. Il tavolo si stringe intorno al suo centro e si porta
# dietro sedie, piatti, vaso e ramo, che restano della loro misura: cambiano solo le posizioni.
# Le scatole qui sono in coordinate di Blender: x come nel gioco, z in alto, y = -z del gioco.
def _riscala(nome, s=1.0, perno=None, k=1.0):
    """scala l'oggetto di s intorno alla sua base; se c'è un perno, la sua posizione si avvicina al perno di k"""
    from mathutils import Matrix
    o = bpy.data.objects[nome]; p = o.matrix_world.translation.copy()
    if perno is not None: p = perno + (p - perno) * k
    o.matrix_world = Matrix.Translation(p) @ Matrix.Scale(s, 4) @ Matrix.Translation(-o.matrix_world.translation) @ o.matrix_world
_TAV = 0.8
_c = bpy.data.objects["tavola_sala"].matrix_world.translation.copy()
_riscala("tavola_sala", _TAV)
for _n in ("piatto_pizza-margherita", "piatto_spaghetti-carbonara", "piatto_zuppa-di-pesce", "vaso_fiori", "ramo_ulivo"):
    _riscala(_n, 1.0, _c, _TAV)                       # anche la quota: 0,96 × 0,8 = il piano nuovo
for _n, _s in (("sedia_0", 0.78), ("sedia_2", 0.78), ("sedia_1", 1.0), ("sedia_3", 1.0)):
    _riscala(_n, _s, _c, _TAV)                        # le sedie seguono il bordo del tavolo
_riscala("panca", 0.74)
bpy.context.view_layer.update()
def _ingombro(nome):
    """scatola dell'oggetto e dei suoi figli, nel mondo di Blender"""
    e = bpy.data.objects[nome]; mn = Vector((1e9,) * 3); mx = Vector((-1e9,) * 3)
    for o in [e] + list(e.children_recursive):
        if o.type != 'MESH': continue
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c); mn = Vector(map(min, mn, w)); mx = Vector(map(max, mx, w))
    return mn, mx
def _sposta(nome, d):
    o = bpy.data.objects[nome]; m = o.matrix_world.copy(); m.translation += d; o.matrix_world = m
_tmn, _tmx = _ingombro("tavola_sala")
# le due sedie dei capi stavano dentro la pianta del tavolo (già prima: lo schienale della sedia alta bucava il piano):
# escono dai capi, a 2 cm dal bordo, sempre rivolte al tavolo
for _n, _verso in (("sedia_0", -1), ("sedia_1", 1)):
    _mn, _mx = _ingombro(_n)
    _sposta(_n, Vector(((_tmn.x - .02 - _mx.x) if _verso < 0 else (_tmx.x + .02 - _mn.x), 0, 0)))
# la sedia davanti al posto apparecchiato (D-57) è scostata dal tavolo verso est e girata un poco, come se la nonna
# l'avesse appena tirata fuori per apparecchiare: lei sta dove siederà chi mangia (animazioni/scene_sala.py)
_o = bpy.data.objects["sedia_2"]; _p = _o.matrix_world.translation.copy()
_o.matrix_world = Matrix.Translation(_p + Vector((0.58, -0.15, 0))) @ Matrix.Rotation(math.radians(-18), 4, "Z") @ Matrix.Translation(-_p) @ _o.matrix_world
bpy.context.view_layer.update()
# la pizza di Meshy stava in piedi sul tavolo come un disco, il condimento verso sud: la stendo (condimento in su)
# e la poso sul piano
_mn, _mx = _ingombro("piatto_pizza-margherita"); _cp = (_mn + _mx) / 2
_o = bpy.data.objects["piatto_pizza-margherita"]
_o.matrix_world = Matrix.Translation(_cp) @ Matrix.Rotation(math.radians(-90), 4, "X") @ Matrix.Translation(-_cp) @ _o.matrix_world
bpy.context.view_layer.update()
_mn, _mx = _ingombro("piatto_pizza-margherita"); _sposta("piatto_pizza-margherita", Vector((0, 0, _tmx.z - _mn.z)))
bpy.context.view_layer.update()
# la panca dell'angolo nord-est (rimpicciolita a 0,74) stava a 32 cm dal muro est (x = 9,4), in mezzo al nulla (D-106):
# la accosto, lasciando 7 mm per l'ombra di contatto. La lampada a petrolio che ci sta sopra (d98_lampada) si sposta
# di PANCA_DX anche lei. Misurato sui 56 cammini veri della nonna: nessun centro dentro un mobile e nessuno a meno di 15 cm da una scatola. Non tocca CAM_sala
# (x 8,3, z 2,4, nell'angolo opposto)
PANCA_DX = round(9.4 - 0.007 - _ingombro("panca")[1].x, 3)
_sposta("panca", Vector((PANCA_DX, 0, 0)))
bpy.context.view_layer.update()

B = 2.8          # metà profondità delle stanze (da y = -2,8 a 2,8)
T = 0.35         # spessore dei muri
# stanza: x0, x1, imposta della volta, freccia (quanto sale la volta sopra l'imposta)
STANZE = {"cucina": (-3.6, 3.6, 2.7, 1.45), "sala": (3.95, 9.4, 2.7, 1.25), "cantina": (-8.6, -3.95, 2.5, 1.3)}

# ------------------------------------------------------------------ materiali (per la cottura)
def nodo(nt, tipo, **kw):
    n = nt.nodes.new(tipo)
    for k, v in kw.items():
        if k in n.inputs: n.inputs[k].default_value = v
        else: setattr(n, k, v)
    return n

def rampa(nt, c1, c2, p0=0.3, p1=0.72):
    cr = nodo(nt, "ShaderNodeValToRGB")
    cr.color_ramp.elements[0].color = (*c1, 1); cr.color_ramp.elements[1].color = (*c2, 1)
    cr.color_ramp.elements[0].position = p0; cr.color_ramp.elements[1].position = p1
    return cr

def mescola(nt, fattore, a, b):
    """a dove fattore = 0, b dove fattore = 1 (fattore: presa o numero)"""
    mx = nodo(nt, "ShaderNodeMix", data_type="RGBA")
    if isinstance(fattore, float): mx.inputs[0].default_value = fattore
    else: nt.links.new(fattore, mx.inputs[0])
    for i, c in ((6, a), (7, b)):
        if isinstance(c, tuple): mx.inputs[i].default_value = (*c, 1)
        else: nt.links.new(c, mx.inputs[i])
    return mx.outputs[2]

def base(nome, ruvido=0.9):
    m = bpy.data.materials.new(nome); m.use_nodes = True; nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]; bsdf.inputs["Roughness"].default_value = ruvido
    tc = nodo(nt, "ShaderNodeTexCoord")
    return m, nt, bsdf, tc.outputs["Object"]

def rumore(nt, vettore, scala, stira=(1, 1, 1), dettaglio=6, ruvidezza=0.62):
    mp = nodo(nt, "ShaderNodeMapping"); mp.inputs["Scale"].default_value = stira
    nt.links.new(vettore, mp.inputs["Vector"])
    nz = nodo(nt, "ShaderNodeTexNoise", Scale=scala, Detail=dettaglio, Roughness=ruvidezza)
    nt.links.new(mp.outputs["Vector"], nz.inputs["Vector"])
    return nz.outputs["Fac"]

def separa(nt, vettore):
    s = nodo(nt, "ShaderNodeSeparateXYZ"); nt.links.new(vettore, s.inputs[0]); return s.outputs

def mat_calce(nome, zoccolo=None):
    """calce data a pennello: bianco caldo con nuvole leggere; sotto, se c'è, lo zoccolo dipinto fino a 95 cm
    con la sua riga scura (colore dello zoccolo: scelta provvisoria, vedi D-36)"""
    m, nt, bsdf, ob = base(nome, 0.92)
    cr = rampa(nt, (0.86, 0.83, 0.76), (0.955, 0.94, 0.90)); nt.links.new(rumore(nt, ob, 1.6), cr.inputs["Fac"])
    col = cr.outputs["Color"]
    # pennellate: rumore stirato in orizzontale, appena visibile
    cr2 = rampa(nt, (0, 0, 0), (1, 1, 1), 0.45, 0.62); nt.links.new(rumore(nt, ob, 9.0, (1, 1, 7), 3), cr2.inputs["Fac"])
    sp = nodo(nt, "ShaderNodeSeparateColor"); nt.links.new(cr2.outputs["Color"], sp.inputs[0])
    mr = nodo(nt, "ShaderNodeMapRange", **{"To Min": 0.0, "To Max": 0.12}); nt.links.new(sp.outputs[0], mr.inputs["Value"])
    col = mescola(nt, mr.outputs["Result"], col, (0.80, 0.77, 0.70))
    if zoccolo:
        z = separa(nt, ob)[2]
        sotto = nodo(nt, "ShaderNodeMath", operation="LESS_THAN"); sotto.inputs[1].default_value = 0.95
        nt.links.new(z, sotto.inputs[0])
        cz = rampa(nt, tuple(c * 0.86 for c in zoccolo), zoccolo); nt.links.new(rumore(nt, ob, 3.0), cz.inputs["Fac"])
        col = mescola(nt, sotto.outputs[0], col, cz.outputs["Color"])
        # la riga sopra lo zoccolo, da 95 a 97 cm
        r1 = nodo(nt, "ShaderNodeMath", operation="COMPARE"); r1.inputs[1].default_value = 0.96; r1.inputs[2].default_value = 0.01
        nt.links.new(z, r1.inputs[0])
        col = mescola(nt, r1.outputs[0], col, tuple(c * 0.55 for c in zoccolo))
    nt.links.new(col, bsdf.inputs["Base Color"])
    return m

def mat_conci(nome, c1, c2, giunto, filare=0.30, lungo=0.55, volta=None, umido=None, pori=0.0, malta=0.012):
    """muratura a conci (tufo, pietra): Brick Texture sul piano del muro. Per i muri il vettore è (x + y, z): vale per
    quelli lungo x e per quelli lungo y. Per la volta a botte (volta = (imposta, freccia)) i filari seguono l'arco.
    pori > 0: conci irregolari (giunti mossi di qualche centimetro, filari di larghezza diversa) e porosi (buchini scuri
    a gruppi, forza = pori). umido = (altezza, colore): macchie d'umidità che salgono dal pavimento (D-67). Una riga
    di salnitro sul bordo dell'umido è stata provata e tolta: a 8 mm per pixel sembrava una crepa a zigzag."""
    m, nt, bsdf, ob = base(nome, 0.95)
    s = separa(nt, ob)
    cmb = nodo(nt, "ShaderNodeCombineXYZ")
    if volta is None:
        ad = nodo(nt, "ShaderNodeMath", operation="ADD"); nt.links.new(s[0], ad.inputs[0]); nt.links.new(s[1], ad.inputs[1])
        nt.links.new(ad.outputs[0], cmb.inputs[0]); nt.links.new(s[2], cmb.inputs[1])
    else:
        S, fr = volta
        # angolo sull'arco ellittico: atan2(y / B, (z - S) / freccia), per B dà la lunghezza dell'arco (circa)
        dz = nodo(nt, "ShaderNodeMath", operation="SUBTRACT"); nt.links.new(s[2], dz.inputs[0]); dz.inputs[1].default_value = S
        nz_ = nodo(nt, "ShaderNodeMath", operation="DIVIDE"); nt.links.new(dz.outputs[0], nz_.inputs[0]); nz_.inputs[1].default_value = fr
        ny = nodo(nt, "ShaderNodeMath", operation="DIVIDE"); nt.links.new(s[1], ny.inputs[0]); ny.inputs[1].default_value = B
        at = nodo(nt, "ShaderNodeMath", operation="ARCTAN2"); nt.links.new(ny.outputs[0], at.inputs[0]); nt.links.new(nz_.outputs[0], at.inputs[1])
        ar = nodo(nt, "ShaderNodeMath", operation="MULTIPLY"); nt.links.new(at.outputs[0], ar.inputs[0]); ar.inputs[1].default_value = 2.2
        nt.links.new(s[0], cmb.inputs[0]); nt.links.new(ar.outputs[0], cmb.inputs[1])
    cr = rampa(nt, c1, c2); nt.links.new(rumore(nt, ob, 5.0, dettaglio=8), cr.inputs["Fac"])
    # ogni concio un po' diverso: il colore del mattone varia con un secondo rumore a grana grossa
    cr2 = rampa(nt, tuple(c * (0.78 if pori else 0.9) for c in c1), tuple(min(1, c * 1.04) for c in c2), 0.2, 0.8)
    nt.links.new(rumore(nt, ob, 1.3, dettaglio=2), cr2.inputs["Fac"])
    vett = cmb.outputs[0]
    if pori:
        # giunti mossi: il piano del muro si deforma con un rumore a grana grossa (± 3,5 cm), i conci non sono più
        # rettangoli da tecnigrafo; filari alterni un po' più corti (squash)
        nzv = nodo(nt, "ShaderNodeTexNoise", Scale=1.7, Detail=2.0); nt.links.new(ob, nzv.inputs["Vector"])
        sub = nodo(nt, "ShaderNodeVectorMath", operation="SUBTRACT"); nt.links.new(nzv.outputs["Color"], sub.inputs[0])
        sub.inputs[1].default_value = (0.5, 0.5, 0.5)
        sca = nodo(nt, "ShaderNodeVectorMath", operation="SCALE"); nt.links.new(sub.outputs[0], sca.inputs[0])
        sca.inputs["Scale"].default_value = 0.07
        som = nodo(nt, "ShaderNodeVectorMath", operation="ADD"); nt.links.new(vett, som.inputs[0]); nt.links.new(sca.outputs[0], som.inputs[1])
        vett = som.outputs[0]
    br = nodo(nt, "ShaderNodeTexBrick", offset=0.5, squash=0.78 if pori else 1.0, squash_frequency=3 if pori else 1)
    br.inputs["Scale"].default_value = 1.0; br.inputs["Mortar Size"].default_value = malta
    br.inputs["Brick Width"].default_value = lungo; br.inputs["Row Height"].default_value = filare
    br.inputs["Mortar Smooth"].default_value = 0.3; br.inputs["Bias"].default_value = 0.0
    br.inputs["Mortar"].default_value = (*giunto, 1)
    nt.links.new(vett, br.inputs["Vector"])
    nt.links.new(cr.outputs["Color"], br.inputs["Color1"]); nt.links.new(cr2.outputs["Color"], br.inputs["Color2"])
    col = br.outputs["Color"]
    if pori:
        # buchini del tufo: Voronoi fitto, solo dove un rumore largo dice che il blocco è poroso
        for sc_, soglia_ in ((12.0, 0.16), (5.0, 0.09)):   # buchi da 1 a 1,5 cm: più piccoli non arrivano alla tessitura
            vo = nodo(nt, "ShaderNodeTexVoronoi", feature="F1"); vo.inputs["Scale"].default_value = sc_
            nt.links.new(ob, vo.inputs["Vector"])
            mr = nodo(nt, "ShaderNodeMapRange", **{"From Min": 0.0, "From Max": soglia_, "To Min": 1.0, "To Max": 0.0})
            nt.links.new(vo.outputs["Distance"], mr.inputs["Value"])
            zona = nodo(nt, "ShaderNodeMapRange", **{"From Min": 0.45, "From Max": 0.62, "To Min": 0.0, "To Max": pori})
            nt.links.new(rumore(nt, ob, 2.3, dettaglio=3), zona.inputs["Value"])
            pr = nodo(nt, "ShaderNodeMath", operation="MULTIPLY"); nt.links.new(mr.outputs["Result"], pr.inputs[0])
            nt.links.new(zona.outputs["Result"], pr.inputs[1])
            col = mescola(nt, pr.outputs[0], col, tuple(c * 0.62 for c in giunto))
    if umido:
        alt, cu = umido
        zz = separa(nt, ob)[2]
        # altezza dell'umido mossa da un rumore: sale a fiamme irregolari fra il 55 e il 100 % di alt
        hn = nodo(nt, "ShaderNodeMapRange", **{"From Min": 0.3, "From Max": 0.7, "To Min": alt * 0.55, "To Max": alt})
        nt.links.new(rumore(nt, ob, 1.4, dettaglio=3), hn.inputs["Value"])
        dz = nodo(nt, "ShaderNodeMath", operation="SUBTRACT"); nt.links.new(hn.outputs["Result"], dz.inputs[0]); nt.links.new(zz, dz.inputs[1])
        fm = nodo(nt, "ShaderNodeMapRange", **{"From Min": 0.0, "From Max": 0.18, "To Min": 0.0, "To Max": 0.95})
        nt.links.new(dz.outputs[0], fm.inputs["Value"])
        col = mescola(nt, fm.outputs["Result"], col, cu)
    nt.links.new(col, bsdf.inputs["Base Color"])
    return m

def mat_rumore(nome, c1, c2, scala=3.0, stira=(1, 1, 1), dettaglio=6, ruvido=0.9, macchie=None):
    m, nt, bsdf, ob = base(nome, ruvido)
    cr = rampa(nt, c1, c2); nt.links.new(rumore(nt, ob, scala, stira, dettaglio), cr.inputs["Fac"])
    col = cr.outputs["Color"]
    if macchie:   # (colore, scala): macchioline sparse (il battuto della cantina, la pietra)
        cm, sc = macchie
        v = nodo(nt, "ShaderNodeTexVoronoi", feature="F1"); v.inputs["Scale"].default_value = sc
        nt.links.new(ob, v.inputs["Vector"])
        mr = nodo(nt, "ShaderNodeMapRange", **{"From Min": 0.0, "From Max": 0.16, "To Min": 0.55, "To Max": 0.0})
        nt.links.new(v.outputs["Distance"], mr.inputs["Value"])
        col = mescola(nt, mr.outputs["Result"], col, cm)
    nt.links.new(col, bsdf.inputs["Base Color"])
    return m

def mat_chianche(nome):
    """chianche: lastre di pietra calcarea a corsi sfalsati, fughe sottili, lisce dall'uso"""
    m, nt, bsdf, ob = base(nome, 0.8)
    c1 = rampa(nt, (0.66, 0.61, 0.52), (0.80, 0.75, 0.65)); nt.links.new(rumore(nt, ob, 2.2), c1.inputs["Fac"])
    c2 = rampa(nt, (0.60, 0.56, 0.48), (0.76, 0.71, 0.62), 0.25, 0.85); nt.links.new(rumore(nt, ob, 0.9, dettaglio=2), c2.inputs["Fac"])
    br = nodo(nt, "ShaderNodeTexBrick", offset=0.5, squash=1.0, squash_frequency=1)
    br.inputs["Scale"].default_value = 1.0; br.inputs["Mortar Size"].default_value = 0.006
    br.inputs["Brick Width"].default_value = 0.62; br.inputs["Row Height"].default_value = 0.42
    br.inputs["Bias"].default_value = 0.0; br.inputs["Mortar"].default_value = (0.42, 0.39, 0.34, 1)
    nt.links.new(ob, br.inputs["Vector"]); nt.links.new(c1.outputs["Color"], br.inputs["Color1"]); nt.links.new(c2.outputs["Color"], br.inputs["Color2"])
    nt.links.new(br.outputs["Color"], bsdf.inputs["Base Color"])
    return m

def cementine_png(percorso, px=512):
    """una mattonella di cemento da 20 cm (decoro a quattro petali dentro un cerchio, angoli a quarti di cerchio): il
    disegno è un'invenzione (vedi D-36), i colori sono quelli soliti delle cementine, smorzati dal tempo"""
    fondo, ocra, rosso, grigio, blu = (214, 202, 178), (190, 150, 82), (150, 72, 52), (108, 108, 102), (74, 92, 108)
    im = Image.new("RGB", (px, px), fondo); d = ImageDraw.Draw(im); c = px / 2
    for (x, y) in ((0, 0), (px, 0), (0, px), (px, px)):           # quarti di cerchio negli angoli
        d.ellipse([x - px * .28, y - px * .28, x + px * .28, y + px * .28], fill=grigio)
        d.ellipse([x - px * .2, y - px * .2, x + px * .2, y + px * .2], fill=fondo)
        d.ellipse([x - px * .12, y - px * .12, x + px * .12, y + px * .12], fill=ocra)
    d.ellipse([c - px * .36, c - px * .36, c + px * .36, c + px * .36], outline=blu, width=int(px * .025))
    for k in range(4):                                             # quattro petali
        ang = k * math.pi / 2 + math.pi / 4
        pts = []
        for t in np.linspace(0, math.pi, 24):
            r = px * .30 * math.sin(t); w = px * .09 * math.sin(t) ** 0.8
            for sgn in (1,):
                pass
            pts.append((c + math.cos(ang) * r - math.sin(ang) * w, c + math.sin(ang) * r + math.cos(ang) * w))
        for t in np.linspace(math.pi, 0, 24):
            r = px * .30 * math.sin(t); w = px * .09 * math.sin(t) ** 0.8
            pts.append((c + math.cos(ang) * r + math.sin(ang) * w, c + math.sin(ang) * r - math.cos(ang) * w))
        d.polygon(pts, fill=rosso)
    d.ellipse([c - px * .07, c - px * .07, c + px * .07, c + px * .07], fill=ocra)
    d.rectangle([0, 0, px - 1, px - 1], outline=(150, 140, 122), width=3)
    im.save(percorso)

def mat_cementine(nome):
    m, nt, bsdf, ob = base(nome, 0.75)
    png = os.path.join(lav, "cementina.png"); cementine_png(png)
    mp = nodo(nt, "ShaderNodeMapping"); mp.inputs["Scale"].default_value = (5.0, 5.0, 1.0)   # 20 cm a mattonella
    nt.links.new(ob, mp.inputs["Vector"])
    t = nodo(nt, "ShaderNodeTexImage"); t.image = bpy.data.images.load(png); t.extension = "REPEAT"
    nt.links.new(mp.outputs["Vector"], t.inputs["Vector"])
    # consumo: più chiaro e slavato dove si passa, una patina irregolare
    cr = rampa(nt, (0, 0, 0), (1, 1, 1), 0.35, 0.75); nt.links.new(rumore(nt, ob, 1.1, dettaglio=4), cr.inputs["Fac"])
    sp = nodo(nt, "ShaderNodeSeparateColor"); nt.links.new(cr.outputs["Color"], sp.inputs[0])
    mr = nodo(nt, "ShaderNodeMapRange", **{"To Min": 0.0, "To Max": 0.28}); nt.links.new(sp.outputs[0], mr.inputs["Value"])
    col = mescola(nt, mr.outputs["Result"], t.outputs["Color"], (0.70, 0.66, 0.58))
    nt.links.new(col, bsdf.inputs["Base Color"])
    return m

M = {
    "calce": mat_calce("calce", zoccolo=(0.56, 0.50, 0.40)),
    "calce_sala": mat_calce("calce_sala", zoccolo=(0.47, 0.52, 0.53)),
    "calce_volta": mat_calce("calce_volta"),
    # tufo della cantina (D-67): conci irregolari e porosi, giunti più marcati, umido in basso sui muri
    # colori lineari: tufo invecchiato in cantina, più scuro e grigio di quello appena tagliato
    "tufo": mat_conci("tufo", (0.44, 0.35, 0.22), (0.64, 0.52, 0.34), (0.30, 0.27, 0.22), pori=0.9, malta=0.016,
                      umido=(1.1, (0.19, 0.17, 0.12))),
    "tufo_volta": mat_conci("tufo_volta", (0.46, 0.37, 0.24), (0.64, 0.52, 0.34), (0.30, 0.27, 0.22), volta=STANZE["cantina"][2:],
                            pori=0.75, malta=0.016),
    # focolare (D-68): stipiti a conci di pietra, fondo a lastre più piccole e scure; il nero del fumo lo aggiunge la cottura
    "pietra_stipite": mat_conci("pietra_stipite", (0.66, 0.57, 0.44), (0.80, 0.71, 0.56), (0.48, 0.43, 0.36), filare=0.34,
                                lungo=0.46, pori=0.35, malta=0.01),
    "pietra_fuoco": mat_conci("pietra_fuoco", (0.50, 0.42, 0.32), (0.66, 0.56, 0.42), (0.32, 0.29, 0.25), filare=0.21,
                              lungo=0.34, pori=0.5, malta=0.012),
    "pietra": mat_rumore("pietra", (0.76, 0.64, 0.46), (0.88, 0.79, 0.62), scala=6.0, dettaglio=8, macchie=((0.62, 0.52, 0.38), 22)),
    "chianche": mat_chianche("chianche"),
    "cementine": mat_cementine("cementine"),
    "battuto": mat_rumore("battuto", (0.42, 0.37, 0.31), (0.55, 0.50, 0.43), scala=2.5, macchie=((0.33, 0.29, 0.25), 30)),
    "legno": mat_rumore("legno", (0.22, 0.14, 0.08), (0.36, 0.24, 0.14), scala=14.0, stira=(1, 1, 0.07)),
    "verde": mat_rumore("verde", (0.13, 0.24, 0.18), (0.24, 0.37, 0.29), scala=11.0, stira=(1, 1, 0.07)),
    # erbe appese a seccare: verde oliva spento, quasi grigio, senza il turchese del «verde» dei mobili (D-109)
    "erba_secca": mat_rumore("erba_secca", (0.17, 0.18, 0.09), (0.31, 0.31, 0.17), scala=30.0, dettaglio=4),
    "ciocco": mat_rumore("ciocco", (0.07, 0.045, 0.03), (0.21, 0.14, 0.085), scala=18.0, stira=(0.1, 1, 1)),
    "ferro": mat_rumore("ferro", (0.06, 0.055, 0.05), (0.16, 0.14, 0.12), scala=20.0),
    "terracotta": mat_rumore("terracotta", (0.58, 0.31, 0.18), (0.72, 0.42, 0.26), scala=7.0),
    "smalto": mat_rumore("smalto", (0.55, 0.40, 0.10), (0.72, 0.55, 0.16), scala=5.0, ruvido=0.4),
    "smalto_verde": mat_rumore("smalto_verde", (0.22, 0.34, 0.16), (0.36, 0.48, 0.22), scala=5.0, ruvido=0.4),
    "vimini": mat_rumore("vimini", (0.55, 0.43, 0.24), (0.72, 0.60, 0.38), scala=40.0, stira=(1, 1, 0.3)),
    "vetro_verde": mat_rumore("vetro_verde", (0.06, 0.16, 0.08), (0.12, 0.26, 0.14), scala=3.0, ruvido=0.2),
    "peperone": mat_rumore("peperone", (0.42, 0.04, 0.03), (0.62, 0.09, 0.05), scala=30.0),
    "aglio": mat_rumore("aglio", (0.80, 0.75, 0.66), (0.93, 0.90, 0.84), scala=30.0, stira=(1, 1, 0.2)),
    "pomodoro": mat_rumore("pomodoro", (0.60, 0.10, 0.04), (0.80, 0.24, 0.07), scala=30.0),
    "spago": mat_rumore("spago", (0.55, 0.48, 0.36), (0.68, 0.62, 0.50), scala=40.0),
    "buio": mat_rumore("buio", (0.035, 0.03, 0.028), (0.08, 0.07, 0.06), scala=4.0),
    # materiali di B9 (16/12): tappeto verde scuro, paglia dei fiaschi, stuoia dello zerbino
    "tappeto": mat_rumore("tappeto", (0.07, 0.15, 0.10), (0.11, 0.22, 0.15), scala=8.0, dettaglio=4),
    "paglia": mat_rumore("paglia", (0.55, 0.40, 0.20), (0.70, 0.54, 0.28), scala=40.0, stira=(1, 1, 0.3)),
    "stuoia": mat_rumore("stuoia", (0.20, 0.13, 0.07), (0.32, 0.22, 0.12), scala=40.0, stira=(1, 1, 0.3)),
}
ORDINE = list(M)

# ------------------------------------------------------------------ costruzione: pezzi (vertici, facce, materiali)
pezzi = []      # dict(v, f, m, verso, densita)

def pezzo(v, f, m, verso="chiuso", densita=1.0):
    """verso: «chiuso» (normali verso fuori), oppure (indice di una faccia, direzione voluta della sua normale):
    le facce si rendono coerenti fra loro e poi, se quella faccia guarda dalla parte sbagliata, si girano tutte"""
    if isinstance(m, str): m = [m] * len(f)
    pezzi.append(dict(v=[tuple(map(float, p)) for p in v], f=[tuple(x) for x in f], m=m, verso=verso, densita=densita))

def scatola(x0, x1, y0, y1, z0, z1, mat="pietra", sopra=None, senza=(), densita=1.0):
    """parallelepipedo; senza: facce da non fare ("giu", "su", "n", "s", "e", "o") perché stanno contro qualcosa"""
    v = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]
    tutte = {"giu": (0, 3, 2, 1), "su": (4, 5, 6, 7), "s": (0, 1, 5, 4), "e": (1, 2, 6, 5), "n": (2, 3, 7, 6), "o": (3, 0, 4, 7)}
    f = []; m = []
    for k, q in tutte.items():
        if k in senza: continue
        f.append(q); m.append(sopra if (k == "su" and sopra) else mat)
    pezzo(v, f, m, "scritto", densita)    # facce già scritte nel verso giusto (antiorario viste da fuori)

def tornio(profilo, centro, mats, n=24, ruota=None, densita=1.0, scala=(1, 1, 1)):
    """solido di rotazione intorno a Z: profilo [(r, z)] dal fondo alla cima; mats: un materiale per tratto (o uno solo).
    Se il profilo comincia e finisce sull'asse il solido è chiuso. ruota: Matrix 3x3 applicata prima di spostare."""
    v = []; f = []; mm = []
    k = len(profilo)
    if isinstance(mats, str): mats = [mats] * (k - 1)
    for i, (r, z) in enumerate(profilo):
        for j in range(n):
            t = 2 * math.pi * j / n
            v.append((r * math.cos(t) * scala[0], r * math.sin(t) * scala[1], z * scala[2]))
    for i in range(k - 1):
        for j in range(n):
            a_, b_ = i * n + j, i * n + (j + 1) % n
            f.append((a_, b_, b_ + n, a_ + n)); mm.append(mats[i])
    # i giri sull'asse sono degeneri: li sistema remove_doubles dopo
    R = ruota if ruota is not None else Matrix.Identity(3)
    v = [tuple(Vector(centro) + R @ Vector(p)) for p in v]
    pezzo(v, f, mm, "chiuso", densita)

# ---- volte: superfici date dall'altezza in ogni punto della stanza
def volta(nome, X, Y):
    x0, x1, S, alza = STANZE[nome]; cx = (x0 + x1) / 2; a_ = (x1 - x0) / 2
    u = np.asarray(X, float) - cx; v = np.asarray(Y, float)
    r = lambda t: np.sqrt(np.clip(1 - t * t, 0, 1))
    if nome == "cantina":                                     # botte con l'asse lungo x
        return S + alza * r(v / B)
    if nome == "sala":                                        # crociera: due botti che si incrociano, gli spigoli sotto
        return S + alza * np.maximum(r(v / B), r(u / a_))
    # cucina, volta a stella: una vela che scende negli angoli e quattro lunette che entrano dai muri
    f = S + alza * r(u / a_) * r(v / B)
    f = np.maximum(f, np.where(np.abs(u) < 2.9, S + 1.2 * r(u / 2.9), S))      # lunette nord e sud
    f = np.maximum(f, np.where(np.abs(v) < 2.1, S + 1.1 * r(v / 2.1), S))      # lunette est e ovest
    return f

# Le volte si disegnano per solidi (D-106). Prima erano una griglia a passo fisso di 5 cm in pianta, poi sfoltita con il
# Decimate: sui fianchi ripidi delle lunette il passo in pianta non basta (gradini orizzontali nella luce) e gli
# spigoli fra vela e lunetta uscivano a denti di sega, con triangoli lunghi un metro. Ora ogni botte e ogni vela è una
# superficie campionata a lunghezza d'arco, chiusa in un solido; i solidi si uniscono con un booleano ESATTO (l'unione
# è il massimo delle altezze, come in volta()) e di ogni solido si tiene solo la faccia di sotto. Gli spigoli escono
# precisi e la maglia è regolare: 2.900 triangoli per le tre volte (cucina 2.520, sala 320, cantina 80), prima 17.350.
def _solido(X, Y, Z, zb):
    """solido chiuso: la griglia (ni x nj) di punti è la faccia di sopra, il perimetro scende fino alla quota zb"""
    ni, nj = X.shape
    idx = lambda i, j: i * nj + j
    V = [(X[i, j], Y[i, j], Z[i, j]) for i in range(ni) for j in range(nj)]
    F = [(idx(i, j), idx(i + 1, j), idx(i + 1, j + 1), idx(i, j + 1)) for i in range(ni - 1) for j in range(nj - 1)]
    per = [(i, 0) for i in range(ni)] + [(ni - 1, j) for j in range(1, nj)] + [(i, nj - 1) for i in range(ni - 2, -1, -1)] + \
          [(0, j) for j in range(nj - 2, 0, -1)]
    base = len(V); k = len(per)
    V += [(X[i, j], Y[i, j], zb) for (i, j) in per]
    F += [(idx(*per[a]), base + a, base + (a + 1) % k, idx(*per[(a + 1) % k])) for a in range(k)]
    F.append(tuple(base + a for a in range(k - 1, -1, -1)))                      # il fondo: un poligono solo
    me = bpy.data.meshes.new("solido"); me.from_pydata([tuple(map(float, v)) for v in V], [], F)
    ob = bpy.data.objects.new("solido", me); bpy.context.collection.objects.link(ob)
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-7)                      # i poli e gli angoli della griglia
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    return ob

def _archi(n):
    """n+1 angoli da -90 a +90 gradi, più fitti ai due piedi (vedi sotto)"""
    # I passi non sono uguali: sono più fitti verso il piede, dove la volta è quasi verticale. Con passi uguali
    # (4,5 gradi) la normale dell'arco ellittico saltava di 18 gradi fra una faccia e l'altra vicino all'imposta:
    # oltre la soglia degli spigoli vivi (12) e le facce si leggevano come gradini sul filo del muro (D-109)
    s = np.linspace(-1.0, 1.0, n + 1)
    f = (math.pi / 2) * (0.3 * s + 0.7 * np.sin(math.pi / 2 * s)); f[0] = -math.pi / 2; f[-1] = math.pi / 2
    return f

def _botte_x(x0, x1, semi, S, alza, n, zb):
    """botte con l'asse lungo x, larga ±semi, da x0 a x1: y = semi sen(f), z = S + alza cos(f)"""
    f = _archi(n); Z = np.stack([S + alza * np.cos(f)] * 2, 0); Z[:, [0, -1]] = S
    return _solido(np.stack([np.full_like(f, x0), np.full_like(f, x1)], 0), np.stack([semi * np.sin(f)] * 2, 0), Z, zb)

def _botte_y(cx, semi, y0, y1, S, alza, n, zb):
    """botte con l'asse lungo y, larga ±semi intorno a cx, da y0 a y1"""
    f = _archi(n); Z = np.stack([S + alza * np.cos(f)] * 2, 0); Z[:, [0, -1]] = S
    return _solido(np.stack([cx + semi * np.sin(f)] * 2, 0), np.stack([np.full_like(f, y0), np.full_like(f, y1)], 0), Z, zb)

def _vela(cx, a_, S, alza, n):
    """la vela della cucina: z = S + alza cos(t) cos(p), x = cx + a sen(t), y = B sen(p); sul perimetro scende a S"""
    t = _archi(n); p = _archi(n)
    T, P = np.meshgrid(t, p, indexing="ij")
    Z = S + alza * np.cos(T) * np.cos(P); Z[0, :] = S; Z[-1, :] = S; Z[:, 0] = S; Z[:, -1] = S
    return _solido(cx + a_ * np.sin(T), B * np.sin(P), Z, S - 0.7)

def fai_volta(nome, n=40, fuori=0.03):
    x0, x1, S, alza = STANZE[nome]; cx = (x0 + x1) / 2; a_ = (x1 - x0) / 2; zb = S - 0.7
    xa, xb = x0 - fuori, x1 + fuori                                              # i muri hanno 3 cm di volta dietro
    if nome == "cantina":                                                        # botte con l'asse lungo x
        sol = [_botte_x(xa, xb, B, S, alza, n, zb)]
    elif nome == "sala":                                                         # crociera: due botti che si incrociano
        sol = [_botte_x(xa, xb, B, S, alza, n, zb), _botte_y(cx, a_, -B - fuori, B + fuori, S, alza, n, zb - 0.05)]
    else:                                                                        # cucina: la vela e quattro lunette
        sol = [_vela(cx, a_, S, alza, n),
               _botte_y(cx, 2.9, -B - fuori, B + fuori, S, 1.2, n, zb - 0.05),   # lunette nord e sud
               _botte_x(xa - 0.005, xb + 0.005, 2.1, S, 1.1, n, zb - 0.1)]       # lunette est e ovest
    ob = sol[0]
    for o in sol[1:]:
        md = ob.modifiers.new("unione", "BOOLEAN"); md.operation = "UNION"; md.solver = "EXACT"; md.object = o
        bpy.context.view_layer.objects.active = ob; bpy.ops.object.modifier_apply(modifier=md.name)
        me = o.data; bpy.data.objects.remove(o); bpy.data.meshes.remove(me)
    bm = bmesh.new(); bm.from_mesh(ob.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.z < 0.01], context="FACES")     # via fianchi e fondo
    bmesh.ops.reverse_faces(bm, faces=bm.faces)                                  # la volta si guarda da sotto
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.verts.ensure_lookup_table(); v = [tuple(p.co) for p in bm.verts]
    f = [tuple(q.index for q in fc.verts) for fc in bm.faces]
    bm.free(); me = ob.data; bpy.data.objects.remove(ob); bpy.data.meshes.remove(me)
    mat = {"cucina": "calce_volta", "sala": "calce_volta", "cantina": "tufo_volta"}[nome]
    pezzo(v, f, mat, "scritto", densita=0.75)
    pezzi[-1]["spigoli"] = 12      # spigoli vivi dove le facce si piegano più di 12 gradi: le vele e le lunette si incontrano netti

# ---- muri: un poligono per lato, con il bordo in alto che segue la volta, e le aperture
PIANO = {"N": lambda c, u, z: (u, c, z), "S": lambda c, u, z: (u, c, z), "E": lambda c, u, z: (c, u, z), "O": lambda c, u, z: (c, u, z)}
FUORI = {"N": (0, 1, 0), "S": (0, -1, 0), "E": (1, 0, 0), "O": (-1, 0, 0)}

def piano_muro(stanza, lato):
    x0, x1, S, _ = STANZE[stanza]
    c = {"N": B, "S": -B, "E": x1, "O": x0}[lato]
    return c, (lambda u, z: PIANO[lato](c, u, z))

def arco(u0, u1, imposta, freccia, n=14, chiuso_da=None):
    """bordo di un vano: dal piede sinistro su per lo stipite, l'arco, giù per lo stipite destro.
    chiuso_da = z del davanzale: allora è un anello chiuso (finestra) che parte dal davanzale"""
    s = (u1 - u0) / 2; R = (s * s + freccia * freccia) / (2 * freccia); cu = (u0 + u1) / 2; cy = imposta + freccia - R
    a0 = math.asin(min(1, s / R))
    curva = [(cu + R * math.sin(t), cy + R * math.cos(t)) for t in np.linspace(-a0, a0, n)]
    if chiuso_da is None: return [(u0, 0.0)] + curva + [(u1, 0.0)]
    return [(u0, chiuso_da)] + curva + [(u1, chiuso_da)]

APERTURE = []   # dict(lati=[(stanza, lato)], dentro, fuori, profondita, piede, imbotte, cornice)

def apertura(stanza, lato, dentro, fuori=None, altro=None, piede=True, imbotte="pietra", cornice=0.16):
    """un vano nel muro: dentro = bordo sul piano interno, fuori = sul piano esterno (strombatura: più stretto),
    altro = (stanza, lato) dall'altra parte del muro se è un passaggio fra due stanze"""
    APERTURE.append(dict(stanza=stanza, lato=lato, dentro=dentro, fuori=fuori or dentro, altro=altro, piede=piede,
                         imbotte=imbotte, cornice=cornice))

def fai_muro(stanza, lato, mat):
    c, P = piano_muro(stanza, lato)
    x0, x1, S, _ = STANZE[stanza]
    u0, u1 = (x0 - 0.02, x1 + 0.02) if lato in "NS" else (-B - 0.02, B + 0.02)
    mie = [a_ for a_ in APERTURE if (a_["stanza"], a_["lato"]) == (stanza, lato)] + \
          [a_ for a_ in APERTURE if a_["altro"] == (stanza, lato)]
    tacche = sorted([a_["dentro"] for a_ in mie if a_["piede"]], key=lambda p: p[0][0])
    buchi = [a_["dentro"] for a_ in mie if not a_["piede"]]
    anello = [(u0, 0.0)]
    for t in tacche: anello += t
    anello.append((u1, 0.0))
    # il bordo alto segue la volta: oltre ai 90 punti a passo fisso si campionano, agli stessi angoli della volta, gli archi
    # delle lunette e delle botti. Prima i 90 punti (8 cm) non vedevano il piede ripido delle lunette: il muro finiva
    # a gradini e la lunetta usciva dal muro con tacche sul filo d'imposta (D-109)
    cx = (x0 + x1) / 2
    semi = ({"cucina": [2.9, (x1 - x0) / 2], "sala": [(x1 - x0) / 2]}.get(stanza, []) if lato in "NS" else
            {"cucina": [2.1, B]}.get(stanza, [B]))
    centro = cx if lato in "NS" else 0.0
    fi = _archi(40)
    extra = [centro + sm * np.sin(fi) for sm in semi]
    us = np.concatenate([np.linspace(u1, u0, 90)] + extra)
    us = us[(us >= u0) & (us <= u1)]; us = np.unique(np.round(us, 6))[::-1]
    if lato in "NS": top = volta(stanza, us, np.full_like(us, c))
    else: top = volta(stanza, np.full_like(us, c), us)
    anello += [(float(u), float(z) + 0.04) for u, z in zip(us, top)]
    loops = [anello] + buchi
    tri = tessellate_polygon([[Vector((u, z, 0)) for u, z in L] for L in loops])
    tutti = [p for L in loops for p in L]
    v = [P(u, z) for u, z in tutti]
    dentro = tuple(-x for x in FUORI[lato])
    pezzo(v, [tuple(t) for t in tri], mat, (0, dentro))

def fai_aperture():
    for a_ in APERTURE:
        c, P = piano_muro(a_["stanza"], a_["lato"]); o = Vector(FUORI[a_["lato"]])
        d = a_["dentro"]; e = a_["fuori"]; k = len(d)
        Pin = lambda u, z: Vector(P(u, z)); Pout = lambda u, z: Vector(P(u, z)) + o * T
        # imbotte (spalle e intradosso): quadrilateri fra l'anello dentro e quello fuori
        v = [tuple(Pin(*p)) for p in d] + [tuple(Pout(*p)) for p in e]
        chiuso = not a_["piede"]
        f = [(i, i + 1, k + i + 1, k + i) for i in range(k - 1)]
        if chiuso: f.append((k - 1, 0, k, 2 * k - 1))
        else: f.append((k - 1, 0, k, 2 * k - 1))   # la soglia (dal piede destro al sinistro) chiude sotto
        uc = (min(p[0] for p in d) + max(p[0] for p in d)) / 2; zc = (min(p[1] for p in d) + max(p[1] for p in d)) / 2
        # la normale della prima faccia (spalla sinistra) deve guardare verso il centro del vano
        cen = Pin(uc, zc); f0 = (Vector(v[0]) + Vector(v[1])) / 2
        mats = [a_["imbotte"]] * len(f)
        if not chiuso: mats[-1] = "pietra"
        pezzo(v, f, mats, (0, tuple((cen - f0).normalized())), densita=1.1)
        # cornice di pietra sporgente intorno al vano, su ogni faccia dove c'è una stanza
        if a_["cornice"]:
            facce = [(a_["stanza"], a_["lato"], P, 1.0, d)]
            if a_["altro"]:
                c2, P2 = piano_muro(*a_["altro"]); facce.append((a_["altro"][0], a_["altro"][1], P2, -1.0, e))
            for st, la, PP, sg, anel in facce:
                fai_cornice(anel, PP, Vector(tuple(-x for x in FUORI[la])), a_["cornice"], not a_["piede"], (uc, zc))

def fai_cornice(anel, P, verso_stanza, larga, chiuso, centro, sporge=0.035):
    uc, zc = centro; k = len(anel); q = []
    for i in range(k):
        pa = np.array(anel[i - 1] if (i > 0 or chiuso) else anel[i]); pb = np.array(anel[(i + 1) % k] if (i < k - 1 or chiuso) else anel[i])
        t = pb - pa; t /= (np.linalg.norm(t) + 1e-9); n = np.array([t[1], -t[0]])
        p = np.array(anel[i]); rif = np.array([uc, min(p[1], zc)])
        if np.dot(n, p - rif) < 0: n = -n
        q.append(tuple(p + n * larga))
    d = verso_stanza * sporge
    A = [Vector(P(*p)) for p in anel]; Q = [Vector(P(*p)) for p in q]
    v = [tuple(x) for x in A] + [tuple(x) for x in Q] + [tuple(x + d) for x in A] + [tuple(x + d) for x in Q]
    f = []
    seg = range(k) if chiuso else range(k - 1)
    for i in seg:
        j = (i + 1) % k
        f.append((2 * k + i, 2 * k + j, 3 * k + j, 3 * k + i))      # faccia davanti
        f.append((k + i, k + j, 3 * k + j, 3 * k + i))              # fianco esterno
        f.append((i, j, 2 * k + j, 2 * k + i))                      # fianco interno (verso il vano)
    pezzo(v, f, "pietra", (0, tuple(verso_stanza)), densita=1.1)

def pavimento(nome, mat):
    x0, x1, _, _ = STANZE[nome]
    pezzo([(x0, -B, 0), (x1, -B, 0), (x1, B, 0), (x0, B, 0)], [(0, 1, 2, 3)], mat,
          (0, (0, 0, 1)), densita=1.5)

# ---- le aperture (misure scelte per la casa; dove serve, quelle del vecchio interni.glb)
apertura("cucina", "S", arco(-0.7, 0.7, 2.2, 0.35))                                        # la porta sul cortile
apertura("cucina", "E", arco(-0.7, 0.7, 1.85, 0.7), altro=("sala", "O"))                   # arco verso la sala
apertura("cucina", "O", arco(-0.65, 0.65, 1.7, 0.65), altro=("cantina", "E"))              # arco verso la cantina
apertura("cucina", "S", arco(-2.75, -1.65, 2.05, 0.15, chiuso_da=1.15), arco(-2.55, -1.85, 1.95, 0.1, chiuso_da=1.3),
         piede=False, imbotte="calce_volta", cornice=0)                                     # finestra sopra la pila
apertura("sala", "S", arco(5.9, 7.5, 2.05, 0.25, chiuso_da=0.7), arco(6.15, 7.25, 1.95, 0.15, chiuso_da=0.85),
         piede=False, imbotte="calce_volta", cornice=0)                                     # finestra strombata
apertura("cantina", "S", arco(-6.75, -5.85, 2.05, 0.12, chiuso_da=1.45), arco(-6.5, -6.1, 1.95, 0.08, chiuso_da=1.6),
         piede=False, imbotte="tufo", cornice=0)                                            # finestrella alta

for st, mat in (("cucina", "calce"), ("sala", "calce_sala"), ("cantina", "tufo")):
    for la in "NSEO": fai_muro(st, la, mat)
    fai_volta(st)
pavimento("cucina", "chianche"); pavimento("sala", "cementine"); pavimento("cantina", "battuto")
fai_aperture()

# ------------------------------------------------------------------ focolare (piano a 45 cm: ci posa il coperchio)
scatola(-1.0, 1.0, 1.9, B, 0, 0.45, "pietra", sopra="chianche", senza=("giu", "n"))
scatola(-1.02, 1.02, 1.87, 1.905, 0.38, 0.452, "pietra", senza=("giu",))                   # bordo del piano (a filo)
scatola(-1.05, -0.82, 1.95, B, 0.45, 1.80, "pietra_stipite", senza=("giu", "n"))            # stipiti
scatola(0.82, 1.05, 1.95, B, 0.45, 1.80, "pietra_stipite", senza=("giu", "n"))
scatola(-0.82, 0.82, B - 0.05, B, 0.45, 1.74, "pietra_fuoco", senza=("giu", "n", "e", "o"))      # fondo di lastre (D-68)
scatola(-1.18, 1.18, 1.87, B, 1.74, 1.80, "pietra", senza=("n",))                           # modanatura sotto la mensola
scatola(-1.27, 1.27, 1.80, B, 1.80, 1.98, "pietra", senza=("n",))                           # mensola
# cappa a calce: tronco di piramide dalla mensola fin dentro la volta (davanti e fianchi; dietro c'è il muro)
cb = [(-1.20, 1.84, 1.98), (1.20, 1.84, 1.98), (1.20, B, 1.98), (-1.20, B, 1.98)]
ct = [(-0.45, 2.42, 3.75), (0.45, 2.42, 3.75), (0.45, B, 3.75), (-0.45, B, 3.75)]
pezzo(cb + ct, [(0, 1, 5, 4), (1, 2, 6, 5), (3, 0, 4, 7)], "calce_volta", (0, (0, -1, 0.4)))
# treppiede di ferro sotto la pentola (centro 0,10 2,25; la pentola poggia a 62 cm)
PC = Vector((0.10, 2.25, 0))
for k in range(3):
    t = math.radians(60 + 120 * k); d = Vector((math.cos(t), math.sin(t), 0))
    p0 = PC + d * 0.145 + Vector((0, 0, 0.615)); p1 = PC + d * 0.205 + Vector((0, 0, 0.452))
    ax = (p1 - p0).normalized(); lat = ax.cross(Vector((0, 0, 1))).normalized() * 0.008; fr = ax.cross(lat).normalized() * 0.008
    vv = [p0 + lat + fr, p0 - lat + fr, p0 - lat - fr, p0 + lat - fr, p1 + lat + fr, p1 - lat + fr, p1 - lat - fr, p1 + lat - fr]
    pezzo([tuple(x) for x in vv], [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (0, 3, 2, 1), (4, 5, 6, 7)], "ferro", densita=0.6)
tornio([(0.138, 0.0), (0.155, 0.0), (0.155, 0.012), (0.138, 0.012), (0.138, 0.0)], tuple(PC + Vector((0, 0, 0.603))), "ferro", n=24, densita=0.6)
# ciocchi a raggiera sotto la pentola, anneriti in punta: nessuno verso il davanti (sporgerebbe oltre la pietra)
# né verso destra-davanti, dove la nonna posa il coperchio
for k, ang in enumerate((160, 215, 95, 20)):
    t = math.radians(ang); d = Vector((math.cos(t), math.sin(t), 0)); r = 0.045 + 0.01 * (k % 2)
    R = Matrix.Rotation(math.pi / 2, 3, "Y"); R = Matrix.Rotation(t, 3, "Z") @ R
    cen = PC + d * 0.26 + Vector((0, 0, 0.45 + r + 0.005))
    tornio([(0, -0.21), (r, -0.21), (r * 1.05, -0.1), (r, 0.12), (r * 0.8, 0.2), (0, 0.21)], tuple(cen), ["ciocco", "ciocco", "ciocco", "buio", "buio"],
           n=10, ruota=R, densita=0.8)

# ------------------------------------------------------------------ forno a cupola nell'angolo nord-ovest
FC = Vector((-2.7, 1.9, 0)); FA = math.radians(-59.7)       # bocca rivolta verso la postazione «forno»
scatola(-3.6, -1.9, 1.1, B, 0, 0.9, "pietra", sopra="chianche")
pezzi[-1]["taglio"] = "forno"
prof = [(0.74 * math.sqrt(max(0, 1 - (t / 0.76) ** 2)), 0.9 + t) for t in np.linspace(0, 0.76, 14)]
prof[-1] = (0.0, 0.9 + 0.76)
tornio(prof, (FC.x, FC.y, 0), "calce_volta", n=40)
pezzi[-1]["verso"] = (0, None)       # aperta sotto: si gira come il primo spicchio, che deve guardare in fuori
pezzi[-1]["fuori_da"] = (FC.x, FC.y, 0.9)
pezzi[-1]["taglio"] = "cupola"                            # davanti si buca dove passa la galleria della bocca (più giù)
Rb = Matrix.Rotation(FA - math.pi / 2, 3, "Z")               # +y locale = verso la bocca
def locb(x, y, z): return tuple(Vector((FC.x, FC.y, 0)) + Rb @ Vector((x, y, z)))
YB = 0.58                                                   # il muretto della bocca va da qui (dentro la cupola) a 0,80
vb = [locb(x, y, z) for (x, y, z) in [(-0.28, YB, 0.9), (0.28, YB, 0.9), (0.28, 0.80, 0.9), (-0.28, 0.80, 0.9),
                                      (-0.28, YB, 1.36), (0.28, YB, 1.36), (0.28, 0.80, 1.36), (-0.28, 0.80, 1.36)]]
pezzo(vb, [(1, 2, 6, 5), (3, 0, 4, 7), (4, 5, 6, 7)], "pietra", "scritto")
# la bocca vera (I3, 10/12): un arco scavato nel muretto della bocca, una galleria di 22 cm che entra nella cupola, e
# dentro il buio della camera di cottura. Il chiusino (oggetto della nonna) la chiude; aperto, si vede il pane sulla
# soglia (animazioni/scene_forno.py). Prima era un arco nero dipinto sulla faccia: da vicino si capiva.
bocca = arco(-0.17, 0.17, 1.10, 0.17, n=12, chiuso_da=0.95)   # soglia a filo della lastra davanti (0,95)
fronte = [(-0.28, 0.9), (0.28, 0.9), (0.28, 1.36), (-0.28, 1.36)]
tri = tessellate_polygon([[Vector((u, z, 0)) for u, z in L] for L in (fronte, bocca)])
for yb, verso in ((0.80, 1), (YB, -1)):          # la faccia della bocca e quella dietro (dentro la cupola), con il buco
    pezzo([locb(u, yb, z) for u, z in fronte + bocca], [tuple(t) for t in tri], "pietra", (0, tuple(Rb @ Vector((0, verso, 0)))))
# la galleria: la soglia (faccia 0, guarda in su) e le pareti dell'arco, da davanti (0,80) a dietro (YB)
vg, fg = [], [(0, 1, 2, 3)]
vg += [locb(-0.17, YB, 0.95), locb(0.17, YB, 0.95), locb(0.17, 0.80, 0.95), locb(-0.17, 0.80, 0.95)]
giro_arco = bocca                                   # dal piede sinistro, su, giù fino al piede destro (la soglia è la faccia 0)
for i in range(len(giro_arco) - 1):
    (u0, z0), (u1, z1) = giro_arco[i], giro_arco[i + 1]
    k = len(vg); vg += [locb(u0, 0.80, z0), locb(u1, 0.80, z1), locb(u1, YB, z1), locb(u0, YB, z0)]; fg.append((k, k + 1, k + 2, k + 3))
pezzo(vg, fg, "pietra", (0, (0, 0, 1)))
# la camera di cottura: una cupola più piccola, scura, con le facce verso dentro, e il suolo di cenere
prof_in = [(0.66 * math.sqrt(max(0, 1 - (t / 0.62) ** 2)), 0.951 + t) for t in np.linspace(0, 0.62, 10)]
prof_in[-1] = (0.0, 0.951 + 0.62)
tornio(prof_in, (FC.x, FC.y, 0), "buio", n=24)
pezzi[-1]["verso"] = (0, (-1, 0, 0))
pezzi[-1]["taglio"] = "cupola_in"                         # anche la camera scura si apre dove entra la galleria
tornio([(0.0, 0.952), (0.66, 0.952)], (FC.x, FC.y, 0), "buio", n=24)
pezzi[-1]["verso"] = (0, (0, 0, 1))
vb = [locb(x, y, z) for (x, y, z) in [(-0.32, 0.72, 0.9), (0.32, 0.72, 0.9), (0.32, 0.93, 0.9), (-0.32, 0.93, 0.9),
                                      (-0.32, 0.72, 0.95), (0.32, 0.72, 0.95), (0.32, 0.93, 0.95), (-0.32, 0.93, 0.95)]]
pezzo(vb, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)], "pietra", "scritto")
# legnaia sotto il piano del forno (il vano si scava dopo), con la legna a catasta; la fila di sotto tocca il pavimento
for r_, (x, z) in enumerate([(a_, b_) for b_ in (0.042, 0.142, 0.242, 0.342) for a_ in np.linspace(-3.08, -2.32, 6 - (b_ > 0.3))]):
    R = Matrix.Rotation(math.pi / 2, 3, "X")
    rr = 0.05 + 0.008 * math.sin(r_ * 2.3)
    if z < 0.05: z = rr      # fila di sotto: il centro sta a un raggio dal pavimento (ogni ciocco ha il suo raggio)
    tornio([(0, -0.22), (rr, -0.22), (rr, 0.22), (0, 0.22)], (x + 0.02 * math.sin(r_), 1.38, z), ["ciocco", "ciocco", "ciocco"],
           n=8, ruota=R, densita=0.5)

# ------------------------------------------------------------------ pila di pietra sotto la finestra (cucina, muro sud)
scatola(-2.7, -1.7, -B, -2.28, 0, 0.84, "pietra")
pezzi[-1]["taglio"] = "pila"

# ------------------------------------------------------------------ piattaia sul muro est della cucina
X1 = 3.6
for y0 in (1.05, 2.41):
    scatola(X1 - 0.26, X1, y0, y0 + 0.04, 1.0, 2.28, "legno", senza=("e",))
for z in (1.0, 1.42, 1.84):
    scatola(X1 - 0.25, X1, 1.09, 2.41, z, z + 0.03, "legno", senza=("e",))
    scatola(X1 - 0.26, X1 - 0.235, 1.09, 2.41, z + 0.07, z + 0.095, "legno")
scatola(X1 - 0.3, X1, 1.0, 2.5, 2.28, 2.33, "legno", senza=("e",))

# ------------------------------------------------------------------ appesi: peperoni, agli, pomodori (muro est, a sud)
def collana(x, y, z0, lungo, mat, n, r_el, l_el, forma):
    pezzo([(x - 0.004, y - 0.004, z0 - lungo), (x + 0.004, y - 0.004, z0 - lungo), (x + 0.004, y + 0.004, z0 - lungo), (x - 0.004, y + 0.004, z0 - lungo),
           (x - 0.004, y - 0.004, z0), (x + 0.004, y - 0.004, z0), (x + 0.004, y + 0.004, z0), (x - 0.004, y + 0.004, z0)],
          [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], "spago", "chiuso", densita=0.3)
    pezzi[-1]["verso"] = "scritto"
    for k in range(n):
        z = z0 - 0.05 - (lungo - 0.06) * k / max(1, n - 1); t = k * 2.4
        d = Vector((math.cos(t), math.sin(t), 0))
        if d.x > 0.3: d = Vector((-abs(d.x), d.y, 0)).normalized()          # non dentro il muro
        if forma == "punta":
            ax = (d + Vector((0, 0, -0.9))).normalized()
            R = ax.to_track_quat("Z", "Y").to_matrix()
            tornio([(0, 0), (r_el, 0.004), (r_el * 1.05, l_el * 0.3), (r_el * 0.6, l_el * 0.75), (0, l_el)],
                   tuple(Vector((x, y, z)) + d * 0.01), mat, n=7, ruota=R, densita=0.35)
        else:
            tornio([(0, -r_el), (r_el * 0.7, -r_el * 0.75), (r_el, 0), (r_el * 0.7, r_el * 0.8), (0, r_el * l_el)],
                   tuple(Vector((x, y, z)) + d * r_el * 0.9), mat, n=8, densita=0.35)

collana(3.52, -1.78, 2.36, 0.66, "peperone", 26, 0.016, 0.075, "punta")
collana(3.52, -1.45, 2.36, 0.58, "peperone", 22, 0.015, 0.07, "punta")
collana(3.52, -2.12, 2.36, 0.48, "aglio", 12, 0.032, 1.25, "tondo")
collana(3.52, -1.12, 2.30, 0.36, "pomodoro", 14, 0.022, 1.0, "tondo")
for y in (-1.78, -1.45, -2.12, -1.12):
    scatola(3.54, 3.6, y - 0.006, y + 0.006, 2.35, 2.37, "ferro", senza=("e",), densita=0.3)

# ------------------------------------------------------------------ capase, orcio, capasone, damigiana
def capasa(x, y, s=1.0, sopra="smalto", sotto="terracotta"):
    p = [(0, 0), (0.12, 0), (0.15, 0.03), (0.2, 0.15), (0.22, 0.28), (0.2, 0.4), (0.14, 0.49), (0.105, 0.53), (0.118, 0.56),
         (0.104, 0.575), (0.07, 0.575), (0, 0.575)]
    p = [(r * s, z * s) for r, z in p]
    mats = [sotto] * 4 + [sopra] * 7
    tornio(p, (x, y, 0), mats, n=28)

capasa(-1.45, 2.42, 0.95)                                         # cucina, fra forno e focolare
tornio([(0, 0), (0.14, 0), (0.2, 0.08), (0.27, 0.3), (0.26, 0.48), (0.18, 0.64), (0.13, 0.7), (0.15, 0.74), (0.12, 0.76), (0, 0.76)],
       (3.18, -2.42, 0), "terracotta", n=28)                       # orcio nell'angolo vicino alla porta
capasa(-6.05, 2.3, 1.65, sopra="smalto_verde")                    # capasone della cantina
capasa(-4.55, -2.33, 0.8)
tornio([(0, 0), (0.17, 0), (0.22, 0.08), (0.23, 0.22), (0.19, 0.34), (0.06, 0.42), (0.035, 0.44), (0.035, 0.53), (0.045, 0.55), (0, 0.55)],
       (-4.32, 2.38, 0), ["vimini"] * 5 + ["vetro_verde"] * 4, n=24)                          # damigiana impagliata
# gancio del prosciutto: un ferro dalla volta
scatola(-8.16, -8.14, 1.29, 1.31, 2.88, 3.75, "ferro", densita=0.3)

# ------------------------------------------------------------------ ante della porta (verde come le persiane fuori)
for sg in (-1, 1):
    h = Vector((sg * 0.67, -2.86, 0)); d = Vector((sg * math.cos(math.radians(75)), math.sin(math.radians(75)), 0))
    lat = Vector((-d.y, d.x, 0)) * 0.025
    vv = [h - lat, h + lat, h + lat + d * 0.64, h - lat + d * 0.64]
    vv = [p + Vector((0, 0, z)) for z in (0.0, 2.18) for p in vv]     # il bordo basso tocca il pavimento (prima 2 cm sospeso)
    pezzo([tuple(x) for x in vv], [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], "verde")

# ------------------------------------------------------------------ telai delle finestre e inferriata
def telaio(u0, u1, z0, z1, y, croce=True):
    w = 0.05
    for (a0, a1, b0, b1) in [(u0, u0 + w, z0, z1), (u1 - w, u1, z0, z1), (u0 + w, u1 - w, z0, z0 + w), (u0 + w, u1 - w, z1 - w, z1)]:
        scatola(a0, a1, y - 0.03, y + 0.03, b0, b1, "verde", densita=0.6)
    if croce:
        um = (u0 + u1) / 2; zm = z0 + (z1 - z0) * 0.55
        scatola(um - 0.02, um + 0.02, y - 0.025, y + 0.025, z0 + w, z1 - w, "verde", densita=0.6)
        scatola(u0 + w, u1 - w, y - 0.025, y + 0.025, zm - 0.02, zm + 0.02, "verde", densita=0.6)
telaio(-2.54, -1.86, 1.31, 1.98, -3.06)
telaio(6.16, 7.24, 0.86, 2.06, -3.06)
for u in (-6.4, -6.3, -6.2):
    scatola(u - 0.012, u + 0.012, -3.1, -3.076, 1.6, 2.0, "ferro", densita=0.3)

# ------------------------------------------------------------------ sovrapposizioni (16/12/2026, D-93)
# Nessun oggetto sospeso né dentro un altro. La pignata stava sul piano della credenza con la forma di formaggio che
# le entrava dentro: ora sta a terra davanti alla credenza, e il formaggio resta sul piano. Il paiolo stava sul bordo
# arrotondato della mensola, che non ha ripiano: ora sta a terra accanto alla mensola.
def posa_a_terra(nome, x, y):
    """porta la base dell'oggetto a terra (z 0), con il centro del suo ingombro in (x, y)"""
    bpy.context.view_layer.update()
    mn, mx = _ingombro(nome); cp = (mn + mx) / 2
    _sposta(nome, Vector((x - cp.x, y - cp.y, -mn.z)))
posa_a_terra("pignata", -3.2, -0.35)
posa_a_terra("paiolo_rame", 3.25, -0.95)
# la botte con gli agrumi (accessorio di Davide) scendeva 5 cm sotto il pavimento della cantina: si alza, senza spostarla
bpy.context.view_layer.update()
_mn, _mx = _ingombro("botte_agrumi"); _sposta("botte_agrumi", Vector((0, 0, -_mn.z)))
bpy.context.view_layer.update()

# ------------------------------------------------------------------ B9: arredi e dettagli per stanza (16/12/2026, D-90)
# Piccoli oggetti fatti qui, senza modelli di terzi: sono pezzi dell'oggetto «casa», quindi cotti nella stessa
# tessitura e senza una chiamata di disegno in più (la vista del tavolo è ferma a 22 chiamate, tetto 22,05).
# Coordinate di Blender: x come nel gioco, y = -z del gioco. Niente sul tavolo, sul piano del focolare, né su
# pentola, tagliere, piatti e brocca: li usano le animazioni (animazioni/*.py) e i TOCCO_*.

def b9_erbe(x, y, z0, lungo, n=13):
    """mazzo di erbe secche (origano, rosmarino, alloro) appeso a un chiodo, che pende da un cordino fino alla volta:
    rametti di spago legati in cima con uno spago, coperti di foglie piatte e sottili di un verde spento (D-109).
    Prima ogni foglia era un tornio a 4 lati da 8 cm: sembrava una nuvola di gemme. Ora sono lenti piatte (8 triangoli)."""
    scatola(x - 0.006, x + 0.006, y - 0.006, y + 0.006, z0, z0 + 0.05, "ferro", densita=0.3)
    # cordino dal chiodo alla volta: la volta della cucina in quel punto, +2 cm per entrare nella superficie
    cima = float(volta("cucina", x, y)) + 0.02 - (z0 + 0.05)
    tornio([(0, 0), (0.004, 0), (0.004, cima), (0, cima)], (x, y, z0 + 0.05), "spago", n=4, densita=0.4)
    # legatura: un giro di spago sui gambi, 6 cm sotto il chiodo (i gambi partono tutti da qui)
    tornio([(0, 0), (0.017, 0), (0.017, 0.035), (0, 0.035)], (x, y, z0 - 0.075), "spago", n=8, densita=0.4)
    caso = lambda k: (math.sin(k * 12.9898) * 43758.5453) % 1.0     # numeri fissi, sempre gli stessi a ogni cottura
    V = []; F = []
    for k in range(n):
        a = 2 * math.pi * k / n + 0.4
        tilt = 0.10 + 0.07 * (k % 4)
        d = Vector((math.cos(a) * math.sin(tilt), math.sin(a) * math.sin(tilt), -math.cos(tilt)))
        base = Vector((x, y, z0 - 0.04))
        L = lungo * (0.80 + 0.2 * caso(k + 1))
        tornio([(0, 0), (0.003, 0), (0.003, L), (0, L)], tuple(base), "spago", n=4,
               ruota=d.to_track_quat("Z", "Y").to_matrix(), densita=0.4)
        perp = Vector((-d.y, d.x, 0)).normalized(); perp2 = d.cross(perp).normalized()
        for m in range(11):
            t = 0.22 + 0.78 * (m + caso(k * 31 + m)) / 11
            ang = 2 * math.pi * (m * 0.382 + caso(k + 7 * m))                          # giro intorno al gambo
            fuori = perp * math.cos(ang) + perp2 * math.sin(ang)
            ax = (d * 0.55 + fuori * 0.75 + Vector((0, 0, -0.25))).normalized()       # foglia che si stacca dal gambo
            lat = ax.cross(Vector((0, 0, 1)))
            if lat.length < 1e-3: lat = perp
            lat.normalize()
            lf = 0.022 + 0.016 * caso(k * 17 + m); wf = 0.005 + 0.004 * caso(k * 5 + m * 3)
            p = base + d * (L * t)
            nor = ax.cross(lat).normalized() * 0.0007                                    # spessore: poco meno di 1,5 mm
            q = [p, p + ax * lf * 0.4 + lat * wf, p + ax * lf, p + ax * lf * 0.4 - lat * wf]
            o = len(V); V += [tuple(c) for c in q] + [tuple(p + ax * lf * 0.4 + nor), tuple(p + ax * lf * 0.4 - nor)]
            F += [(o, o + 1, o + 4), (o + 1, o + 2, o + 4), (o + 2, o + 3, o + 4), (o + 3, o, o + 4),
                  (o + 1, o, o + 5), (o + 2, o + 1, o + 5), (o + 3, o + 2, o + 5), (o, o + 3, o + 5)]
    pezzo(V, F, "erba_secca", "chiuso", 0.4)

def b9_vaso(x, y, z0, r, h, mat):
    """vaso di conserva: profilo a spalla, senza coperchio (il coperchio di tela non si vede dalla stanza)"""
    tornio([(0, 0), (r * 0.8, 0), (r, h * 0.35), (r * 0.95, h * 0.75), (r * 0.7, h * 0.9), (r * 0.6, h), (0, h)],
           (x, y, z0), mat, n=20, densita=0.6)

def b9_fiasco(x, y, z0):
    """fiasco impagliato: corpo di vimini, collo di vetro verde"""
    tornio([(0, 0), (0.05, 0), (0.06, 0.07), (0.05, 0.16), (0.02, 0.2), (0.012, 0.23), (0.012, 0.3), (0, 0.3)],
           (x, y, z0), ["paglia"] * 4 + ["vetro_verde"] * 3, n=12, densita=0.6)

def b9_cassetta(x0, x1, y0, y1, z0, h=0.22):
    """cassetta di legno a doghe con nove bottiglie verdi dentro"""
    scatola(x0, x1, y0, y0 + 0.02, z0, z0 + h, "legno", densita=0.6)
    scatola(x0, x1, y1 - 0.02, y1, z0, z0 + h, "legno", densita=0.6)
    scatola(x0, x0 + 0.02, y0, y1, z0, z0 + h, "legno", densita=0.6)
    scatola(x1 - 0.02, x1, y0, y1, z0, z0 + h, "legno", densita=0.6)
    scatola(x0, x1, y0, y1, z0, z0 + 0.02, "legno", densita=0.6)
    for ix in (0.15, 0.35, 0.55):
        for iy in (0.15, 0.35, 0.55):
            tornio([(0, 0), (0.032, 0), (0.034, 0.1), (0.03, 0.16), (0.012, 0.2), (0.01, 0.3), (0, 0.3)],
                   (x0 + ix, y0 + iy, z0 + 0.02), "vetro_verde", n=8, densita=0.5)

# 1. cucina: mazzo di erbe appeso alla volta sopra il piano del tavolo (x da -1,35 a 1,35, y da -0,69 a 0,29: D-100; prima
# pendeva 21 cm oltre il bordo sud, sul passaggio della nonna)
b9_erbe(-0.9, -0.25, 2.62, 0.55)
# 2. cucina: mensola sul muro sud, a est della porta, con tre vasi di conserva
scatola(2.5, 3.4, -2.8, -2.55, 1.5, 1.53, "legno", senza=("s",), densita=0.6)
b9_vaso(2.75, -2.66, 1.53, 0.085, 0.22, "terracotta")
b9_vaso(3.05, -2.66, 1.53, 0.07, 0.17, "terracotta")
b9_vaso(3.2, -2.64, 1.53, 0.065, 0.14, "smalto")
# 3. cucina: zerbino davanti alla porta e scopa di saggina appoggiata alla parete, a ovest della porta
scatola(-0.6, 0.6, -2.62, -2.3, 0, 0.025, "stuoia", densita=0.6)     # fino a -2,3: la sosta della porta è a -2,2
# la scopa sta inclinata di 12° con la cima sul muro sud (D-100): prima era dritta a 35 cm dal muro e non si appoggiava a niente.
# Ruota intorno a x (la cima va verso -y, il muro); il bordo basso della testa tocca il pavimento (raggio 6 cm × sen 12°)
# e la cima del manico (1,38 m dalla testa) arriva a 4 mm dal muro, a 1,36 m da terra.
_inc = math.radians(12); _Rs = Matrix.Rotation(_inc, 3, "X"); _bs = Vector((-1.3, -2.5, 0.06 * math.sin(_inc)))
tornio([(0, 0), (0.06, 0), (0.075, 0.14), (0.05, 0.3), (0, 0.3)], tuple(_bs), "vimini", n=10, ruota=_Rs, densita=0.6)
tornio([(0, 0), (0.011, 0), (0.011, 1.1), (0, 1.1)], tuple(_bs + _Rs @ Vector((0, 0, 0.28))), "legno", n=6, ruota=_Rs, densita=0.6)
# 4. focolare: catasta di legna sul pavimento, a est del camino, contro il muro nord (fuori dalla sosta della nonna)
for (x, y, z) in [(2.35, 2.43, 0.06), (2.55, 2.43, 0.06), (2.75, 2.43, 0.06), (2.95, 2.43, 0.06),
                  (2.45, 2.43, 0.126), (2.65, 2.43, 0.126), (2.85, 2.43, 0.126)]:   # quelli di sopra posano nel vallo tra due di sotto
    tornio([(0, -0.25), (0.06, -0.25), (0.06, 0.25), (0, 0.25)], (x, y, z), "ciocco", n=8,
           ruota=Matrix.Rotation(math.pi / 2, 3, "X"), densita=0.5)     # ciocchi lungo y, come la legnaia: una catasta, non due sbarre
# 5. cantina: mensola di legno sul muro nord con quattro fiaschi impagliati
scatola(-6.9, -5.1, 2.42, 2.8, 2.0, 2.04, "legno", senza=("n",), densita=0.6)
for x in (-6.6, -6.25, -5.9, -5.55):
    b9_fiasco(x, 2.6, 2.04)
# 6. cantina: due cassette di bottiglie vuote, a est, sul pavimento
b9_cassetta(-4.9, -4.2, 0.45, 1.15, 0)
b9_cassetta(-4.9, -4.2, 1.2, 1.9, 0)
# 7. sala: tappeto di fibra sotto il tavolo e le sedie (sul pavimento di cementine)
scatola(5.2, 8.2, -1.2, 1.2, 0, 0.012, "tappeto", densita=0.5)
# cornice di terracotta larga 10 cm, appena rialzata (la revisione: il tappeto non si leggeva come tale)
scatola(5.2, 8.2, -1.2, -1.1, 0.012, 0.02, "terracotta", densita=0.5)
scatola(5.2, 8.2, 1.1, 1.2, 0.012, 0.02, "terracotta", densita=0.5)
scatola(5.2, 5.3, -1.1, 1.1, 0.012, 0.02, "terracotta", densita=0.5)
scatola(8.1, 8.2, -1.1, 1.1, 0.012, 0.02, "terracotta", densita=0.5)

# 8. sala: un ripiano di legno al muro, sopra il mobile dei ricordi, che ha il bordo arrotondato e nessun piano in alto:
# cittadella e piazza stavano in aria, ora posano sul ripiano (D-93)
scatola(8.98, 9.40, -1.25, -0.75, 1.12, 1.145, "legno", densita=0.6)
bpy.context.view_layer.update()
for _n in ("ricordo_cittadella-deserto", "ricordo_piazza-vizinada"):
    _mn, _mx = _ingombro(_n); _sposta(_n, Vector((0, 0, 1.145 - _mn.z)))

# ------------------------------------------------------------------ dettagli della cucina e del focolare (16/12/2026, D-97)
# Oggetti piccoli, a terra o appesi al muro: nessuno sul piano del focolare, né sulle postazioni ST_* né sui loro passaggi.
def d97_secchio(x, y):
    """secchio di legno con due cerchi di ferro, a terra accanto allo stipite: si allarga verso l'alto"""
    def r_(z):
        return 0.12 + 0.03 * z / 0.25
    tornio([(0, 0), (0.12, 0), (0.15, 0.25), (0.14, 0.255), (0, 0.255)], (x, y, 0), "legno", n=12, densita=0.6)
    for z in (0.045, 0.205):                       # i cerchi stanno sulla doga, non fuori
        tornio([(r_(z) - 0.004, 0), (r_(z) + 0.006, 0), (r_(z) + 0.006, 0.008), (r_(z) - 0.004, 0.008)],
               (x, y, z), "ferro", n=12, densita=0.3)

def d97_soffietto(x, z):
    """soffietto da fuoco appeso a un chiodo sul muro nord, di taglio (D-100: prima era una scatola piatta, col beccuccio che
    puntava nella stanza): due assi a goccia, larghe in alto e strette verso il beccuccio, il cuoio a pieghe fra le assi,
    il manico in cima e il beccuccio di ferro in basso. z = il bordo basso delle assi; l'asse di dietro tocca il muro."""
    r1, r2, d = 0.03, 0.095, 0.17                    # raggi dei due archi della goccia (stretto in basso, largo in alto) e distanza dei centri
    v1 = z + r1; v2 = v1 + d; vc = v1 + d / 2
    sn = (r1 - r2) / d; be = math.atan2(sn, math.sqrt(1 - sn * sn))          # le due tangenti comuni ai due archi
    goccia = [(r2 * math.cos(a), v2 + r2 * math.sin(a)) for a in (be + (math.pi - 2 * be) * k / 12 for k in range(13))]
    goccia += [(r1 * math.cos(a), v1 + r1 * math.sin(a)) for a in (math.pi - be + (math.pi + 2 * be) * k / 5 for k in range(6))]
    def prisma(k, w0, w1, mat):
        """la goccia scalata di k intorno al suo centro, fra le distanze w0 e w1 dal muro, in metri (i coperchi sono a ventaglio)"""
        n = len(goccia)
        v = [(x + k * s, B - w, vc + k * (q - vc)) for w in (w0, w1) for s, q in goccia]
        f = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        f += [(0, i, i + 1) for i in range(1, n - 1)] + [(n, n + i + 1, n + i) for i in range(1, n - 1)]
        pezzo(v, f, mat, "chiuso", 0.6)
    prisma(1.0, 0, 0.018, "legno")                                       # asse di dietro, sul muro
    for i, k in enumerate((0.94, 0.86, 0.94, 0.86, 0.94)):               # il cuoio: tre pieghe in fuori e due in dentro
        prisma(k, 0.018 + 0.0068 * i, 0.018 + 0.0068 * (i + 1), "buio")
    prisma(1.0, 0.052, 0.07, "legno")                                    # asse davanti, a 7 cm dal muro
    tornio([(0, 0), (0.016, 0), (0.0145, 0.02), (0.008, 0.1), (0.0065, 0.115), (0, 0.115)], (x, B - 0.035, z + 0.008), "ferro", n=8,
           ruota=Matrix.Rotation(math.pi, 3, "X"), densita=0.5)          # il beccuccio, in basso fra le due assi, punta giù
    scatola(x - 0.014, x + 0.014, B - 0.018, B, v2 + r2 - 0.012, v2 + r2 + 0.085, "legno", senza=("n",), densita=0.6)   # il manico, nel piano dell'asse di dietro
    scatola(x - 0.006, x + 0.006, B - 0.024, B - 0.018, v2 + r2 + 0.052, v2 + r2 + 0.064, "ferro", densita=0.3)       # la testa del chiodo

def d97_mestolo(x, z, lungo, r_coppa):
    """mestolo o cucchiaio di legno appeso con un chiodo al muro nord: manico verticale e coppa in fondo"""
    Y0 = B - 0.07                                  # il centro sta a 7 cm dal muro: la coppa non entra nel muro
    scatola(x - 0.005, x + 0.005, Y0, B, z - 0.01, z + 0.01, "ferro", densita=0.3)                # chiodo
    tornio([(0, 0), (0.009, 0), (0.009, lungo), (0, lungo)], (x, Y0, z - lungo), "legno", n=8, densita=0.5)
    tornio([(0, 0), (r_coppa, 0), (r_coppa * 1.05, 0.025), (r_coppa * 0.9, 0.035), (0, 0.035)],
           (x, Y0, z - lungo - 0.035), "legno", n=12, densita=0.5)

def d97_sacco(x, y):
    """sacco di farina a terra in un angolo: tela chiusa in cima con un giro di spago"""
    tornio([(0, 0), (0.17, 0), (0.2, 0.12), (0.17, 0.28), (0.09, 0.36), (0.06, 0.4), (0, 0.4)], (x, y, 0), "stuoia",
           n=14, densita=0.6)
    # giro di spago sul collo del sacco: il sacco qui è largo da 8,9 a 7,7 cm di raggio, il giro lo supera
    tornio([(0.07, 0.362), (0.094, 0.362), (0.094, 0.378), (0.07, 0.378)], (x, y, 0), "spago", n=12, densita=0.4)

d97_secchio(1.45, 2.42)
d97_soffietto(1.3, 1.12)                           # a est dello stipite (1,05) e a 18 cm dal paiolo appeso (D-100: era a 2 cm)
d97_mestolo(-1.5, 1.62, 0.30, 0.045)
d97_mestolo(-1.72, 1.6, 0.24, 0.035)               # cucchiaio di legno
# sacco e orcio stavano dentro la credenza (che occupa x da -3,46 a -2,91, y da -1,9 a -0,7): ora stanno nell'angolo sud-ovest, a
# terra e contro i muri (D-100). Il sacco a 7 cm dal muro ovest e a 5 dal sud; l'orcio a 4 cm dalla fine della credenza e a 9 cm dal sacco
d97_sacco(-3.33, -2.55)
b9_vaso(-3.38, -2.1, 0, 0.16, 0.42, "terracotta")
# quadretto sul muro est, nell'angolo sud-est (l'arco verso la sala è a y -0,7..0,7, la piattaia a nord)
scatola(3.56, 3.6, -2.70, -2.30, 1.20, 1.50, "legno", densita=0.6)
scatola(3.552, 3.56, -2.66, -2.34, 1.24, 1.46, "smalto", densita=0.5)

# ------------------------------------------------------------------ dettagli della sala (16/12/2026, D-98)
# Sul muro sud, a ovest e a est della finestra; a terra e sul banco liberi, lontano dalle postazioni ST_*.
def d98_crocifisso(x, z):
    """crocifisso di legno appeso al muro sud, due centimetri fuori dal muro"""
    y = -B + 0.02
    scatola(x - 0.01, x + 0.01, y - 0.02, y, z - 0.17, z + 0.17, "legno", densita=0.6)      # asta
    scatola(x - 0.08, x + 0.08, y - 0.02, y, z + 0.06, z + 0.08, "legno", densita=0.6)      # braccia

def d98_orologio(x, z):
    """orologio da muro: cassa di legno, quadrante smaltato e lancette di ferro"""
    R = Matrix.Rotation(-math.pi / 2, 3, "X")              # il disco guarda la stanza (+y)
    tornio([(0, 0), (0.15, 0), (0.15, 0.04), (0, 0.04)], (x, -B, z), "legno", n=24, ruota=R, densita=0.6)
    tornio([(0, 0), (0.125, 0), (0.125, 0.005), (0, 0.005)], (x, -B + 0.04, z), "smalto", n=24, ruota=R, densita=0.5)
    scatola(x - 0.004, x + 0.004, -B + 0.043, -B + 0.053, z - 0.005, z + 0.06, "ferro", densita=0.3)      # ora
    scatola(x - 0.003, x + 0.085, -B + 0.043, -B + 0.053, z - 0.003, z + 0.003, "ferro", densita=0.3)     # minuti

def d98_lampada(x, y, z0):
    """lampada a petrolio sul banco: base di ferro, serbatoio smaltato, cupola di vetro verde"""
    tornio([(0, 0), (0.05, 0), (0.05, 0.02), (0, 0.02)], (x, y, z0), "ferro", n=12, densita=0.4)
    tornio([(0, 0.02), (0.035, 0.02), (0.04, 0.1), (0.03, 0.13), (0, 0.13)], (x, y, z0), "smalto", n=16, densita=0.5)
    tornio([(0.02, 0.13), (0.03, 0.13), (0.03, 0.22), (0.02, 0.22)], (x, y, z0), "vetro_verde", n=12, densita=0.4)

def cesto_pieno(x, y, frutto, mat, fondo=0.05):
    """cesto di vimini aperto con la frutta a mucchio dentro (D-100: prima i frutti, a dieci lati, stavano su un coperchio piatto):
    la parete di fuori, il bordo, la parete di dentro fino al fondo; sul fondo sette frutti a 7,5 cm l'uno dall'altro,
    tre nei vani sopra, uno in cima. frutto = profilo di rotazione del frutto, alto circa 7 cm.
    fondo = quota del fondo di dentro (5 cm). D-106: per l'aglio, che è basso, sale a 10 cm (come un letto di paglia sul
    fondo) e il mucchio sale con lui, così da fuori si vede sopra il bordo (21 cm) invece del solo bulbo in cima"""
    r_in = 0.115 + (0.147 - 0.115) * (fondo - 0.05) / (0.21 - 0.05)      # la parete di dentro scende da 0,147 a 0,115 fra 21 e 5 cm
    tornio([(0, 0), (0.12, 0), (0.16, 0.2), (0.162, 0.21), (0.147, 0.21), (r_in, fondo), (0, fondo)], (x, y, 0), "vimini", n=16, densita=0.6)
    a = 0.075
    posti = [(0, 0, fondo)] + [(a * math.cos(t), a * math.sin(t), fondo) for t in (0.2 + k * math.pi / 3 for k in range(6))]
    posti += [(0.0433 * math.cos(t), 0.0433 * math.sin(t), fondo + 0.055) for t in (0.2 + math.pi / 6 + k * 2 * math.pi / 3 for k in range(3))]
    posti.append((0, 0, fondo + 0.11))
    for dx, dy, z in posti:
        tornio(frutto, (x + dx, y + dy, z), mat, n=14, densita=0.5)

def d98_cesto(x, y):
    """cesto di vimini a terra, aperto, pieno di pomodori"""
    r = 0.035                                      # il pomodoro è una sfera: sette punti sul mezzo giro
    cesto_pieno(x, y, [(r * math.sin(t), r - r * math.cos(t)) for t in (k * math.pi / 6 for k in range(7))], "pomodoro")

d98_crocifisso(4.9, 1.65)            # muro sud, a ovest della finestra
d98_orologio(8.2, 1.75)              # muro sud, a est della finestra
d98_lampada(8.9 + PANCA_DX, 1.5, 0.481)   # sul sedile della panca dell'angolo nord-est (sedile a 48,2 cm, misurato con un raggio dall'alto: D-100), si sposta con lei (D-106)
d98_cesto(8.0, -1.9)                 # a terra, nell'angolo sud-est

# ------------------------------------------------------------------ dettagli della cantina (16/12/2026, D-99)
# Lo spazio libero è poco: il tino sta sul pavimento a ovest, lontano da ST_cantina; il rastrello è appeso al muro sud,
# e il cesto sta a terra accanto all'arco verso la cucina, fuori dal passaggio.
def d99_tino(x, y):
    """tino di legno con due cerchi di ferro, a terra nell'angolo ovest: si allarga verso il centro"""
    tornio([(0, 0), (0.26, 0), (0.29, 0.5), (0.28, 0.51), (0, 0.51)], (x, y, 0), "legno", n=16, densita=0.6)
    for z in (0.12, 0.38):                         # i cerchi stanno sulle doghe, appena fuori
        r = 0.26 + 0.06 * z
        tornio([(r - 0.004, 0), (r + 0.006, 0), (r + 0.006, 0.01), (r - 0.004, 0.01)], (x, y, z), "ferro", n=16, densita=0.3)

def d99_rastrello(x, z):
    """rastrello appeso al muro sud con la testa in basso: manico di legno, traversa e denti di ferro, tutti contro il muro"""
    y0, y1 = -B, -B + 0.04
    scatola(x - 0.02, x + 0.02, y0, y1, z + 0.0, z + 0.85, "legno", densita=0.6)                      # manico
    scatola(x - 0.09, x + 0.09, y0, y1, z - 0.05, z + 0.0, "legno", densita=0.6)                     # traversa
    for dx in (-0.08, -0.04, 0.0, 0.04, 0.08):                                                      # denti
        scatola(x + dx - 0.004, x + dx + 0.004, y0, y1, z - 0.17, z - 0.05, "ferro", densita=0.3)

def d99_aglio_cesto(x, y):
    """cesto di vimini aperto con le teste d'aglio a mucchio dentro: bulbo con il collo stretto in cima"""
    cesto_pieno(x, y, [(0, 0), (0.014, 0.002), (0.028, 0.011), (0.036, 0.027), (0.033, 0.044), (0.019, 0.056), (0.007, 0.065),
                       (0.0045, 0.074), (0, 0.078)], "aglio", fondo=0.10)

d99_tino(-7.9, 0.85)                  # a terra, nell'angolo ovest, tra il mobile a nord e lo sgabello a sud
d99_rastrello(-4.3, 0.9)              # muro sud, a est della finestra
d99_aglio_cesto(-4.4, -1.15)          # a terra, accanto all'arco verso la cucina

# ------------------------------------------------------------------ il fondo della cesta di vimini (D-106)
# La cesta aperta accanto alla legna (wicker_basket_01, Poly Haven) ha il fondo a trama larga: fra le strisce si vede il
# pavimento chiaro, a macchie bianche, e da lontano fa moiré. Non è alfa né mipmap: il materiale è opaco, sono buchi veri
# della geometria (3.500 facce sfoltite a suo tempo). Sotto la trama metto un fondo pieno, scuro come le strisce (stuoia):
# è un pezzo della casa, quindi nessuna chiamata di disegno in più. Segue la posizione e la rotazione della cesta (22,9°).
def d106_fondo_cesta(hx=0.158, hy=0.118, h=0.006):
    """scatola ruotata: mezze misure sotto la trama (34,6 x 26,4 cm la trama sotto i 2 cm) meno 1 cm di margine, alta h"""
    cesta = bpy.data.objects["wicker_basket_01"]; c = cesta.matrix_world.translation
    R = Matrix.Rotation(cesta.matrix_world.to_euler().z, 3, "Z")
    v = [tuple(Vector((c.x, c.y, 0)) + R @ Vector((sx * hx, sy * hy, z))) for z in (0, h) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    pezzo(v, [(4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], "stuoia", "scritto", 0.5)    # senza il fondo: sta a terra

d106_fondo_cesta()

# ------------------------------------------------------------------ dai pezzi alle maglie
def crea(nome, p):
    me = bpy.data.meshes.new(nome); me.from_pydata(p["v"], [], p["f"])
    for m in ORDINE: me.materials.append(M[m])
    for i, poly in enumerate(me.polygons): poly.material_index = ORDINE.index(p["m"][i])
    ob = bpy.data.objects.new(nome, me); bpy.context.collection.objects.link(ob)
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    vs = p["verso"]
    if vs == "chiuso":
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    elif vs == "scritto_rev":
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    elif vs != "scritto":
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.faces.ensure_lookup_table(); f0 = bm.faces[0]; f0.normal_update()
        if p.get("fuori_da"):
            voluto = f0.calc_center_median() - Vector(p["fuori_da"])
        else:
            voluto = Vector(vs[1])
        if f0.normal.dot(voluto) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    if p.get("spigoli"):
        # spigoli vivi: shade_smooth_by_angle (34°) rispetta quelli già segnati. Così sulle volte la piega da 12 a 34 gradi
        # fra una vela e una lunetta non si sfuma sui triangoli lunghi vicini
        bm.normal_update()
        for e in bm.edges:
            if len(e.link_faces) == 2 and e.calc_face_angle(0.0) > math.radians(p["spigoli"]): e.smooth = False
    bm.to_mesh(me); bm.free()
    at = me.attributes.new("densita", "FLOAT", "FACE"); at.data.foreach_set("value", [p["densita"]] * len(me.polygons))
    if p.get("spigoli"):     # le volte: si srotolano a parte (vedi «un oggetto solo, UV, cottura»)
        av = me.attributes.new("volta", "FLOAT", "FACE"); av.data.foreach_set("value", [1.0] * len(me.polygons))
    if p.get("decima"):
        md = ob.modifiers.new("decima", "DECIMATE"); md.ratio = p["decima"]; md.use_collapse_triangulate = True
        bpy.context.view_layer.objects.active = ob; bpy.ops.object.modifier_apply(modifier=md.name)
    return ob

oggetti = [crea(f"c{i}", p) for i, p in enumerate(pezzi)]

def scava(bersaglio, prismi):
    cut = []
    for (x0, x1, y0, y1, z0, z1) in prismi:
        me = bpy.data.meshes.new("t"); bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0); bm.to_mesh(me); bm.free()
        o = bpy.data.objects.new("taglio", me); bpy.context.collection.objects.link(o)
        o.scale = (x1 - x0, y1 - y0, z1 - z0); o.location = ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
        cut.append(o)
    for c in cut:
        md = bersaglio.modifiers.new("vano", "BOOLEAN"); md.operation = "DIFFERENCE"; md.solver = "EXACT"; md.object = c
        bpy.context.view_layer.objects.active = bersaglio; bpy.ops.object.modifier_apply(modifier=md.name)
        bpy.data.objects.remove(c)

for ob, p in zip(oggetti, pezzi):
    if p.get("taglio") == "forno": scava(ob, [(-3.15, -2.25, 1.0, 1.62, -0.1, 0.5)])
    if p.get("taglio") == "pila": scava(ob, [(-2.6, -1.8, -2.72, -2.36, 0.66, 0.95)])
    if p.get("taglio") in ("cupola", "cupola_in"):
        # via le facce della cupola che chiudono la galleria della bocca: il buco resta dentro il muretto (largo 0,56).
        # Più larghe della galleria (±0,17): una faccia col centro fuori ma il bordo dentro spuntava come una lama grigia
        y_min = 0.6 if p["taglio"] == "cupola" else 0.4      # la cupola di fuori: solo dietro al muretto (y > 0,58)
        bm = bmesh.new(); bm.from_mesh(ob.data); inv = Rb.inverted(); via = []
        for f in bm.faces:
            c = inv @ (f.calc_center_median() - Vector((FC.x, FC.y, 0)))
            if abs(c.x) < 0.23 and c.y > y_min and c.z < 1.3: via.append(f)
        bmesh.ops.delete(bm, geom=via, context="FACES"); bm.to_mesh(ob.data); bm.free()
        print("cupola: facce tolte davanti alla bocca", len(via))

# via le facce nascoste: fondi posati sul pavimento e facce appoggiate ai muri che guardano dentro il muro
PIANI_X = (-8.6, -3.95, -3.6, 3.6, 3.95, 9.4)
for o in oggetti:
    bm = bmesh.new(); bm.from_mesh(o.data); via = []
    for f in bm.faces:
        c = f.calc_center_median(); n = f.normal
        if c.z < 0.002 and n.z < -0.9: via.append(f)
        elif abs(abs(c.y) - B) < 0.002 and n.y * math.copysign(1, c.y) > 0.9: via.append(f)
        elif any(abs(c.x - xp) < 0.002 for xp in PIANI_X) and abs(n.x) > 0.9:
            xp = min(PIANI_X, key=lambda q: abs(c.x - q))
            # il muro guarda verso la stanza: una faccia lì che guarda dalla parte opposta sta contro il muro
            dentro_stanza = 1 if xp in (-8.6, -3.6, 3.95) else -1
            if n.x * dentro_stanza < -0.9: via.append(f)
    if via: bmesh.ops.delete(bm, geom=via, context="FACES")
    bm.to_mesh(o.data); bm.free()

# ------------------------------------------------------------------ oggetti a parte: rame, piatti, brace, luci
def materiale(nome, rgb, ruvido, metallo=0.0, emette=None, tessitura=None, emette_tex=None):
    m = bpy.data.materials.new(nome); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1); b.inputs["Roughness"].default_value = ruvido; b.inputs["Metallic"].default_value = metallo
    if tessitura:
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(tessitura); nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    if emette:
        b.inputs["Emission Color"].default_value = (*emette[0], 1); b.inputs["Emission Strength"].default_value = emette[1]
        if emette_tex:
            t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(emette_tex); nt.links.new(t.outputs["Color"], b.inputs["Emission Color"])
    return m

def oggetto(nome, parti, mat, liscio=True):
    """parti: lista di (vertici, facce, uv o None); un oggetto con un materiale"""
    V = []; F = []; UV = []
    for v, f, uv in parti:
        o = len(V); V += [tuple(x) for x in v]; F += [tuple(i + o for i in q) for q in f]
        UV += uv if uv is not None else [(0.5, 0.5)] * len(v)
    me = bpy.data.meshes.new(nome); me.from_pydata(V, [], F); me.materials.append(mat)
    ul = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        for li, vi in zip(poly.loop_indices, poly.vertices): ul.data[li].uv = UV[vi]
        poly.use_smooth = liscio
    ob = bpy.data.objects.new(nome, me); bpy.context.collection.objects.link(ob)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    return ob

def giro(profilo, n=24, R=None, centro=(0, 0, 0), uv_piatto=None):
    """come tornio() ma restituisce (v, f, uv); uv_piatto = (u0, v0, lato): UV proiettate dall'alto su un riquadro"""
    v = []; f = []; uv = []; k = len(profilo); R = R if R is not None else Matrix.Identity(3); rmax = max(r for r, z in profilo)
    for r, z in profilo:
        for j in range(n):
            t = 2 * math.pi * j / n; p = Vector((r * math.cos(t), r * math.sin(t), z))
            v.append(tuple(Vector(centro) + R @ p))
            if uv_piatto:
                u0, v0, lato = uv_piatto; uv.append((u0 + lato * (0.5 + 0.5 * p.x / rmax), v0 + lato * (0.5 + 0.5 * p.y / rmax)))
            else: uv.append((0.5, 0.5))
    for i in range(k - 1):
        for j in range(n):
            a_, b_ = i * n + j, i * n + (j + 1) % n; f.append((a_, b_, b_ + n, a_ + n))
    return v, f, uv

# rame appeso al muro nord della cucina, a est del focolare (bastone di ferro con i ganci nel pezzo cotto)
rame = []
pezzi_ferro = []
def appeso(x, profilo, z_gancio, z_fondo, inclina=0.0):
    R = Matrix.Rotation(inclina, 3, "X")
    rame.append(giro(profilo, 28, R, (x, 2.62, z_fondo)))
    zt = z_fondo + max(z for r, z in profilo)
    rame.append(giro([(0, zt - 0.01), (0.006, zt - 0.01), (0.006, z_gancio), (0, z_gancio)], 6, None, (x, 2.62, 0)))
appeso(1.75, [(0, 0), (0.12, 0), (0.15, 0.03), (0.165, 0.2), (0.172, 0.22), (0.16, 0.22), (0, 0.22)], 1.92, 1.42)        # caldaia
appeso(2.30, [(0, 0), (0.1, 0), (0.125, 0.02), (0.13, 0.07), (0.122, 0.07), (0, 0.07)], 1.92, 1.52, math.radians(80))   # tegame
appeso(2.78, [(0, 0), (0.07, 0), (0.09, 0.02), (0.098, 0.13), (0.09, 0.15), (0.1, 0.16), (0, 0.16)], 1.92, 1.55)         # pignatta
appeso(3.18, [(0, 0), (0.06, 0.0), (0.085, 0.03), (0.09, 0.05), (0.082, 0.05), (0, 0.05)], 1.92, 1.62, math.radians(85)) # padellina
OB_RAME = oggetto("rame", rame, materiale("rame", (0.93, 0.52, 0.34), 0.32, 1.0))
oggetti.append(crea("bastone", dict(v=[(1.4, 2.66, 1.9), (3.4, 2.66, 1.9), (3.4, 2.69, 1.9), (1.4, 2.69, 1.9),
                                       (1.4, 2.66, 1.93), (3.4, 2.66, 1.93), (3.4, 2.69, 1.93), (1.4, 2.69, 1.93)],
                                    f=[(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (0, 3, 2, 1), (4, 5, 6, 7)],
                                    m=["ferro"] * 6, verso="chiuso", densita=0.4)))

# piatti dipinti: piattaia (3 file da 5) e tre sul muro nord della sala. Tessitura: quattro decori su un quadrato.
def decori_png(percorso, px=1024):
    im = Image.new("RGB", (px, px), (238, 232, 214)); d = ImageDraw.Draw(im); h = px // 2
    colori = [((38, 72, 140), (214, 170, 40)), ((60, 120, 60), (200, 120, 40)), ((110, 60, 40), (40, 90, 150)), ((180, 60, 40), (40, 110, 90))]
    for q, (c1, c2) in enumerate(colori):
        ox, oy = (q % 2) * h, (q // 2) * h; cx, cy = ox + h / 2, oy + h / 2; R = h / 2
        for rr, cc, w in ((0.97, c1, 0.06), (0.86, c2, 0.025), (0.62, c1, 0.02)):
            d.ellipse([cx - R * rr, cy - R * rr, cx + R * rr, cy + R * rr], outline=cc, width=max(2, int(R * w)))
        petali = (5, 6, 8, 4)[q]
        for k in range(petali):
            t = 2 * math.pi * k / petali; px_ = cx + math.cos(t) * R * 0.3; py_ = cy + math.sin(t) * R * 0.3
            d.ellipse([px_ - R * 0.16, py_ - R * 0.16, px_ + R * 0.16, py_ + R * 0.16], fill=c2 if k % 2 else c1)
        d.ellipse([cx - R * 0.12, cy - R * 0.12, cx + R * 0.12, cy + R * 0.12], fill=c1)
        for k in range(16):                                         # tralci sulla tesa
            t = 2 * math.pi * k / 16; px_ = cx + math.cos(t) * R * 0.74; py_ = cy + math.sin(t) * R * 0.74
            d.ellipse([px_ - R * 0.045, py_ - R * 0.045, px_ + R * 0.045, py_ + R * 0.045], fill=c2)
    im.save(percorso)
png_piatti = os.path.join(lav, "piatti.png"); decori_png(png_piatti)
PROF_PIATTO = [(0, 0.0), (0.06, 0.0), (0.065, 0.004), (0.1, 0.018), (0.11, 0.024), (0.108, 0.027), (0.098, 0.022), (0.06, 0.008), (0, 0.008)]
piatti = []; q = 0
def piatto(c, R, s=1.0):
    global q
    quad = q % 4; q += 1
    piatti.append(giro([(r * s, z * s) for r, z in PROF_PIATTO], 32, R, c, ((quad % 2) * 0.5, 0.5 - (quad // 2) * 0.5, 0.5)))
for z in (1.0, 1.42, 1.84):
    for k in range(5):
        y = 1.2 + k * 0.27
        R = Matrix.Rotation(math.radians(-90 + 14), 3, "Y")         # quasi in piedi, appoggiato al muro, il decoro verso la stanza
        piatto((X1 - 0.14, y, z + 0.14), R)
for x, s in ((6.1, 1.25), (6.7, 1.45), (7.3, 1.25)):
    piatto((x, B - 0.02, 2.1), Matrix.Rotation(math.radians(90), 3, "X"), s)
OB_PIATTI = oggetto("piatti", piatti, materiale("maioliche", (1, 1, 1), 0.35, tessitura=png_piatti))

# brace sotto la pentola: un mucchietto basso che si accende da sé
v, f, uv = giro([(0, 0.452), (0.2, 0.452), (0.16, 0.48), (0.08, 0.505), (0, 0.51)], 16, None, (PC.x, PC.y, 0))
for i in range(len(v)):                                            # irregolare
    x, y, z = v[i]; v[i] = (x + rg.normal(0, 0.008), y + rg.normal(0, 0.008), z + (rg.uniform(0, 0.015) if z > 0.46 else 0))
OB_BRACE = oggetto("brace", [(v, f, uv)], materiale("brace", (0.05, 0.02, 0.01), 0.9, emette=((0.9, 0.16, 0.02), 0.8)))

# pannelli di luce: la porta e le finestre. Un'immagine leggera di sfondo (cielo in alto, il cortile chiaro in basso)
def sfondo_png(percorso, porta):
    h = 128; im = np.zeros((h, 64, 3))
    t = np.linspace(1, 0, h)[:, None]
    # D-106: il cielo del giorno usciva bianco piatto. Il pannello è tutto emissione e il tone mapping (ACES) schiaccia verso il
    # bianco le tinte chiare: con lo zenit a (0,80, 0,88, 1,0) e l'emissione a 1,85 dava (229-241) in tutti i canali. Dalla porta
    # poi si vede solo il 74% del salto fra orizzonte e zenit. Lo zenit ora è un azzurro vero e mondo.js abbassa l'emissione:
    # a mezzogiorno zenit (139,189,231), orizzonte (229,229,227), terra (221,216,201); la sera il pannello prende le tinte dell'ora
    cielo = np.array([0.38, 0.63, 0.97]); orizzonte = np.array([1.0, 0.96, 0.90]); terra = np.array([0.89, 0.81, 0.66])
    if porta:   # dalla porta si vede il cortile: sotto i 2/3 muri bianchi e terra
        c = np.where(t > 0.62, orizzonte + (cielo - orizzonte) * ((t - 0.62) / 0.38), terra + (orizzonte - terra) * (t / 0.62))
    else:
        c = orizzonte + (cielo - orizzonte) * np.clip(t * 1.3 - 0.1, 0, 1)
    im[:] = c[:, None, :] if c.ndim == 2 else c
    Image.fromarray((np.clip(im, 0, 1) * 255).astype(np.uint8)).save(percorso)
png_porta = os.path.join(lav, "luce-porta.png"); sfondo_png(png_porta, True)
png_cielo = os.path.join(lav, "cielo-finestra.png"); sfondo_png(png_cielo, False)
def pannello(nome, u0, u1, z0, z1, y, mat):
    v = [(u0, y, z0), (u1, y, z0), (u1, y, z1), (u0, y, z1)]
    ob = oggetto(nome, [(v, [(0, 1, 2, 3)], [(0, 0), (1, 0), (1, 1), (0, 1)])], mat, liscio=False)
    if ob.data.polygons[0].normal.y < 0:
        bm = bmesh.new(); bm.from_mesh(ob.data); bmesh.ops.reverse_faces(bm, faces=bm.faces); bm.to_mesh(ob.data); bm.free()
    return ob
# il colore di base è quasi nero: la luce del giorno la dà solo l'emissione (mondo.js la abbassa di notte);
# con un colore chiaro le lampade di casa illuminerebbero il pannello e la porta resterebbe bianca anche a mezzanotte
M_PORTA = materiale("luce_porta", (0.02, 0.02, 0.025), 1.0, emette=((1, 1, 1), 1.0), emette_tex=png_porta)
M_CIELO = materiale("cielo_finestra", (0.02, 0.022, 0.03), 1.0, emette=((1, 1, 1), 1.0), emette_tex=png_cielo)
LUCI = [pannello("porta_luce", -1.05, 1.05, -0.05, 2.85, -3.3, M_PORTA),
        pannello("finestra_cielo", -2.75, -1.65, 1.15, 2.25, -3.22, M_CIELO),
        pannello("finestra_cielo_sala", 5.95, 7.45, 0.75, 2.35, -3.22, M_CIELO),
        pannello("finestra_cielo_cantina", -6.7, -5.9, 1.5, 2.1, -3.22, M_CIELO)]

# ------------------------------------------------------------------ un oggetto solo, UV, cottura
bpy.ops.object.select_all(action="DESELECT")
for o in oggetti: o.select_set(True)
bpy.context.view_layer.objects.active = oggetti[0]
bpy.ops.object.join(); ob = bpy.context.active_object; ob.name = "casa"
print("casa: vertici", len(ob.data.vertices), "facce", len(ob.data.polygons))
# smart_project raggruppa le facce per direzione della normale in tutta la casa, senza guardare chi è attaccato a chi, e proietta ogni
# gruppo lungo la normale media: bastano poche facce inclinate nel gruppo di un muro (una volta liscia, una stuoia ruotata) perché
# il muro venga proiettato di sbieco e la sua tessitura resti schiacciata di un terzo (rapporto 0,71-0,79), con le fughe dei mattoni
# a gradini (D-106). Per questo ogni passata prende una classe sola: le facce dritte lungo ciascun semiasse (muri, pavimenti, piani),
# poi le volte, poi tutto il resto
vol = np.zeros(len(ob.data.polygons)); ob.data.attributes["volta"].data.foreach_get("value", vol)
classe = np.full(len(vol), 7)
for poly in ob.data.polygons:
    n = poly.normal; k = int(np.argmax(np.abs(n)))
    if vol[poly.index] > 0.5: classe[poly.index] = 6
    elif abs(n[k]) > 0.9995: classe[poly.index] = 2 * k + (1 if n[k] < 0 else 0)
print("casa: facce di volta", int((vol > 0.5).sum()), "su", len(vol), "; dritte", int((classe < 6).sum()))
bpy.ops.object.mode_set(mode="EDIT")
for cl in range(8):
    if not (classe == cl).any(): continue
    bpy.ops.mesh.select_mode(type="FACE"); bpy.ops.mesh.select_all(action="DESELECT")
    bm_uv = bmesh.from_edit_mesh(ob.data); bm_uv.faces.ensure_lookup_table()
    for f in bm_uv.faces:      # solo select_set(True): un select_set(False) sul vicino toglieva i vertici condivisi alle facce già scelte (D-106)
        if classe[f.index] == cl: f.select_set(True)
    bm_uv.select_flush_mode(); bmesh.update_edit_mesh(ob.data)
    bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=0.002, area_weight=0.0, scale_to_bounds=False)
bpy.ops.object.mode_set(mode="OBJECT")
# densità della tessitura: i pavimenti di più (ci si guarda sempre), le volte di meno
me = ob.data; uvl = me.uv_layers.active
uv = np.zeros(len(me.loops) * 2); uvl.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
dens = np.ones(len(me.polygons)); me.attributes["densita"].data.foreach_get("value", dens)
for poly, d in zip(me.polygons, dens):
    d = d if d > 0.01 else 1.0
    if d != 1.0:
        for li in poly.loop_indices: uv[li] *= d
uvl.data.foreach_set("uv", uv.ravel())
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.select_all(action="SELECT")
bpy.ops.uv.pack_islands(rotate=True, margin=0.0025)
bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.object.shade_smooth_by_angle(angle=math.radians(34))

sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1)
for o in LUCI: o.hide_render = True                     # i pannelli fuori dai muri non fanno ombra

def attiva(img):
    for m in M.values():
        nt = m.node_tree; t = nt.nodes.get("cottura") or nt.nodes.new("ShaderNodeTexImage"); t.name = "cottura"; t.image = img
        nt.nodes.active = t

def cuoci(tipo, nome, campioni, colore=False, galleggia=False):
    img = bpy.data.images.new(nome, PX, PX, alpha=True, float_buffer=galleggia)
    img.colorspace_settings.name = "sRGB" if colore else "Non-Color"
    attiva(img); sc.cycles.samples = campioni
    if tipo == "DIFFUSE": bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"}, margin=8)
    else: bpy.ops.object.bake(type=tipo, margin=8)
    return img, np.array(img.pixels[:], np.float32).reshape(PX, PX, 4)

ob.select_set(True); bpy.context.view_layer.objects.active = ob
_, col = cuoci("DIFFUSE", "interni-colore", 1, colore=True)
sc.world.light_settings.distance = 0.55
_, ao = cuoci("AO", "interni-ao", 40)
# dove sta ogni pixel: si cuoce la posizione come emissione, per il fumo
salvati = {}
for nome, m in M.items():
    nt = m.node_tree; out = nt.nodes["Material Output"]; vecchio = out.inputs["Surface"].links[0].from_socket
    em = nt.nodes.new("ShaderNodeEmission"); tc = nt.nodes.new("ShaderNodeTexCoord")
    nt.links.new(tc.outputs["Object"], em.inputs["Color"]); nt.links.new(em.outputs[0], out.inputs["Surface"]); salvati[nome] = (vecchio, em, tc)
_, pos = cuoci("EMIT", "interni-pos", 1, galleggia=True)
for nome, m in M.items():
    nt = m.node_tree; vecchio, em, tc = salvati[nome]; nt.links.new(vecchio, nt.nodes["Material Output"].inputs["Surface"])
    nt.nodes.remove(em); nt.nodes.remove(tc)

X, Y, Z = pos[..., 0], pos[..., 1], pos[..., 2]
def macchia(cx, cy, cz, rx, ry, rz, forza):
    d = np.sqrt(((X - cx) / rx) ** 2 + ((Y - cy) / ry) ** 2 + ((Z - cz) / rz) ** 2)
    return forza * np.clip(1 - d, 0, 1) ** 1.5
fumo = np.zeros_like(X)
def rumore_np(scala, seme):
    """rumore liscio fra 0 e 1 sulle posizioni dei pixel (somma di onde in direzioni a caso): basta per il fumo"""
    rng = np.random.default_rng(seme); s_ = np.zeros_like(X)
    for k in range(6):
        d = rng.normal(size=3); d /= np.linalg.norm(d); fr = scala * 1.7 ** k * rng.uniform(0.8, 1.2)
        s_ += np.sin((X * d[0] + Y * d[1] + Z * d[2]) * fr + rng.uniform(0, 6.3)) / 1.6 ** k
    return np.clip(0.5 + s_ / 4.4, 0, 1)
N1, N2 = rumore_np(9.0, 1), rumore_np(3.0, 2)
# fondo del focolare (D-68): nero di fumo ma a chiazze, così le lastre si leggono ancora; più nero in alto e al centro
fondo = 0.55 + 0.25 * N1 + 0.12 * np.clip((Z - 0.9) / 0.8, 0, 1) - 0.12 * np.clip(np.abs(X) / 0.8, 0, 1)
fumo = np.maximum(fumo, np.where((np.abs(X - 0.0) < 0.84) & (Y > 2.55) & (Z > 0.44) & (Z < 1.81), np.clip(fondo, 0, 0.9), 0))
fumo = np.maximum(fumo, np.where((np.abs(X) < 0.84) & (Y > 1.95) & (np.abs(Z - 1.74) < 0.008), 0.85, 0))      # sotto la mensola
fumo = np.maximum(fumo, np.where((np.abs(np.abs(X) - 0.82) < 0.012) & (Y > 1.94) & (Z > 0.44) & (Z < 1.81),
                                 (0.25 + 0.5 * np.clip((Y - 1.95) / 0.85, 0, 1)) * (0.7 + 0.45 * N1)
                                 * (0.55 + 0.45 * np.clip((Z - 0.45) / 0.9, 0, 1)), 0))                       # fianchi dentro il focolare
# il davanti degli stipiti: il fumo che esce lecca lo spigolo interno e sale; più forte in alto
lecca = np.clip((Z - 0.75) / 1.0, 0, 1) ** 1.3 * np.clip(1 - (np.abs(X) - 0.82) / 0.2, 0, 1) ** 1.6
fumo = np.maximum(fumo, np.where((np.abs(Y - 1.95) < 0.012) & (np.abs(X) > 0.81) & (np.abs(X) < 1.06) & (Z > 0.44) & (Z < 1.81),
                                 0.7 * lecca * (0.6 + 0.5 * N2), 0))
fumo = np.maximum(fumo, macchia(0.0, 2.45, 1.95, 1.35, 0.9, 0.55, 0.55))      # bordo della mensola e cappa in basso
fumo = np.maximum(fumo, macchia(0.0, 2.8, 3.0, 0.9, 0.9, 1.7, 0.5))           # su per la cappa
fumo = np.maximum(fumo, macchia(0.0, 2.8, 3.8, 1.6, 1.0, 0.9, 0.45))          # la volta sopra il camino
fumo = np.maximum(fumo, macchia(0.10, 2.25, 0.45, 0.42, 0.38, 0.12, 0.75))    # cenere sulla pietra del focolare
mb = Vector((FC.x, FC.y, 0)) + Rb @ Vector((0, 0.79, 0))
fumo = np.maximum(fumo, macchia(mb.x, mb.y, 1.42, 0.38, 0.38, 0.45, 0.65))    # sopra la bocca del forno
mg = Vector((FC.x, FC.y, 0)) + Rb @ Vector((0, 0.66, 0))
fumo = np.maximum(fumo, macchia(mg.x, mg.y, 1.12, 0.26, 0.26, 0.24, 0.8))     # dentro la galleria della bocca
fumo = np.maximum(fumo, macchia(FC.x, FC.y, 1.66, 0.6, 0.6, 0.35, 0.25))
fumo *= (pos[..., 3] > 0)
ao1 = np.clip(ao[..., :1], 0, 1)
fin = col[..., :3] * (0.36 + 0.64 * np.power(ao1, 0.9)) * (1 - fumo[..., None] * np.array([0.93, 0.94, 0.95]))
out = bpy.data.images.new("interni", PX, PX, alpha=False); out.colorspace_settings.name = "sRGB"
out.pixels[:] = np.concatenate([np.clip(fin, 0, 1), np.ones((PX, PX, 1), np.float32)], -1).ravel()
out.filepath_raw = os.path.join(lav, "interni-colore.png"); out.file_format = "PNG"; out.save()

ob.data.materials.clear()
mf = bpy.data.materials.new("interni_casa"); mf.use_nodes = True; nt = mf.node_tree
bs = nt.nodes["Principled BSDF"]; bs.inputs["Roughness"].default_value = 0.9
t = nt.nodes.new("ShaderNodeTexImage"); t.image = out; nt.links.new(t.outputs["Color"], bs.inputs["Base Color"])
ob.data.materials.append(mf)
for o in LUCI: o.hide_render = False
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(lav, "interni.blend"))
tutto = [ob, OB_RAME, OB_PIATTI, OB_BRACE] + LUCI + [o for o in bpy.data.objects if o in set(arredi)]
# export_extras: porta nel GLB il segno «rifatto» degli accessori del 17e, che comprimi.mjs (passo 20) legge per
# stringere le loro posizioni a 16 bit
esporta_glb(os.path.join(dest, "interni.glb"), tutto, export_image_quality=84, export_extras=True)
# la versione leggera (telefoni, risparmio dati): tessitura della casa e piatti a metà, mobili Poly Haven con metà
# triangoli. Restano interi quelli che la nonna tocca o sposta (mondo.js li cerca per materiale: vedi montaInterni).
out.scale(PX // 2, PX // 2)
ip = bpy.data.images.get(os.path.basename(png_piatti)) or next((i for i in bpy.data.images if i.filepath.endswith("piatti.png")), None)
if ip: ip.scale(max(64, ip.size[0] // 2), max(64, ip.size[1] // 2))
TOCCATI = {"pot_enamel_01", "Baked", "carved_wooden_plate", "WoodenTable_01"}
for o in tutto:
    if o.type != "MESH" or o not in set(arredi) or len(o.data.polygons) < 1200: continue
    if any(ms and ms.name in TOCCATI for ms in o.data.materials): continue
    # gli accessori Meshy rifatti il 12/12 (arredi_rifai.mjs, extras «rifatto») sono già al loro budget: il Decimate
    # di Blender aprirebbe i tagli delle loro UV, cioè le schegge che Davide ha visto sulla botte e sulla ciotola
    if o.get("rifatto"): continue
    md = o.modifiers.new("leggera", "DECIMATE"); md.ratio = 0.5
esporta_glb(os.path.join(dest, "interni-leggera.glb"), tutto, export_image_quality=80, export_extras=True)
print("fatto")
