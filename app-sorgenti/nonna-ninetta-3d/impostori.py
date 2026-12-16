"""10b · Impostori ottaedrici: l'albero lontano diventa un rettangolo sempre rivolto alla camera, con disegnata sopra
la vista giusta dell'albero vero. Qui si cuociono le viste; il gioco le monta (mondo.js, «impostori»).

Lo chiama piante.py per ogni pianta sempreverde con tanti triangoli (ulivi, fichi d'India), prima di metterle al loro
posto: la pianta è all'origine, da sola.

Come funziona:
- le direzioni da cui si guarda sono N×N, prese da mezzo ottaedro aperto su un quadrato (dall'orizzonte allo zenit:
  la camera del gioco non va mai sotto terra). La casella (i, j) dell'atlante è la vista dalla direzione `direzione(i, j, N)`;
- ogni vista è una fotografia senza prospettiva (ortografica) centrata sul centro della pianta, larga 2R, dove R è la
  distanza del vertice più lontano dal centro. Centro e R li ricalcola il gioco dalla maglia, con la stessa formula;
- due atlanti: il colore (già moltiplicato per l'ombra dipinta nei vertici, con la trasparenza) e le normali in
  coordinate del gioco, che il gioco illumina con il sole dell'ora. I colori sono allargati sotto i punti trasparenti,
  così da lontano il bordo non diventa nero.
Le coordinate delle direzioni sono quelle del gioco (Y in alto); in Blender (x, y, z) del gioco è (x, -z, y).
"""
import bpy, os, math, tempfile
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image
from scipy import ndimage


def direzione(i, j, N):
    """verso la camera, per la casella (i, j): mezzo ottaedro |x|+|y|+|z| = 1 con y >= 0 aperto sul quadrato"""
    px, py = 2 * i / (N - 1) - 1, 2 * j / (N - 1) - 1
    x, z = (px - py) / 2, (px + py) / 2
    d = np.array([x, max(1 - abs(x) - abs(z), 0.0), z])
    return d / np.linalg.norm(d)


def base(d):
    """destra e alto dell'immagine per chi guarda da d (stessa formula nello shader del gioco)"""
    rx = np.cross([0, 1.0, 0], d); rx /= np.linalg.norm(rx)
    return rx, np.cross(d, rx)


def g2b(v): return Vector((v[0], -v[2], v[1]))


def centro_raggio(oggetti):
    """centro della scatola che contiene la pianta e distanza del vertice più lontano (in coordinate del gioco)"""
    P = []
    for ob in oggetti:
        dg = bpy.context.evaluated_depsgraph_get(); me = ob.evaluated_get(dg).to_mesh()
        v = np.zeros(len(me.vertices) * 3); me.vertices.foreach_get("co", v); P.append(v.reshape(-1, 3))
    P = np.concatenate(P); P = np.stack([P[:, 0], P[:, 2], -P[:, 1]], 1)
    c = (P.min(0) + P.max(0)) / 2
    return c, float(np.linalg.norm(P - c, axis=1).max())


def _materiale(orig, modo):
    """lo stesso materiale ridotto a un colore che non dipende dalla luce: il colore di base oppure la normale"""
    m = bpy.data.materials.new(orig.name + "_" + modo); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial"); mix = nt.nodes.new("ShaderNodeMixShader")
    tr = nt.nodes.new("ShaderNodeBsdfTransparent"); em = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(tr.outputs[0], mix.inputs[1]); nt.links.new(em.outputs[0], mix.inputs[2]); nt.links.new(mix.outputs[0], out.inputs["Surface"])
    bsdf = orig.node_tree.nodes["Principled BSDF"]; img = None; alfa = False
    if bsdf.inputs["Base Color"].links: img = bsdf.inputs["Base Color"].links[0].from_node.image
    alfa = bool(bsdf.inputs["Alpha"].links)
    tex = None
    if img:
        tex = nt.nodes.new("ShaderNodeTexImage"); tex.image = img
    if alfa:                    # foglia o niente, come l'alphaTest del gioco: con la trasparenza morbida i bordi delle
        # foglie lasciavano vedere quelle dietro, più scure (ombra dei vertici), e l'impostore veniva più scuro (D-83)
        ta = nt.nodes.new("ShaderNodeMath"); ta.operation = "GREATER_THAN"; ta.inputs[1].default_value = 0.5
        nt.links.new(tex.outputs["Alpha"], ta.inputs[0]); nt.links.new(ta.outputs[0], mix.inputs[0])
    else: mix.inputs[0].default_value = 1.0
    if modo == "colore":
        col = nt.nodes.new("ShaderNodeAttribute"); col.attribute_name = "Col"; col.attribute_type = "GEOMETRY"
        per = nt.nodes.new("ShaderNodeMixRGB"); per.blend_type = "MULTIPLY"; per.inputs[0].default_value = 1.0
        if tex: nt.links.new(tex.outputs["Color"], per.inputs[1])
        else: per.inputs[1].default_value = bsdf.inputs["Base Color"].default_value
        nt.links.new(col.outputs["Color"], per.inputs[2]); nt.links.new(per.outputs[0], em.inputs["Color"])
    else:
        geo = nt.nodes.new("ShaderNodeNewGeometry")
        seg = nt.nodes.new("ShaderNodeMath"); seg.operation = "MULTIPLY_ADD"; seg.inputs[1].default_value = -2.0; seg.inputs[2].default_value = 1.0
        nt.links.new(geo.outputs["Backfacing"], seg.inputs[0])       # il retro delle carte tiene la normale del davanti, come nel gioco
        sc = nt.nodes.new("ShaderNodeVectorMath"); sc.operation = "SCALE"
        nt.links.new(geo.outputs["Normal"], sc.inputs[0]); nt.links.new(seg.outputs[0], sc.inputs["Scale"])
        ma = nt.nodes.new("ShaderNodeVectorMath"); ma.operation = "MULTIPLY_ADD"
        ma.inputs[1].default_value = (0.5, 0.5, 0.5); ma.inputs[2].default_value = (0.5, 0.5, 0.5)
        nt.links.new(sc.outputs[0], ma.inputs[0]); nt.links.new(ma.outputs[0], em.inputs["Color"])
    return m


def _allarga(rgb, a):
    """porta il colore dei punti pieni più vicini sotto quelli trasparenti (una casella alla volta)"""
    vuoto = a < 0.03
    if vuoto.all() or not vuoto.any(): return rgb
    idx = ndimage.distance_transform_edt(vuoto, return_distances=False, return_indices=True)
    return rgb[idx[0], idx[1]]


def _ktx2(im, out):
    """l'atlante del colore in KTX2 ETC1S, come le immagini dei modelli (ktx2.mjs: sRGB, qualità 128, mipmap).
    Le righe restano nell'ordine del PNG: il gioco apre il KTX2 senza capovolgerlo, come i WebP degli impostori."""
    import shutil, subprocess
    bu = os.environ.get("BASISU") or shutil.which("basisu")
    if not bu:
        print(f"ATTENZIONE: manca basisu (variabile BASISU), {os.path.basename(out)} non rifatto"); return
    d = tempfile.mkdtemp(); png = os.path.join(d, "a.png"); im.save(png, compress_level=1)
    subprocess.run([bu, "-ktx2", "-mipmap", "-q", "128", "-comp_level", "2", "-file", png, "-output_file", out],
                   check=True, stdout=subprocess.DEVNULL)
    shutil.rmtree(d, ignore_errors=True)


def cuoci(nome, oggetti, dest, N=8, px=128, px_n=64, leggera=True, px_webp=None, ktx2=False, tinta=None):
    """scrive <nome>-imp.webp (colore + trasparenza), <nome>-imp-n.webp (normali) e <nome>-imp-l.webp (metà misura).
    px_webp: lato di una vista nel WebP del colore, se più piccolo di px (il WebP resta per chi non apre i KTX2).
    tinta: (r, g, b) che moltiplica in lineare il colore delle foglie (non del tronco), misurata nel gioco perché
    l'impostore abbia il colore dell'albero vero dove si danno il cambio (D-83).
    ktx2: anche <nome>-imp.ktx2 con le viste da px (ETC1S con la trasparenza e le mipmap), che il gioco usa in piena;
    serve il programma basisu nella variabile BASISU (lo stesso di ktx2.mjs), se no si salta con un avviso."""
    sc = bpy.context.scene; c, R = centro_raggio(oggetti)
    for ob in bpy.data.objects:
        if not ob.name.startswith("imp_cam"): ob.hide_render = ob not in oggetti
    aggiunti = []
    for ob in oggetti:                                                   # senza l'attributo Col il colore verrebbe nero
        if not ob.data.color_attributes:
            ca = ob.data.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
            ca.data.foreach_set("color", np.ones(len(ca.data) * 4)); aggiunti.append(ob)
    cd = bpy.data.cameras.new("imp_cam"); cd.type = "ORTHO"; cd.ortho_scale = 2 * R; cd.clip_start = 0.1; cd.clip_end = 100
    cam = bpy.data.objects.new("imp_cam", cd); sc.collection.objects.link(cam); sc.camera = cam
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 16; sc.cycles.use_denoising = False
    sc.cycles.transparent_max_bounces = 24; sc.cycles.max_bounces = 1; sc.cycles.use_adaptive_sampling = False
    sc.render.film_transparent = True; sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
    sc.render.image_settings.color_depth = "8"; sc.render.resolution_percentage = 100; sc.render.use_persistent_data = True
    sc.render.threads_mode = "AUTO"
    orig = [(ob, list(ob.data.materials)) for ob in oggetti]
    cache = {}
    tmp = os.path.join(tempfile.mkdtemp(), "v.png")
    atl = {"colore": np.zeros((N * px, N * px, 4), np.float32), "normale": np.zeros((N * px_n, N * px_n, 4), np.float32)}
    for modo, lato in (("colore", px), ("normale", px_n)):
        for ob, mats in orig:
            ob.data.materials.clear()
            for m in mats:
                if (m.name, modo) not in cache: cache[(m.name, modo)] = _materiale(m, modo)
                ob.data.materials.append(cache[(m.name, modo)])
        sc.view_settings.view_transform = "Standard" if modo == "colore" else "Raw"; sc.view_settings.look = "None"
        sc.render.resolution_x = sc.render.resolution_y = lato
        for j in range(N):
            for i in range(N):
                d = direzione(i, j, N); rx, ry = base(d)
                M = Matrix.Identity(4)
                for k, v in enumerate((g2b(rx), g2b(ry), g2b(d))):
                    for r in range(3): M[r][k] = v[r]
                M.translation = g2b(c) + g2b(d) * (R + 5.0)
                cam.matrix_world = M; sc.render.filepath = tmp
                bpy.ops.render.render(write_still=True)
                im = np.asarray(Image.open(tmp).convert("RGBA")).astype(np.float32) / 255
                im[..., :3] = _allarga(im[..., :3], im[..., 3])
                atl[modo][j * lato:(j + 1) * lato, i * lato:(i + 1) * lato] = im
    for ob, mats in orig:
        ob.data.materials.clear()
        for m in mats: ob.data.materials.append(m)
    bpy.data.objects.remove(cam)
    for ob in aggiunti: ob.data.color_attributes.remove(ob.data.color_attributes["Col"])      # non deve finire nel GLB
    for m in cache.values(): bpy.data.materials.remove(m)
    for ob in bpy.data.objects: ob.hide_render = False
    if tinta is not None:                                              # in lineare, poi di nuovo sRGB
        # lc, non c: c è il centro dell'albero, che si stampa e si restituisce alla fine (prima veniva sovrascritto, D-86)
        lc = atl["colore"][..., :3]; lc = np.where(lc <= 0.04045, lc / 12.92, ((lc + 0.055) / 1.055) ** 2.4)
        # solo le foglie: il verde passa il rosso (la stessa prova di FOGLIA in mondo.js); il tronco resta com'è
        f = np.clip((lc[..., 1] / np.maximum(lc[..., 0], 1e-3) - 0.85) / 0.15, 0, 1)[..., None]; f = f * f * (3 - 2 * f)
        lc = np.clip(lc * (1 + f * (np.array(tinta, np.float32) - 1)), 0, 1)
        atl["colore"][..., :3] = np.where(lc <= 0.0031308, lc * 12.92, 1.055 * lc ** (1 / 2.4) - 0.055)
    col = Image.fromarray((np.clip(atl["colore"], 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")
    if ktx2: _ktx2(col, os.path.join(dest, nome + "-imp.ktx2"))
    pw = px_webp or px
    if pw != px: col = col.resize((N * pw, N * pw), Image.LANCZOS)
    col.save(os.path.join(dest, nome + "-imp.webp"), quality=74, alpha_quality=85, method=6, exact=True)
    if leggera:
        col.resize((N * pw // 2, N * pw // 2), Image.LANCZOS).save(os.path.join(dest, nome + "-imp-l.webp"), quality=72, alpha_quality=82, method=6, exact=True)
    n = atl["normale"][..., :3] * 2 - 1                                   # Blender (x, y, z) → gioco (x, z, -y)
    n = np.stack([n[..., 0], n[..., 2], -n[..., 1]], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-6
    Image.fromarray(((n * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8), "RGB").save(os.path.join(dest, nome + "-imp-n.webp"), quality=84, method=6)
    print(f"impostore {nome}: centro {np.round(c, 3)}, raggio {R:.3f}, {N}×{N} viste da {px} px")
    return c, R
