"""17b · I punti in cui la nonna tocca i mobili: Empty `TOCCO_<luogo>_<punto>` in sorgenti/interni-arredi.glb.

    python tocchi_arredi.py            (Python normale: non serve Blender)

Le scene delle animazioni (animazioni/scene_*.py) non scrivono a numeri dove stanno la spina della botte, il bordo
del tavolo o la bocca del forno: li leggono da questi Empty (animazioni/tocchi.py), riferiti alla postazione `ST_<luogo>`
dello stesso file. Qui li metto una volta, misurati sui mobili di oggi (Poly Haven e Meshy, vedi interni_arredi.py) e sul
forno di interni.py. Quando arriveranno i mobili nuovi di Davide basta spostare gli Empty in Blender (o cambiare i
numeri qui e rilanciare) e poi rifare le animazioni con animazioni/fai.py.

Il file si tocca senza Blender: aggiungo i nodi nel JSON del GLB e lascio com'erano maglie, tessiture e materiali
(un'esportazione di Blender ricomprimerebbe le immagini). Un Empty che c'è già viene solo spostato.

Coordinate di Blender (Z in alto): un punto (x, y, z) nel glTF è (x, z, -y). «verso» è dove punta il +Y dell'Empty
(per la spina: verso chi la usa), un angolo intorno a Z in gradi da +Y (antiorario).
"""
import json, math, os, struct, sys

QUI = os.path.dirname(os.path.abspath(__file__))
FILE = os.path.join(QUI, "sorgenti", "interni-arredi.glb")

# ---- il forno lo fa interni.py (FC, FA): la bocca guarda la postazione «forno»
FC, FA = (-2.7, 1.9), math.radians(-59.7)
def forno(x, y, z):
    a = FA - math.pi / 2; c, s = math.cos(a), math.sin(a)
    return (FC[0] + c * x - s * y, FC[1] + s * x + c * y, z)
VERSO_FORNO = math.degrees(FA - math.pi / 2)            # il +y locale del forno: dalla bocca verso fuori

# luogo, punto, posizione (Blender), verso (gradi) — commento: su che cosa sta
PUNTI = [
    # cantina: la botte ritta di Poly Haven (botte_2: Ø 0,74 m al ventre, alta 0,87; il coperchio a 0,837 dentro l'orlo
    # delle doghe, che arriva a 0,871 con raggio interno 0,275) davanti alla postazione; la finestra alta a sud. Il tappo
    # sul fianco (dietro, a sinistra) è il cocchiume: la cannella la mette la scena, a 55 cm (D-60)
    ("cantina", "spina",    (-7.06, -1.732, 0.55), 0.0),       # dove la cannella entra nel fianco della botte, verso la nonna
    ("cantina", "sopra",    (-7.036, -1.926, 0.837), 0.0),     # sul coperchio, verso di lei e un poco a sinistra: la brocca
    ("cantina", "terra",    (-7.06, -1.637, 0.0), 0.0),        # sul pavimento sotto la bocca della cannella
    ("cantina", "finestra", (-6.30, -2.90, 1.80), 0.0),        # la luce della finestra
    # dispensa: la credenza bianca (Mesh_35, piano a 1,18 m, fronte a 0,61 m dalla postazione)
    ("dispensa", "barattolo", (-3.02, -1.33, 1.18), 90.0),     # sul piano, fra la brocca bianca e la pignatta
    ("dispensa", "coperchio", (-2.97, -1.45, 1.18), 90.0),     # dove posa il coperchio, a sinistra del barattolo
    # sala: il tavolo (Mesh_91) come lo lascia interni.py (_riscala ×0,8: piano a 0,767, bordo verso la sedia a 1,045 m
    # davanti alla postazione) e il posto apparecchiato davanti alla sedia (Mesh_87, larga ±0,25). Sul tavolo restano la
    # pizza (Mesh_67, da x +0,335), il vaso (Mesh_99, base da y 1,416) e il piatto a sinistra (Mesh_69, fino a x -0,354).
    # La sedia (sedia_2) interni.py la scosta verso est: la nonna sta al suo posto
    ("sala", "piatto",    (6.70, 0.035, 0.767), 0.0),          # il centro del piatto, sulla tovaglietta, davanti alla sedia
    ("sala", "bicchiere", (6.905, 0.10, 0.767), 0.0),          # in alto a destra del piatto (la pizza resta a 9 cm)
    ("sala", "coltello",  (6.87, 0.015, 0.767), 0.0),          # a destra del piatto
    ("sala", "forchetta", (6.53, 0.015, 0.767), 0.0),          # a sinistra del piatto
    # tavola (atto «cut»): il tagliere alla destra della spianatoia
    ("tavola", "tagliere", (0.52, -0.53, 0.824), 0.0),         # il centro del tagliere, sul piano del tavolo
    ("tavola", "verdure",  (0.45, -0.33, 0.824), 0.0),         # le zucchine ancora da tagliare, dietro il tagliere
    ("tavola", "ciotola",  (0.78, -0.62, 0.824), 0.0),         # la ciotola dove finiscono le fette
    # forno (interni.py): la bocca, il piano di pietra davanti, la pala appoggiata al basamento, dove posa il chiusino
    ("forno", "bocca",     forno(0.0, 0.806, 0.95), VERSO_FORNO),   # il centro della soglia della bocca (a filo della lastra)
    ("forno", "pane",      forno(0.0, 0.68, 0.95), VERSO_FORNO),    # la pagnotta sulla soglia della galleria, dietro il chiusino
    ("forno", "piano",     forno(0.0, 0.93, 0.95), VERSO_FORNO),    # il bordo del piano di pietra, al centro
    ("forno", "pala",      (-1.79, 1.32, 0.0), 0.0),                # il piede della pala, a terra accanto al basamento
    ("forno", "pala_cima", (-1.895, 1.32, 0.84), 0.0),              # dove il manico si appoggia al fianco del basamento
    ("forno", "chiusino",  (-2.60, 1.075, 0.0), 180.0),             # a terra davanti alla legnaia, a sinistra della bocca: in cima
                                                                    # si appoggia ai ciocchi (y 1,16), inclinato di ~13°
]

def quat_z(gradi):
    """rotazione di Blender intorno a Z → rotazione del glTF intorno a Y (x, y, z, w)"""
    a = math.radians(gradi) / 2
    return [0.0, math.sin(a), 0.0, math.cos(a)]

def main():
    with open(FILE, "rb") as f: dati = f.read()
    magia, versione, _ = struct.unpack("<III", dati[:12])
    n, tipo = struct.unpack("<II", dati[12:20]); assert tipo == 0x4E4F534A
    g = json.loads(dati[20:20 + n]); resto = dati[20 + n:]
    nodi = g["nodes"]; per_nome = {nd.get("name"): i for i, nd in enumerate(nodi)}
    radici = g["scenes"][g.get("scene", 0)]["nodes"]
    for luogo, punto, (x, y, z), verso in PUNTI:
        nome = f"TOCCO_{luogo}_{punto}"
        nd = {"name": nome, "translation": [round(x, 4), round(z, 4), round(-y, 4)], "rotation": [round(v, 6) for v in quat_z(verso)]}
        if nome in per_nome: nodi[per_nome[nome]].update(nd)
        else:
            nodi.append(nd); radici.append(len(nodi) - 1); per_nome[nome] = len(nodi) - 1
    js = json.dumps(g, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    out = struct.pack("<III", magia, versione, 12 + 8 + len(js) + len(resto)) + struct.pack("<II", len(js), 0x4E4F534A) + js + resto
    with open(FILE, "wb") as f: f.write(out)
    print(f"{len(PUNTI)} punti in {FILE}")

if __name__ == "__main__": main()
