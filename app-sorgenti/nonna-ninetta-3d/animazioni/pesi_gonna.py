"""Ammorbidisce i pesi della pelle sulla gonna e sul grembiule della nonna, nel GLB aperto da aggiungi_godot.py.

Il rig automatico di Meshy divide la gonna a metà: in pochi centimetri il peso passa tutto da una gamba all'altra.
Quando lei si china e piega le ginocchia (la cantina, l'orto) le due metà vanno per conto loro e il grembiule si apre a
lembi, come un libro, e lo strato sotto spunta fuori a chiazze.

Qui ogni vertice della gonna segue le due gambe in proporzione a quanto è a destra o a sinistra (al centro metà e metà),
poi i pesi si mediano con quelli vicini nello spazio: stoffa e stoffa sotto, che stanno a pochi millimetri, finiscono con
gli stessi pesi e non si bucano. Il confine col busto e l'orlo restano dov'erano, solo senza scalini. Forma e colori del
modello non cambiano.
"""
import json, struct
import numpy as np

ORLO, VITA = 0.335, 1.04        # fin dove arriva la gonna (metri da terra, a braccia aperte)
LARGO = 0.36                    # oltre ci sono solo le braccia
PASSAGGIO = 0.17                # da -PASSAGGIO a +PASSAGGIO si passa da una gamba all'altra
RAGGIO = 0.045                  # entro quanto si mediano i pesi dei vicini
GAMBE = ("UpLeg", "Leg")
SFUMA = 0.05                    # ai bordi della zona il peso nuovo sfuma in quello di prima


def _liscio(x):
    x = np.clip(x, 0.0, 1.0)
    return x * x * (3 - 2 * x)


def liscia(percorso):
    """Riscrive in posto (stessi byte, stessi accessor) i pesi della gonna; rende quanti vertici ha toccato."""
    d = bytearray(open(percorso, "rb").read())
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(bytes(d[20:20 + n]))
    base = 28 + n                                           # dove cominciano i dati binari

    def colonne(i):
        """gli indici dei byte di un accessor (anche interlacciato) e i suoi valori"""
        a = j["accessors"][i]; bv = j["bufferViews"][a["bufferView"]]
        dt = {5126: "<f4", 5121: "u1", 5123: "<u2"}[a["componentType"]]
        nc = {"VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        largo = np.dtype(dt).itemsize * nc
        passo = bv.get("byteStride") or largo
        dove = base + bv.get("byteOffset", 0) + a.get("byteOffset", 0) + np.arange(a["count"])[:, None] * passo + np.arange(largo)
        return dove, np.frombuffer(bytes(d), np.uint8)[dove].copy().view(dt).reshape(a["count"], nc)

    at = j["meshes"][0]["primitives"][0]["attributes"]
    P = colonne(at["POSITION"])[1].astype(float)
    dj, J = colonne(at["JOINTS_0"])
    dw, W0 = colonne(at["WEIGHTS_0"])
    assert W0.dtype == np.uint8 and J.dtype == np.uint8, "pesi non a 8 bit: non previsto"
    nomi = [j["nodes"][k]["name"].replace("mixamorig:", "") for k in j["skins"][0]["joints"]]
    D = np.zeros((len(P), len(nomi)))
    np.add.at(D, (np.repeat(np.arange(len(P)), 4), J.ravel()), W0.ravel() / 255.0)
    D /= D.sum(1, keepdims=True)

    col = lambda *x: [nomi.index(k) for k in x]
    tronco = col("Hips", "Spine", "Spine1", *[l + g for l in ("Left", "Right") for g in GAMBE])
    gonna = ((P[:, 1] > ORLO) & (P[:, 1] < VITA) & (np.abs(P[:, 0]) < LARGO) & (D[:, tronco].sum(1) > 0.98))
    v = np.where(gonna)[0]
    N = D[v].copy()

    # ---- le due gambe in proporzione a dove sta il vertice (la sinistra di lei è verso +x)
    sin = _liscio((P[v, 0] + PASSAGGIO) / (2 * PASSAGGIO))
    for g in GAMBE:
        s, r = nomi.index("Left" + g), nomi.index("Right" + g)
        tot = N[:, s] + N[:, r]
        N[:, s] = tot * sin; N[:, r] = tot * (1 - sin)

    # ---- la media coi vicini (due passate), per distanza nello spazio e non lungo la maglia: vale anche fra gli strati
    Q = P[v].astype(np.float32)
    d2 = ((Q[:, None, :] - Q[None, :, :]) ** 2).sum(2)
    peso = np.where(d2 < RAGGIO ** 2, np.exp(-d2 / (2 * (RAGGIO / 2) ** 2)), 0.0).astype(np.float32)
    peso /= peso.sum(1, keepdims=True)
    for _ in range(2):
        N = peso @ N

    # ---- ai bordi della zona (orlo e vita) si torna piano al peso di prima
    q = _liscio((P[v, 1] - ORLO) / SFUMA) * _liscio((VITA - P[v, 1]) / SFUMA)
    D[v] += q[:, None] * (N - D[v])

    # ---- di nuovo quattro ossa per vertice, a 8 bit, con la somma esatta di 255
    k = np.argsort(-D[v], axis=1)[:, :4]
    w = np.take_along_axis(D[v], k, 1)
    w /= w.sum(1, keepdims=True)
    w8 = np.floor(w * 255 + 0.5).astype(int)
    w8[:, 0] += 255 - w8.sum(1)                             # lo scarto va all'osso che pesa di più
    k[w8 == 0] = 0
    J[v] = k; W0[v] = w8
    buf = np.frombuffer(d, np.uint8).copy()
    buf[dj] = J; buf[dw] = W0
    open(percorso, "wb").write(buf.tobytes())
    return len(v)
