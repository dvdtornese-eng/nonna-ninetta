"""La pelle, le sopracciglia e i capelli di una donna di circa 75 anni (parte di `invecchia.py`).

Le coordinate sono quelle del modello non scalato: x a lato (la sua sinistra è +), y in su, z in avanti; in metri.
Occhi a (±0,033; 1,570), punta del naso a y 1,527, bocca a y 1,498, mento a y 1,455."""
import numpy as np

from invecchia_forma import da_linea, rumore, scalino, sfoca

MEZZO = -0.0014
LUMA = np.array([0.299, 0.587, 0.114], np.float32)

# Le rughe del viso, viste di fronte: (punti, mezza larghezza, profondità 0…1, specchiata). Quelle specchiate sono
# scritte per il lato x negativo rispetto al mezzo del viso.
RUGHE = [
    # fronte: tre solchi mossi, non continui
    ([(-0.046, 1.6035), (-0.025, 1.6065), (-0.004, 1.6050), (0.020, 1.6068), (0.043, 1.6032)], 0.0009, 0.75, False),
    ([(-0.038, 1.6132), (-0.015, 1.6160), (0.008, 1.6148), (0.036, 1.6128)], 0.0008, 0.62, False),
    ([(-0.022, 1.6218), (0.002, 1.6228), (0.026, 1.6212)], 0.0008, 0.40, False),
    # fra le sopracciglia
    ([(-0.0062, 1.5835), (-0.0075, 1.5912), (-0.0068, 1.5985)], 0.0008, 0.70, False),
    ([(0.0040, 1.5850), (0.0052, 1.5940)], 0.0007, 0.55, False),
    # zampe di gallina
    ([(-0.0465, 1.5722), (-0.0535, 1.5755), (-0.0605, 1.5772)], 0.0007, 0.85, True),
    ([(-0.0470, 1.5690), (-0.0550, 1.5684), (-0.0625, 1.5662)], 0.0007, 0.80, True),
    ([(-0.0460, 1.5658), (-0.0522, 1.5615), (-0.0580, 1.5552)], 0.0007, 0.75, True),
    # palpebra e borse sotto gli occhi
    ([(-0.0465, 1.5650), (-0.0385, 1.5615), (-0.0300, 1.5610), (-0.0210, 1.5645)], 0.0007, 0.45, True),
    ([(-0.0495, 1.5590), (-0.0400, 1.5540), (-0.0290, 1.5528), (-0.0180, 1.5585)], 0.0010, 0.75, True),
    ([(-0.0530, 1.5520), (-0.0420, 1.5455), (-0.0300, 1.5450)], 0.0008, 0.30, True),
    # dal naso alla bocca
    ([(-0.0205, 1.5285), (-0.0285, 1.5190), (-0.0340, 1.5080), (-0.0360, 1.4975), (-0.0355, 1.4900)], 0.0019, 0.76, True),
    # dagli angoli della bocca al mento
    ([(-0.0305, 1.4955), (-0.0335, 1.4860), (-0.0360, 1.4760), (-0.0355, 1.4680)], 0.0015, 0.55, True),
    # guance
    ([(-0.0560, 1.5380), (-0.0480, 1.5180), (-0.0450, 1.5000), (-0.0455, 1.4860)], 0.0009, 0.35, True),
    # labbro di sopra: le righe verticali
    ([(-0.0175, 1.5035), (-0.0188, 1.5120)], 0.0006, 0.45, True),
    ([(-0.0105, 1.5048), (-0.0112, 1.5115)], 0.0006, 0.50, True),
    ([(-0.0045, 1.5052), (-0.0048, 1.5095)], 0.0005, 0.35, True),
    ([(-0.0150, 1.4905), (-0.0165, 1.4840)], 0.0006, 0.35, True),
    ([(-0.0060, 1.4893), (-0.0062, 1.4838)], 0.0006, 0.30, True),
    # il solco del mento e la guancia che scende sulla mascella
    ([(-0.0150, 1.4800), (-0.0010, 1.4832), (0.0125, 1.4800)], 0.0014, 0.55, False),
    ([(-0.0560, 1.4920), (-0.0470, 1.4750), (-0.0360, 1.4660), (-0.0240, 1.4640)], 0.0028, 0.60, True),
    # collo: due anelli
    ([(-0.0500, 1.4420), (-0.0220, 1.4360), (0.0000, 1.4350), (0.0240, 1.4368), (0.0500, 1.4425)], 0.0011, 0.60, False),
    ([(-0.0440, 1.4280), (-0.0150, 1.4225), (0.0100, 1.4222), (0.0450, 1.4285)], 0.0010, 0.45, False),
]
# rilievi (positivi): borse, guance che scendono, le due corde del collo
RILIEVI = [
    ([(-0.0420, 1.5575), (-0.0320, 1.5560), (-0.0220, 1.5590)], 0.0024, 0.55, True),
    ([(-0.0330, 1.5200), (-0.0410, 1.5050), (-0.0420, 1.4920)], 0.0050, 0.60, True),
    ([(-0.0440, 1.4800), (-0.0390, 1.4715)], 0.0055, 0.55, True),
    ([(-0.0110, 1.4520), (-0.0150, 1.4380), (-0.0170, 1.4230)], 0.0032, 0.45, True),
]


def rughe(P: np.ndarray, davanti: np.ndarray):
    """(solco 0…1, rilievo 0…1) nei punti `P`; `davanti` 0…1 è quanto il punto è sul davanti di viso e collo"""
    solco = np.zeros(len(P), np.float32)
    rilievo = np.zeros(len(P), np.float32)
    dove = np.nonzero(davanti > 0.003)[0]
    Q = P[dove]
    # un filo di tremolio: una ruga dritta si vede disegnata
    x = Q[:, 0] + (rumore(Q / 0.0065, 11) - 0.5) * 0.0024
    y = Q[:, 1] + (rumore(Q / 0.0065, 12) - 0.5) * 0.0019
    viva = 0.72 + 0.56 * rumore(Q / 0.011, 13)
    s, r = np.zeros(len(Q), np.float32), np.zeros(len(Q), np.float32)
    for elenco, esito in ((RUGHE, s), (RILIEVI, r)):
        for punti, largo, fondo, specchio in elenco:
            versi = [punti]
            if specchio:
                versi.append([(2 * MEZZO - a, b + 0.0004) for a, b in punti])
            for n, p in enumerate(versi):
                d, t = da_linea(x, y, p)
                punta = np.clip(np.sin(np.pi * (0.04 + 0.92 * t)), 0, 1) ** 0.6
                forza = fondo * (1.0 if n == 0 else 0.9) * punta
                np.maximum(esito, forza * np.exp(-(d / largo) ** 2), out=esito)
    solco[dove] = np.clip(s * viva, 0, 1) * davanti[dove]
    rilievo[dove] = r * davanti[dove]
    return solco, rilievo


def grinze(P: np.ndarray, forza: np.ndarray) -> np.ndarray:
    """la trama fitta di pieghine della pelle anziana: righe sottili dove il rumore passa per la metà"""
    esito = 0.0
    for seme, scala, stira in ((21, 0.0046, (1.0, 2.1, 1.0)), (22, 0.0038, (2.0, 0.9, 1.4))):
        n = rumore(P / scala * np.array(stira), seme)
        esito = esito + np.exp(-((n - 0.5) / 0.045) ** 2)
    return esito * forza * 0.5


def altezza(P: np.ndarray, davanti: np.ndarray, crespo: np.ndarray) -> np.ndarray:
    """il rilievo della pelle in metri, da cui nascono le normali"""
    solco, rilievo = rughe(P, davanti)
    return (-0.00085 * solco + 0.00095 * rilievo - 0.00013 * grinze(P, crespo)
            + 0.00006 * (rumore(P / 0.0024, 31) - 0.5))


def zone(P: np.ndarray, N: np.ndarray):
    """(davanti di viso e collo, quanto è crespa la pelle), 0…1"""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    davanti = (scalino(0.0, 0.25, N[:, 2]) * scalino(-0.01, 0.015, z) * scalino(1.412, 1.424, y)
               * (1 - scalino(1.645, 1.66, y)) * (1 - scalino(0.066, 0.078, np.abs(x))))
    crespo = np.full(len(P), 0.55, np.float32)
    occhi = np.exp(-(((np.abs(x - MEZZO) - 0.045) / 0.022) ** 2) - ((y - 1.562) / 0.018) ** 2)
    collo = scalino(1.40, 1.42, y) * (1 - scalino(1.455, 1.47, y))
    mani = scalino(0.42, 0.55, np.abs(x))
    crespo += 0.45 * occhi + 0.45 * collo + 0.45 * mani
    crespo *= 1 - 0.45 * np.exp(-((y - 1.62) / 0.025) ** 2) * (y > 1.55)
    return davanti.astype(np.float32), np.clip(crespo, 0, 1)


def pelle(P, N, C, L, bordo) -> np.ndarray:
    """nuovo colore (0…1) dei punti di pelle: `C` il colore di prima, `bordo` 0…1 quanto si è sull'orlo di una toppa"""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    davanti, crespo = zone(P, N)
    liscia = sfoca(P, C, 0.0045)
    # via puntini e righe: ciò che stacca troppo dai vicini nello spazio (bianco di grembiule, grigio di vestito)
    viso = davanti * scalino(1.485, 1.50, y) * (1 - scalino(1.585, 1.60, y))  # occhi, naso, bocca: lì il disegno resta
    scarto = (C - liscia) @ LUMA
    strano = np.clip(np.maximum(scalino(0.045, 0.10, scarto), scalino(0.10, 0.20, -scarto) * (1 - viso)), 0, 1)
    tieni = (0.82 + 0.18 * viso) * (1 - strano) * (1 - 0.8 * bordo)
    c = liscia + (C - liscia) * tieni[:, None]

    # carnagione di campagna: più calda e un poco più scura, a chiazze leggere
    c = c * np.array([0.950, 0.912, 0.878], np.float32)
    c *= (1 + (rumore(P / 0.013, 1) - 0.5) * 0.11 + (rumore(P / 0.0042, 2) - 0.5) * 0.075)[:, None]
    rosso = scalino(0.55, 0.82, rumore(P / 0.019, 3))[:, None]
    c *= 1 + rosso * (np.array([1.015, 0.965, 0.96], np.float32) - 1)
    giallo = scalino(0.56, 0.85, rumore(P / 0.027, 4))[:, None]
    c *= 1 + giallo * (np.array([0.96, 0.94, 0.88], np.float32) - 1)
    guance = np.exp(-(((np.abs(x - MEZZO) - 0.043) / 0.016) ** 2) - ((y - 1.534) / 0.014) ** 2) * davanti
    naso = np.exp(-(((x - MEZZO) / 0.012) ** 2) - ((y - 1.527) / 0.009) ** 2) * davanti
    c *= 1 + (guance * 0.9 + naso * 0.7)[:, None] * (np.array([1.012, 0.945, 0.945], np.float32) - 1)

    # macchie dell'età: tempie, zigomi, fronte, dorso delle mani, avambracci
    peso = 0.35 + 0.9 * np.exp(-(((np.abs(x) - 0.058) / 0.016) ** 2) - ((y - 1.565) / 0.03) ** 2) \
        + 0.7 * scalino(0.45, 0.58, np.abs(x)) + 0.3 * (y > 1.595)
    for seme, scala, soglia, forza in ((41, 0.0042, 0.775, 0.55), (42, 0.0022, 0.80, 0.42)):
        macchia = scalino(soglia, soglia + 0.09, rumore(P / scala, seme) * 0.82 + rumore(P / (scala * 3.1), seme + 5) * 0.18)
        macchia = np.clip(macchia * peso * forza, 0, 0.6)[:, None]
        c *= 1 + macchia * (np.array([0.74, 0.60, 0.50], np.float32) - 1)

    # occhiaie e borse
    occhiaia = np.exp(-(((np.abs(x - MEZZO) - 0.031) / 0.016) ** 2) - ((y - 1.5585) / 0.0058) ** 2) * davanti
    palpebra = np.exp(-(((np.abs(x - MEZZO) - 0.033) / 0.018) ** 2) - ((y - 1.5785) / 0.0046) ** 2) * davanti
    c *= 1 + occhiaia[:, None] * (np.array([0.88, 0.82, 0.83], np.float32) - 1)
    c *= 1 + palpebra[:, None] * (np.array([0.90, 0.85, 0.83], np.float32) - 1)

    # labbra più pallide e sottili, l'orlo che si perde nella pelle
    ax = (x - MEZZO) / 0.031
    finestra = davanti * np.exp(-(ax ** 6)) * np.exp(-((y - 1.4975) / 0.0085) ** 4)
    rossezza = scalino(0.155, 0.215, (C[:, 0] - C[:, 1]) / np.maximum(C[:, 0], 0.05))
    labbra = finestra * rossezza
    pallido = (c @ LUMA)[:, None] * np.array([1.17, 0.91, 0.865], np.float32)
    c += (pallido - c) * (labbra * 0.42)[:, None]
    orlo = scalino(0.0034, 0.0068, np.abs(y - 1.4978)) * finestra
    c += (liscia * np.array([0.93, 0.86, 0.82], np.float32) - c) * (orlo * 0.6)[:, None]

    solco, rilievo = rughe(P, davanti)
    trama = grinze(P, crespo)
    c *= 1 - solco[:, None] * np.array([0.175, 0.250, 0.270], np.float32)
    c *= 1 + (rilievo * 0.045 - trama * 0.075)[:, None]
    return np.clip(c, 0, 1)


def normali_pelle(P, N, T, verso) -> np.ndarray:
    """normali (spazio tangente, verde in su) dal rilievo calcolato nello spazio: niente gradini fra le toppe"""
    davanti, crespo = zone(P, N)
    B = np.cross(N, T) * verso[:, None]
    passo = 0.0007
    h0 = altezza(P, davanti, crespo)
    st = (altezza(P + T * passo, davanti, crespo) - h0) / passo
    sb = (altezza(P + B * passo, davanti, crespo) - h0) / passo
    n = np.stack([-st, sb, np.ones_like(st)], 1)
    return n / np.linalg.norm(n, axis=1, keepdims=True)


def sopracciglia(P, c, davanti) -> np.ndarray:
    """brizzolate: peli grigi e bianchi al posto del castano, più rade verso le tempie"""
    x, y = P[:, 0], P[:, 1]
    ax = np.abs(x - MEZZO)
    dove = davanti * scalino(0.005, 0.011, ax) * (1 - scalino(0.053, 0.062, ax)) * scalino(1.5755, 1.579, y) \
        * (1 - scalino(1.594, 1.598, y))
    scuro = scalino(0.02, 0.17, 0.53 - (c @ LUMA)) * dove
    grigio = np.array([0.55, 0.51, 0.46], np.float32) * (0.75 + 0.5 * rumore(P / np.array([0.004, 0.0016, 0.004]), 51))[:, None]
    peli = scalino(0.62, 0.78, rumore(P / np.array([0.0028, 0.0009, 0.0028]), 52))
    grigio += (np.array([0.80, 0.77, 0.72], np.float32) - grigio) * (peli * 0.7)[:, None]
    forza = scuro * (0.78 - 0.24 * scalino(0.036, 0.055, ax))
    return c + (grigio - c) * forza[:, None]


def _ciocche(P: np.ndarray, crocchia: np.ndarray):
    """(ciocche, capelli) 0…1: righe lungo la pettinatura, dalla fronte alla crocchia; sulla crocchia a chiocciola"""
    testa = np.array([MEZZO, 1.572, -0.005])
    asse = crocchia - testa
    asse /= np.linalg.norm(asse)
    e1 = np.cross(asse, [0.0, 1.0, 0.0])
    e1 /= np.linalg.norm(e1)
    e2 = np.cross(asse, e1)

    def giro(centro, avvolgi):
        v = P - centro
        r = np.linalg.norm(v, axis=1) + 1e-9
        teta = np.arccos(np.clip(v @ asse / r, -1, 1))
        fi = np.arctan2(v @ e2, v @ e1) + avvolgi * teta + (rumore(P / 0.018, 61) - 0.5) * 0.055
        return fi, teta

    esiti = []
    vicino = scalino(0.036, 0.050, np.linalg.norm(P - crocchia, axis=1))
    for seme, raggio, lungo in ((62, 9.0, 1.1), (63, 68.0, 2.2)):
        valori = []
        for centro, avvolgi in ((testa, 0.0), (crocchia, 1.9)):
            fi, teta = giro(centro, avvolgi)
            k = raggio if avvolgi == 0.0 else raggio * 0.45
            valori.append(rumore(np.stack([np.cos(fi) * k, np.sin(fi) * k, teta * lungo], 1), seme))
        esiti.append(valori[1] + (valori[0] - valori[1]) * vicino)
    return esiti[0], esiti[1]


def capelli(P, L, crocchia):
    """nuovo colore dei capelli (grigi e bianchi) e il loro rilievo in normali piatte modulate"""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    ciocche, fini = _ciocche(P, crocchia)
    t = 0.54 + (ciocche - 0.5) * 0.34 + (fini - 0.5) * 0.60
    # più bianchi alle tempie e sull'attaccatura, più scuri sulla nuca
    tempie = scalino(0.045, 0.066, np.abs(x)) * scalino(-0.03, 0.02, z) * np.exp(-((y - 1.585) / 0.04) ** 2)
    attacco = scalino(0.04, 0.075, z) * scalino(1.60, 1.63, y)
    nuca = scalino(0.0, 0.07, -z) * (1 - scalino(1.53, 1.58, y))
    t += 0.20 * tempie - 0.04 * attacco - 0.12 * nuca
    scala = np.array([0.0, 0.30, 0.52, 0.72, 1.0])
    toni = np.array([[0.24, 0.22, 0.21], [0.35, 0.33, 0.31], [0.55, 0.53, 0.50], [0.73, 0.71, 0.68], [0.87, 0.85, 0.80]])
    c = np.stack([np.interp(t, scala, toni[:, k]) for k in range(3)], 1).astype(np.float32)
    ombra = np.clip(L / max(float(np.median(L)), 0.02), 0.55, 1.6)
    c *= (0.86 + 0.14 * ombra)[:, None]
    return np.clip(c, 0, 1), fini
