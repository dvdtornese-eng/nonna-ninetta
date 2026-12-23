"""I mattoni della sintesi e i suoni dei gesti, dei passi e dell'interfaccia. La scrittura sta in sintesi.py:
`python sintesi.py mestolo_ versa_` rifà solo quei nomi; `python sintesi_gesti.py` rifà i passi (tutte le varianti)."""
import numpy as np
from scipy import signal

FREQ = 32000
rng = np.random.default_rng(0)  # sintesi.scrivi() lo riporta al seme di ogni suono


# ---------- mattoni ----------
def t(sec):
    return np.arange(int(sec * FREQ)) / FREQ


def rumore(sec):
    return rng.standard_normal(int(sec * FREQ))


def rosa(sec):
    """Rumore rosa (−3 dB per ottava), più morbido del bianco."""
    n = int(sec * FREQ)
    s = np.fft.rfft(rng.standard_normal(n))
    s /= np.sqrt(np.maximum(1, np.arange(len(s))))
    x = np.fft.irfft(s, n)
    return x / np.abs(x).max() * 3


def banda(x, basso=None, alto=None, ordine=2):
    if basso and alto:
        sos = signal.butter(ordine, [basso, alto], "bandpass", fs=FREQ, output="sos")
    elif basso:
        sos = signal.butter(ordine, basso, "highpass", fs=FREQ, output="sos")
    else:
        sos = signal.butter(ordine, alto, "lowpass", fs=FREQ, output="sos")
    return signal.sosfilt(sos, x)


def lento(sec, hz):
    """Curva casuale morbida fra 0 e 1, che si chiude su sé stessa (per i cicli)."""
    n = int(sec * FREQ)
    punti = max(3, int(sec * hz))
    v = rng.random(punti)
    return np.interp(np.arange(n) / n * punti, np.arange(punti + 1), np.append(v, v[0]))


def colpo(sec, attacco, caduta):
    x = t(sec)
    return np.minimum(1, x / max(attacco, 1e-4)) * np.exp(-np.maximum(0, x - attacco) / caduta)


def tono(f, sec, armoniche=(1.0,)):
    """f può essere un numero o una curva (Hz, campione per campione)."""
    n = int(sec * FREQ)
    f = np.broadcast_to(f, n) if np.isscalar(f) else f[:n]
    fase = 2 * np.pi * np.cumsum(f) / FREQ
    return sum(a * np.sin(fase * (i + 1)) for i, a in enumerate(armoniche))


def metti(base, x, quando, forza=1.0, giro=False):
    """Somma x in base a partire da `quando` secondi; con `giro` la coda torna in testa (ciclo)."""
    i = int(quando * FREQ)
    if giro:
        idx = (np.arange(len(x)) + i) % len(base)
        np.add.at(base, idx, x * forza)
    else:
        n = min(len(x), len(base) - i)
        if n > 0:
            base[i:i + n] += x[:n] * forza


def ciclo(x, dissolvi=0.5):
    """Chiude il ciclo senza scalino: la coda si fonde con la testa (potenza costante)."""
    k = int(dissolvi * FREQ)
    su = np.sin(np.linspace(0, np.pi / 2, k))
    y = x[:-k].copy()
    y[:k] = y[:k] * su + x[-k:] * su[::-1]
    return y


def modi(sec, lista, attacco=0.0):
    """Un corpo che risuona: (frequenza Hz, ampiezza, caduta s) — legno, terracotta, metallo.
    Con `attacco` (s) il tono entra senza lo scatto del primo campione, che si sente come un clic."""
    x = t(sec)
    y = sum(a * np.sin(2 * np.pi * f * x + rng.uniform(0, 6)) * np.exp(-x / d) for f, a, d in lista)
    return y * np.minimum(1, x / attacco) if attacco else y


def curva(sec, punti):
    """Frequenza o forza che passa per i punti (frazione del tempo, valore)."""
    u = t(sec) / sec
    return np.interp(u, [p[0] for p in punti], [p[1] for p in punti])


def granuli(sec, quanti, f_min, f_max, durata, forma=None):
    """Tanti piccoli urti: ghiaia, semi, foglie, farina."""
    base = np.zeros(int(sec * FREQ))
    for _ in range(quanti):
        d = durata * rng.uniform(0.5, 1.8)
        f = rng.uniform(f_min, f_max)
        g = banda(rumore(d), f * 0.7, min(f * 1.4, FREQ * 0.45)) * colpo(d, 0.001, d / 4)
        q = rng.random() if forma is None else forma()
        metti(base, g, q * (sec - d), rng.uniform(0.3, 1.0))
    return base


# ---------- cucina, orto, passi, interfaccia ----------
def farina(v):
    d = 0.5
    x = banda(rumore(d), 900, 5200, 1) * colpo(d, 0.05, 0.11) * (0.7 + 0.3 * lento(d, 30))
    return x * 0.5 + banda(rumore(d), 100, 450) * colpo(d, 0.004, 0.035) * 1.4 + granuli(d, 60, 3000, 8000, 0.004) * 0.15


def taglio(v):
    x = np.zeros(int(0.32 * FREQ))
    metti(x, banda(rumore(0.07), 2200, 9000) * colpo(0.07, 0.02, 0.012), 0.0, 0.35)    # la lama che affonda
    tag = modi(0.22, [(190 + 25 * v, 1, 0.035), (460 + 40 * v, 0.6, 0.025), (1150 + 90 * v, 0.3, 0.012)])
    metti(x, tag + banda(rumore(0.22), 1000, 6000) * colpo(0.22, 0.0005, 0.006) * 0.8, 0.045)   # il tagliere
    return x


def secchio_giu(v):
    d = 1.3
    x = np.zeros(int(d * FREQ))
    for i in range(7 - v):          # la carrucola che gira
        metti(x, modi(0.12, [(620 + 20 * v, 0.5, 0.03), (1540, 0.3, 0.02)]) + banda(rumore(0.12), 800, 2500) * colpo(0.12, 0.02, 0.03) * 0.5, i * 0.11 * (1 - i * 0.02), 0.35)
    splash = banda(rumore(0.45), 300, 4000) * colpo(0.45, 0.01, 0.09) + banda(rumore(0.45), 80, 400) * colpo(0.45, 0.004, 0.07) * 1.5
    metti(x, splash, 0.8)
    return x


def secchio_su(v):
    d = 1.4
    x = np.zeros(int(d * FREQ))
    for i in range(8):
        f = curva(0.13, [(0, 540), (1, 660)]) * rng.uniform(0.95, 1.08)
        cigolio = tono(f, 0.13, (1, 0.5, 0.25)) * np.sin(np.pi * t(0.13) / 0.13) ** 2 * 0.12
        metti(x, cigolio + banda(rumore(0.13), 500, 1800) * colpo(0.13, 0.03, 0.03) * 0.25, i * 0.15 + 0.02 * v)
    for _ in range(14):             # gocce che ricadono
        metti(x, goccia(), rng.uniform(0.2, d - 0.1), rng.uniform(0.05, 0.3))
    return x


def pari(x, cresta_db):
    """Smussa i picchi (senza tagliarli netti) finché fra il picco e i 100 ms più pieni restano `cresta_db` dB.
    sintesi.scrivi() porta tutti al medesimo picco: così le varianti di uno stesso suono escono anche ugualmente forti."""
    x = x / (np.abs(x).max() + 1e-9)
    n = min(len(x), int(0.1 * FREQ))
    for spinta in np.geomspace(0.3, 12, 60):
        y = np.tanh(x * spinta)
        corpo = np.sqrt(np.convolve(y ** 2, np.ones(n) / n, "valid").max())
        if 20 * np.log10(np.abs(y).max() / corpo) <= cresta_db:
            break
    return y


def goccia():
    d = 0.07
    f0 = rng.uniform(700, 1700)
    return tono(curva(d, [(0, f0), (1, f0 * 1.7)]), d) * colpo(d, 0.002, 0.015)


def bolla(f, caduta, sale=0.35):
    """Una bolla nel liquido: un tono brevissimo che sale — è questo che fa «glu» e non «fff»."""
    sec = caduta * 5
    x = t(sec)
    fase = 2 * np.pi * np.cumsum(f * (1 + sale * x / sec)) / FREQ
    return np.sin(fase) * np.exp(-x / caduta) * np.minimum(1, x / 0.0015)


def scoppio(f, caduta):
    """Uno scoppiettio d'olio: uno schiocco secco che risuona appena."""
    sec = caduta * 6
    x = t(sec)
    return (0.6 * np.sin(2 * np.pi * f * x) + 0.4 * rumore(sec)) * np.exp(-x / caduta)


def versa_acqua(v):
    d = 1.3
    x = banda(rumore(d), 500, 3500, 1) * curva(d, [(0, 0), (0.12, 0.3), (0.8, 0.22), (1, 0)]) * (0.5 + 0.5 * lento(d, 16))
    for _ in range(110):
        u = rng.random() ** 0.9
        g = goccia()
        metti(x, g * (1 + u), u * (d - 0.1), rng.uniform(0.05, 0.25))
    return x * curva(d, [(0, 0), (0.05, 1), (0.85, 1), (1, 0)])


def legna(v):
    x = np.zeros(int(0.8 * FREQ))
    for i, q in enumerate([0.0, 0.16 + 0.03 * v, 0.34]):
        base = rng.uniform(180, 320)
        metti(x, modi(0.3, [(base, 1, 0.05), (base * 2.7, 0.6, 0.03), (base * 5.1, 0.3, 0.015)]) + banda(rumore(0.3), 600, 5000) * colpo(0.3, 0.0005, 0.008), q, 1.0 - 0.25 * i)
    return x


def mescola(v):
    d = 1.1                             # il mestolo che gira nel brodo: l'onda, le bolle, il legno sul coccio
    giro = 0.5 + 0.5 * np.sin(2 * np.pi * (1.8 + 0.2 * v) * t(d) - 1.5)
    x = banda(rumore(d), 220, 600) * giro * 0.11 + banda(rumore(d), 600, 1600) * giro ** 3 * 0.14
    for _ in range(46):
        q = rng.uniform(0, d - 0.15)
        metti(x, bolla(rng.uniform(350, 1300), rng.uniform(0.006, 0.018), 0.5), q, 0.02 + rng.uniform(0.02, 0.15) * giro[int(q * FREQ)])
    for q in [0.18, 0.72]:
        metti(x, modi(0.18, [(820 + 60 * v, 0.6, 0.022), (1930, 0.3, 0.012), (340, 0.5, 0.03)], 0.0015), q + rng.uniform(-0.03, 0.03), 0.5)
    return x * curva(d, [(0, 0), (0.08, 1), (0.85, 1), (1, 0)])


def vapore(v):
    d = 1.1
    return banda(rumore(d), 2800 + 300 * v, 9000, 1) * curva(d, [(0, 0), (0.08, 1), (0.35, 0.55), (1, 0)]) * (0.75 + 0.25 * lento(d, 22))


def zappa(v):
    x = np.zeros(int(0.55 * FREQ))
    metti(x, banda(rumore(0.3), 70, 500) * colpo(0.3, 0.003, 0.05) * 2.2 + modi(0.3, [(95 + 8 * v, 1, 0.06)]), 0.0)
    metti(x, granuli(0.4, 90, 800, 4500, 0.012, lambda: rng.beta(1.2, 4)), 0.02, 0.8)
    metti(x, modi(0.2, [(2350 + 150 * v, 1, 0.03), (3900, 0.5, 0.02)]), 0.004, 0.07)   # un sasso sulla lama
    return x


def semina(v):
    return granuli(0.7, 46, 2500, 9000, 0.007, lambda: rng.beta(2, 3)) + banda(rumore(0.7), 500, 2500) * colpo(0.7, 0.1, 0.14) * 0.08


def soffia(v):
    d = 0.9
    x = banda(rumore(d), 450 + 60 * v, 2600) * curva(d, [(0, 0), (0.18, 1), (0.6, 0.7), (1, 0)])
    return x + banda(rumore(d), 150, 500) * curva(d, [(0, 0), (0.2, 1), (1, 0)]) * 0.6


def passo(v, suolo):
    """Un passo della nonna: il tacco, poi (un attimo dopo) la punta, ognuno con la grana del terreno. Il colpo basso
    da solo sul telefono non si sente: c'è sempre anche un corpo a qualche centinaio di hertz."""
    d = 0.3
    x = np.zeros(int(d * FREQ))
    punta = 0.065 + 0.012 * v
    tonfo_basso = banda(rumore(0.09), 80, 380) * colpo(0.09, 0.003, 0.018) * 1.6
    corpo = modi(0.09, [(190 + 18 * v, 0.5, 0.012), (430 + 35 * v, 0.3, 0.008)], 0.002)

    def fruscio(sec, basso, alto, attacco, caduta, grana):
        """Rumore che si sbriciola: l'ampiezza trema fitta, così non pare un soffio."""
        return banda(rumore(sec), basso, alto, 1) * colpo(sec, attacco, caduta) * (0.15 + lento(sec, grana) ** 2 * 1.7)

    if suolo == "ghiaia":
        metti(x, tonfo_basso + corpo, 0.0, 0.45)
        metti(x, granuli(0.16, 34, 1300, 7000, 0.008, lambda: rng.beta(1.5, 3)), 0.0)
        metti(x, granuli(0.18, 28, 1800, 7500, 0.007, lambda: rng.beta(2, 3)), punta, 0.8)
    elif suolo == "terra":
        metti(x, tonfo_basso + corpo * 0.8, 0.0)
        metti(x, fruscio(0.14, 300, 1700, 0.01, 0.028, 110), 0.0, 0.9)
        metti(x, fruscio(0.14, 500, 2400, 0.018, 0.03, 130), punta, 0.34)
        metti(x, granuli(0.2, 16, 700, 2800, 0.01, lambda: rng.beta(1.6, 3)), 0.0, 0.3)
    elif suolo == "erba":
        metti(x, tonfo_basso + corpo * 0.5, 0.0, 0.5)
        metti(x, fruscio(0.17, 900, 4500, 0.02, 0.035, 160), 0.0, 0.55)
        metti(x, fruscio(0.19, 1600, 6500, 0.04, 0.04, 190), punta, 0.4)
        metti(x, granuli(0.24, 34, 2000, 6500, 0.006, lambda: rng.beta(2, 2.5)), 0.0, 0.22)
    elif suolo == "foglie":
        metti(x, tonfo_basso + corpo, 0.0, 0.35)
        metti(x, granuli(0.2, 26, 2000, 9000, 0.009, lambda: rng.beta(1.6, 3)), 0.0, 0.9)
        metti(x, granuli(0.19, 22, 1300, 6000, 0.012, lambda: rng.beta(2, 3)), punta, 0.7)
        metti(x, fruscio(0.2, 1500, 7000, 0.03, 0.045, 90), 0.02, 0.2)
    elif suolo == "bagnato":
        metti(x, tonfo_basso + corpo * 0.6, 0.0)
        metti(x, banda(rumore(0.1), 900, 4500, 1) * colpo(0.1, 0.006, 0.018), 0.004, 0.55)
        metti(x, fruscio(0.13, 400, 2200, 0.035, 0.025, 120), punta, 0.6)
        for _ in range(9):
            metti(x, bolla(rng.uniform(700, 2200), rng.uniform(0.003, 0.008), 0.6), rng.uniform(0.01, 0.17), rng.uniform(0.06, 0.2))
    else:  # pietra e cotto: la suola sul duro, poi la ciabatta che struscia appena
        cotto = suolo == "cotto"
        risuona = ([(240 + 25 * v, 0.8, 0.016), (480 + 30 * v, 0.5, 0.012), (940 + 40 * v, 0.2, 0.007)] if cotto else
                   [(520 + 45 * v, 0.55, 0.009), (1150 + 60 * v, 0.35, 0.006), (2300 + 90 * v, 0.12, 0.003)])
        schiocco = banda(rumore(0.03), 1100, 4000 if cotto else 6000) * colpo(0.03, 0.0006, 0.004)
        metti(x, tonfo_basso, 0.0, 0.55)
        metti(x, modi(0.09, risuona, 0.001), 0.0, 0.9)
        metti(x, schiocco, 0.0, 0.45 if cotto else 0.8)
        metti(x, modi(0.07, risuona, 0.001), punta, 0.22)
        metti(x, schiocco, punta, 0.14)
        metti(x, fruscio(0.12, 800 if cotto else 1500, 3000 if cotto else 5500, 0.025, 0.022, 150), punta, 0.1 if cotto else 0.13)
    return pari(x, 13)


def tocco(v):
    f = [880, 990, 830][v]
    return modi(0.16, [(f, 1, 0.025), (f * 2.76, 0.25, 0.012)]) * curva(0.16, [(0, 0), (0.02, 1), (1, 1)])


def pagina(v):
    d = 0.3
    u = curva(d, [(0, 0), (0.25, 1), (0.5, 0.25), (0.7, 0.8), (1, 0)])
    return banda(rumore(d), 1500 + 250 * v, 7500, 1) * u * (0.5 + 0.5 * lento(d, 45))


def timer():
    x = np.zeros(int(1.6 * FREQ))
    for q in [0.0, 0.36, 0.72]:     # un campanello da cucina, tre rintocchi
        metti(x, modi(0.8, [(1318, 1, 0.22), (2637, 0.35, 0.12), (3520, 0.18, 0.07), (1324, 0.5, 0.25)]) * curva(0.8, [(0, 0), (0.006, 1), (1, 0.6)]), q)
    return x


def festa():
    x = np.zeros(int(1.5 * FREQ))
    for i, f in enumerate([523.25, 659.25, 783.99, 1046.5]):
        d = 0.9
        metti(x, modi(d, [(f, 1, 0.28), (f * 2, 0.3, 0.14), (f * 3.01, 0.12, 0.07)]) * curva(d, [(0, 0), (0.008, 1), (1, 0.5)]), i * 0.13)
    return x


def sfrigolio():
    d = 2.4                             # qualcosa che cala nell'olio: lo «tsss» subito, poi scoppiettii che si diradano
    forza = curva(d, [(0, 0), (0.02, 1), (0.14, 0.6), (0.45, 0.28), (1, 0)])
    x = banda(rumore(d), 2000, 8000, 1) * forza * (0.06 + 0.4 * lento(d, 28) ** 2)
    for _ in range(430):
        u = rng.beta(1.1, 2.6)
        metti(x, scoppio(rng.uniform(1400, 6500), rng.uniform(0.0004, 0.002)), u * (d - 0.02),
              (0.04 + 0.6 * rng.random() ** 4) * (1 - 0.7 * u))
    for _ in range(60):
        u = rng.beta(1.2, 3)
        metti(x, bolla(rng.uniform(850, 1900), rng.uniform(0.004, 0.01)), u * (d - 0.08), 0.22 * (1 - u))
    return np.tanh(x * 1.5) * curva(d, [(0, 0), (0.01, 1), (0.7, 1), (1, 0)])


# ---------- gesti nuovi ----------
def barattolo(v):
    x = np.zeros(int(0.7 * FREQ))       # il coperchio che gira e il vetro che si appoggia
    metti(x, banda(rumore(0.18), 1200, 5000) * curva(0.18, [(0, 0), (0.3, 1), (1, 0)]) * (0.4 + 0.6 * lento(0.18, 40)), 0.02, 0.25)
    vetro = modi(0.3, [(1420 + 90 * v, 1, 0.05), (2930 + 120 * v, 0.55, 0.03), (4650, 0.25, 0.015)])
    metti(x, vetro, 0.25, 0.5)
    metti(x, modi(0.25, [(230 + 15 * v, 1, 0.03), (610, 0.4, 0.02)]) + banda(rumore(0.25), 800, 5000) * colpo(0.25, 0.0005, 0.006), 0.4, 0.9)
    return x


def olive(v):
    x = np.zeros(int(0.8 * FREQ))       # piccoli frutti che cadono nel coccio, uno dopo l'altro e mai a passo
    quante = 9 + v * 2
    for i in range(quante):
        d = 0.1
        g = modi(d, [(rng.uniform(520, 900), 1, 0.012), (rng.uniform(1700, 2600), 0.35, 0.008)]) + banda(rumore(d), 300, 1800) * colpo(d, 0.001, 0.008)
        metti(x, g, 0.01 + (i + rng.uniform(0, 0.8)) * 0.62 / quante, rng.uniform(0.55, 1.0))
    return pari(x, 14)


def posa(v):
    d = 0.35                            # qualcosa appoggiato sul tavolo di legno
    x = modi(d, [(170 + 25 * v, 1, 0.04), (430 + 40 * v, 0.55, 0.025), (980 + 60 * v, 0.25, 0.012)])
    return x + banda(rumore(d), 500, 4000) * colpo(d, 0.001, 0.008) * 0.6


def impasto(v):
    d = 0.55                            # il palmo che schiaccia la pasta: tonfo morbido e un po' di appiccicaticcio
    corpo = banda(rumore(d), 70, 320) * curva(d, [(0, 0), (0.12 + 0.02 * v, 1), (0.45, 0.35), (1, 0)]) * 2.2
    molle = banda(rumore(d), 500 + 90 * v, 1700) * curva(d, [(0, 0), (0.2, 0.8), (0.5, 0.2), (0.72, 0.35), (1, 0)]) * lento(d, 38) ** 2
    return corpo + molle * 0.9 + modi(d, [(105 + 9 * v, 0.6, 0.05)])


def coltello(v):
    x = np.zeros(int(0.22 * FREQ))      # la lama che batte sul tagliere di legno
    metti(x, banda(rumore(0.03), 3000, 9000) * colpo(0.03, 0.006, 0.005), 0.0, 0.25)
    legno = modi(0.2, [(240 + 22 * v, 1, 0.028), (590 + 45 * v, 0.7, 0.018), (1380 + 110 * v, 0.35, 0.009)])
    metti(x, legno + banda(rumore(0.2), 1200, 7000) * colpo(0.2, 0.0004, 0.004) * 0.9, 0.012)
    return x


def mestolo():
    s = 4.0                             # ciclo: tre giri; l'onda che gira, le bolle, il legno che struscia e tocca il coccio
    giro = 0.5 + 0.5 * np.sin(2 * np.pi * (3 / s) * t(s))
    x = ciclo(banda(rosa(s + 0.4), 180, 520), 0.4) * (0.04 + 0.04 * (1 - giro))
    x += ciclo(banda(rosa(s + 0.4), 520, 1400), 0.4) * (0.01 + 0.13 * giro ** 2)
    for k in range(3):
        q = k * s / 3
        strisc = banda(rumore(0.55), 900, 2600) * np.sin(np.pi * t(0.55) / 0.55) ** 2 * (0.2 + lento(0.55, 70) ** 2)
        metti(x, strisc, q + 0.62, 0.07, giro=True)
        metti(x, modi(0.16, [(760 + 40 * k, 0.6, 0.02), (1750, 0.25, 0.011), (320, 0.5, 0.028)], 0.0015), q + 0.33 + rng.uniform(-0.05, 0.05), 0.38, giro=True)
        for _ in range(26):             # le bolle si addensano quando il mestolo passa davanti (s/12 dopo l'inizio del giro)
            metti(x, bolla(rng.uniform(320, 1200), rng.uniform(0.007, 0.022), 0.5), q + s / 12 + rng.normal(0, 0.24),
                  rng.uniform(0.025, 0.14), giro=True)
    return x


def versa():
    s = 3.0                             # ciclo: il filo che cade nel vaso: bolle che cantano, il «glu», pochissimo fruscio
    x = ciclo(banda(rumore(s + 0.3), 380, 540), 0.3) * (0.04 + 0.05 * lento(s, 9))       # la cassa del vaso
    x += ciclo(banda(rumore(s + 0.3), 950, 1350), 0.3) * (0.025 + 0.055 * lento(s, 13))
    x += ciclo(banda(rumore(s + 0.3), 1800, 5000, 1), 0.3) * (0.006 + 0.014 * lento(s, 19))
    for _ in range(int(s * 230)):       # le bollicine, più fitte in basso
        metti(x, bolla(550 * 5 ** rng.random() ** 1.3, rng.uniform(0.003, 0.011), rng.uniform(0.15, 0.6)),
              rng.uniform(0, s), 0.015 + 0.14 * rng.random() ** 3, giro=True)
    for _ in range(int(s * 7)):         # le bolle grosse
        metti(x, bolla(rng.uniform(260, 480), rng.uniform(0.016, 0.03), 0.7), rng.uniform(0, s), rng.uniform(0.06, 0.18), giro=True)
    return x


def versa_fine(v):
    x = np.zeros(int(0.8 * FREQ))       # le ultime gocce
    for i in range(5 - v):
        metti(x, goccia(), 0.02 + i * (0.09 + 0.025 * i), 1.0 - 0.15 * i)
    return x


def tonfo(v):
    d = 0.7                             # il secchio che tocca l'acqua in fondo al pozzo
    x = banda(rumore(d), 250, 3000) * colpo(d, 0.008, 0.09) + banda(rumore(d), 60, 320) * colpo(d, 0.004, 0.1) * 2.0
    for _ in range(12):
        metti(x, goccia(), rng.uniform(0.08, d - 0.1), rng.uniform(0.05, 0.25 + 0.05 * v))
    return x


def spolvera(v):
    x = np.zeros(int(0.6 * FREQ))       # due passate di mano sulla farina
    for q, forza in [(0.02, 1.0), (0.27 + 0.03 * v, 0.7)]:
        d = 0.24
        metti(x, banda(rumore(d), 1800, 7500, 1) * curva(d, [(0, 0), (0.35, 1), (1, 0)]) * (0.6 + 0.4 * lento(d, 60)), q, forza)
    return x


def mattarello(v):
    d = 0.9                             # il legno che rotola sulla spianatoia, avanti
    andare = curva(d, [(0, 0), (0.18, 1), (0.7, 0.8), (1, 0)])
    rotola = 0.55 + 0.45 * np.sin(2 * np.pi * (7 + v) * t(d))
    x = (banda(rumore(d), 90, 650) * 1.6 + banda(rumore(d), 900, 3000) * 0.18) * andare * rotola
    metti(x, modi(0.2, [(260 + 20 * v, 1, 0.03), (700, 0.4, 0.018)]), 0.02, 0.25)
    return x


def orecchietta(v):
    d = 0.24                            # la punta del coltello che trascina la pasta, poi il pollice che la rivolta
    x = banda(rumore(d), 700 + 120 * v, 3200) * curva(d, [(0, 0), (0.15, 1), (0.6, 0.45), (0.75, 0), (1, 0)]) * (0.4 + 0.6 * lento(d, 90))
    metti(x, modi(0.06, [(330 + 30 * v, 1, 0.012), (900, 0.3, 0.008)]), 0.17, 0.7)
    return x


def ceramica(f, d, caduta):
    return modi(d, [(f, 1, caduta), (f * 2.32, 0.5, caduta * 0.55), (f * 3.9, 0.22, caduta * 0.3)])


def piatto(v):
    x = np.zeros(int(0.5 * FREQ))       # il piatto di coccio posato
    metti(x, ceramica(980 + 70 * v, 0.35, 0.06) + banda(rumore(0.35), 700, 6000) * colpo(0.35, 0.0005, 0.006) * 0.7, 0.0)
    metti(x, ceramica(1010 + 70 * v, 0.25, 0.03), 0.075, 0.35)
    return x


def bicchiere(v):
    return ceramica(1850 + 140 * v, 0.5, 0.11) * curva(0.5, [(0, 0), (0.004, 1), (1, 1)])


def cesto(v):
    d = 0.5                             # i vimini che scricchiolano
    return granuli(d, 34, 600, 3200, 0.012, lambda: rng.beta(2, 3)) + modi(d, [(190 + 20 * v, 0.3, 0.05)])


def forno_apre(v):
    d = 0.8                             # il chiusino di ferro che striscia sulla pietra
    x = banda(rumore(d), 500, 2800) * curva(d, [(0, 0), (0.1, 1), (0.6, 0.6), (0.75, 0), (1, 0)]) * (0.35 + 0.65 * lento(d, 45))
    metti(x, modi(0.2, [(420 + 30 * v, 0.6, 0.04), (1130, 0.3, 0.03)]), 0.56, 0.7)
    return x


def forno_chiude(v):
    x = np.zeros(int(0.7 * FREQ))
    metti(x, banda(rumore(0.25), 500, 2500) * curva(0.25, [(0, 0), (0.5, 1), (1, 0)]) * (0.4 + 0.6 * lento(0.25, 45)), 0.0, 0.5)
    metti(x, modi(0.45, [(150 + 12 * v, 1, 0.07), (420, 0.6, 0.05), (1130, 0.25, 0.04)]) + banda(rumore(0.45), 300, 4000) * colpo(0.45, 0.001, 0.015), 0.22)
    return x


def bravo():
    x = np.zeros(int(1.1 * FREQ))       # due note calde che salgono (sol, do)
    for q, f, d in [(0.0, 392.0, 0.6), (0.17, 523.25, 0.9)]:
        nota = modi(d, [(f, 1, 0.22), (f * 2, 0.22, 0.1), (f * 3, 0.06, 0.05)])
        metti(x, nota * curva(d, [(0, 0), (0.02, 1), (0.8, 0.8), (1, 0)]), q)
    return x


def voltapagina(v):
    d = 0.2                             # un foglio di quaderno girato piano
    u = curva(d, [(0, 0), (0.35, 1), (0.65, 0.3), (1, 0)])
    return banda(rumore(d), 1200 + 200 * v, 5000, 1) * u * (0.6 + 0.4 * lento(d, 30))


def foglio(v):
    d = 0.26                            # il foglio delle ricette che scivola: un soffio e un appoggio morbido
    x = banda(rumore(d), 300 + 40 * v, 2200, 1) * curva(d, [(0, 0), (0.5, 0.7), (0.8, 0.2), (1, 0)])
    metti(x, modi(0.07, [(180 + 20 * v, 1, 0.012), (410, 0.4, 0.008)]), 0.18, 0.5)
    return x


def pala(v):
    d = 0.75                            # la pala di legno che entra nel forno strisciando sul cotto, poi si sfila
    striscia = banda(rumore(d), 250, 3200, 1) * curva(d, [(0, 0), (0.15, 1), (0.4, 0.5), (0.55, 0.1), (0.7, 0.8), (1, 0)])
    x = striscia * (0.45 + 0.55 * lento(d, 55))
    metti(x, modi(0.2, [(150 + 15 * v, 1, 0.03), (390 + 30 * v, 0.6, 0.018)]), 0.3, 1.4)
    return x


def friggere():
    s = 4.0                             # ciclo: l'olio che frigge: scoppiettii a grappoli, bollicine e un velo che trema
    x = ciclo(banda(rumore(s + 0.4), 1800, 7500, 1), 0.4) * (0.012 + 0.08 * lento(s, 23) ** 2) * (0.6 + 0.6 * lento(s, 3))
    agita = lento(s, 5)                 # dove l'olio si agita, gli scoppiettii si addensano
    quanti = 0
    while quanti < int(s * 190):
        q = rng.uniform(0, s - 0.001)
        if rng.random() > 0.2 + 0.8 * agita[int(q * FREQ)]:
            continue
        metti(x, scoppio(rng.uniform(1400, 6500), rng.uniform(0.0004, 0.0018)), q, 0.05 + 0.6 * rng.random() ** 4, giro=True)
        quanti += 1
    for _ in range(int(s * 34)):        # le bollicine attorno ai pezzi
        metti(x, bolla(rng.uniform(900, 2100), rng.uniform(0.004, 0.009)), rng.uniform(0, s), rng.uniform(0.05, 0.2), giro=True)
    return np.tanh(x * 1.6)


# ---------- scrittura dei passi ----------
VARIANTI_PASSO = 4  ## il suono più ripetuto del gioco: una variante in più degli altri
PICCHI_PASSO = {"ghiaia": -8, "terra": -9, "erba": -11, "foglie": -10, "bagnato": -10, "pietra": -9, "cotto": -9}


def passi(scrivi):
    """Tutti i passi, con la scrittura di sintesi.py (stesso seme, stessi file da qualunque parte si parta)."""
    for suolo, picco in PICCHI_PASSO.items():
        for v in range(VARIANTI_PASSO):
            scrivi(f"passo_{suolo}_{v + 1}", lambda: passo(v, suolo), picco)


if __name__ == "__main__":  # rifà solo i passi (gli altri suoni di qui: python sintesi.py mestolo_ versa_ …)
    import shutil
    import sys
    import tempfile
    from pathlib import Path

    sys.dont_write_bytecode = True
    import sintesi

    vera = sintesi.QUI
    with tempfile.TemporaryDirectory() as prova:  # il file di passaggio non si incrocia con un altro giro di sintesi.py
        sintesi.QUI = Path(prova)
        sintesi.passi(sintesi.scrivi)
        for f in Path(prova).glob("*.ogg"):
            shutil.copyfile(f, vera / f.name)
    print("passi rifatti")
