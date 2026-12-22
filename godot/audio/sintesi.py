#!/usr/bin/env python3
"""Ambiente ed effetti della masseria, tutti creati con la sintesi (nessun campione di altri).

    nice -n 10 /home/claude/voci/v/bin/python sintesi.py        # riscrive audio/effetti/*.ogg

Il caso ha un seme fisso per ogni suono: rifacendo il giro escono gli stessi file.
I suoni che si ripetono hanno più varianti (nome_1, nome_2…), scelte a caso dal gioco.
"""
import subprocess
import sys
import zlib
from pathlib import Path

sys.dont_write_bytecode = True
import numpy as np
import soundfile as sf
from scipy import signal

FREQ = 32000
QUI = Path(__file__).resolve().parent / "effetti"
rng = np.random.default_rng(0)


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


def modi(sec, lista):
    """Un corpo che risuona: (frequenza Hz, ampiezza, caduta s) — legno, terracotta, metallo."""
    x = t(sec)
    return sum(a * np.sin(2 * np.pi * f * x + rng.uniform(0, 6)) * np.exp(-x / d) for f, a, d in lista)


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


# ---------- ambiente (cicli) ----------
def mare():
    s = 14.0
    x = ciclo(banda(rosa(s + 1), 60, 500), 1.0) * (0.35 + 0.25 * lento(s, 0.3))
    for k, q in enumerate([0.5, 5.2, 9.6]):     # tre onde: si gonfiano, rompono, si ritirano
        d = rng.uniform(4.0, 4.8)
        u = t(d) / d
        su = np.where(u < 0.4, (u / 0.4) ** 2, np.exp(-(u - 0.4) * 5))
        metti(x, banda(rosa(d), 120, 1400) * su, q, 0.55, giro=True)
        sch = np.clip((u - 0.34) / 0.1, 0, 1) * np.exp(-np.maximum(0, u - 0.44) * 4.5)
        metti(x, banda(rumore(d), 1500, 6000) * sch * (0.6 + 0.4 * lento(d, 14)), q, 0.09, giro=True)
    return x


def vento():
    s = 11.0
    a = banda(rosa(s + 1), 90, 420)
    b = banda(rosa(s + 1), 420, 1100)
    c = banda(rumore(s + 1), 1800, 4500)
    g1, g2 = lento(s + 1, 0.35), lento(s + 1, 0.5)
    return ciclo(a * (0.5 + 0.7 * g1) + b * 0.55 * g2 ** 2 + c * 0.03 * (g1 * g2), 1.0)


def cicale():
    s = 9.0
    x = np.zeros(int(s * FREQ))
    for f, ritmo, fase, forza in [(4600, 182, 0.0, 1.0), (5350, 214, 2.1, 0.6), (4150, 161, 4.0, 0.45)]:
        porta = banda(rumore(s), f * 0.92, f * 1.08, 3)
        battito = np.clip(np.sin(2 * np.pi * ritmo * t(s)), 0, 1) ** 0.4     # il «tremito» delle cicale
        onda = 0.45 + 0.55 * np.sin(2 * np.pi * (2 / s) * t(s) + fase) ** 2  # sale e cala, intera nel ciclo
        x += porta * battito * onda * forza
    return x


def grilli():
    s = 8.0
    x = np.zeros(int(s * FREQ))
    for f, periodo, forza, sfaso in [(4350, 0.8, 1.0, 0.05), (4720, 1.0, 0.45, 0.41), (3950, 1.6, 0.3, 0.9)]:
        for k in range(int(round(s / periodo))):
            for j in range(3):
                d = 0.028
                g = tono(f * rng.uniform(0.995, 1.005), d, (1, 0.08)) * np.sin(np.pi * t(d) / d) ** 2
                metti(x, g, sfaso + k * periodo + j * 0.042, forza, giro=True)
    return x + banda(rumore(s), 3000, 7000) * 0.006


def pioggia():
    s = 9.0
    x = ciclo(banda(rumore(s + 1), 700, 7000, 1), 1.0) * (0.16 + 0.04 * lento(s, 2)) + ciclo(banda(rosa(s + 1), 100, 700), 1.0) * 0.12
    for _ in range(int(s * 90)):
        f = rng.uniform(1200, 6000)
        d = rng.uniform(0.004, 0.014)
        metti(x, tono(f, d) * colpo(d, 0.0005, d / 3), rng.uniform(0, s), rng.uniform(0.02, 0.16) * rng.random(), giro=True)
    return x


def fuoco():
    s = 9.0
    x = ciclo(banda(rosa(s + 1), 80, 600), 1.0) * (0.14 + 0.14 * lento(s, 5))          # il soffio della fiamma
    x += ciclo(banda(rumore(s + 1), 3000, 9000), 1.0) * 0.008 * lento(s, 9)
    for _ in range(int(s * 9)):                                        # scoppiettii a grappoli
        d = rng.uniform(0.002, 0.02)
        g = banda(rumore(d), rng.uniform(500, 2500), rng.uniform(3500, 9000)) * colpo(d, 0.0003, d / 5)
        metti(x, g, rng.uniform(0, s), rng.pareto(2.2) * 0.35 + 0.08, giro=True)
    for _ in range(5):                                                 # qualche ciocco che schiocca
        metti(x, modi(0.12, [(rng.uniform(300, 700), 1, 0.015), (rng.uniform(900, 1600), 0.6, 0.01)]), rng.uniform(0, s), 0.5, giro=True)
    return x


# ---------- animali ----------
def uccello(v):
    x = np.zeros(int(1.5 * FREQ))
    schemi = [(5, 3200, 4600, 0.07, 0.11), (3, 2500, 3900, 0.14, 0.22), (7, 4200, 3300, 0.045, 0.07), (2, 2100, 2900, 0.22, 0.34)]
    n, f1, f2, d, passo = schemi[v]
    for i in range(n):
        u = t(d) / d
        f = f1 + (f2 - f1) * u + 260 * np.sin(2 * np.pi * (2 + v) * u)
        metti(x, tono(f, d, (1, 0.12)) * np.sin(np.pi * u) ** 1.5, 0.02 + i * passo, rng.uniform(0.7, 1))
    return x[:int((0.1 + n * passo) * FREQ)]


def voce_animale(f, sec, formanti, ruvido=0.0, soffio=0.0, armoniche=14):
    """Una gola: sorgente ricca (tipo corde vocali) passata per due o tre risonanze."""
    n = int(sec * FREQ)
    f = f[:n] * (1 + ruvido * (lento(sec, 60)[:n] - 0.5))
    fase = 2 * np.pi * np.cumsum(f) / FREQ
    src = sum(np.sin(fase * k) / k ** 0.8 for k in range(1, armoniche + 1) if k * f.max() < FREQ * 0.45)
    src = src + rumore(sec)[:n] * soffio
    y = sum(a * banda(src, fm * 0.82, fm * 1.2) for fm, a in formanti)
    return y


def curva(sec, punti):
    """Frequenza o forza che passa per i punti (frazione del tempo, valore)."""
    u = t(sec) / sec
    return np.interp(u, [p[0] for p in punti], [p[1] for p in punti])


def gallina(v):
    x = np.zeros(int(1.4 * FREQ))
    q = 0.02
    for i in range([3, 4, 2][v]):
        ultimo = i == [3, 4, 2][v] - 1
        d = 0.24 if ultimo else 0.09
        f = curva(d, [(0, 420), (0.3, 640 if ultimo else 520), (1, 430 if ultimo else 390)]) * rng.uniform(0.94, 1.06)
        metti(x, voce_animale(f, d, [(900, 1), (1900, 0.7), (3100, 0.3)], 0.12, 0.2) * curva(d, [(0, 0), (0.12, 1), (0.7, 0.7), (1, 0)]), q, 0.9 if ultimo else 0.6)
        q += d + rng.uniform(0.07, 0.14)
    return x[:int((q + 0.05) * FREQ)]


def gallo():
    x = np.zeros(int(2.2 * FREQ))
    q = 0.02
    for d, punti, forza in [(0.16, [(0, 480), (1, 620)], 0.7), (0.14, [(0, 600), (1, 640)], 0.7),
                            (0.22, [(0, 620), (0.5, 820), (1, 760)], 0.9), (0.9, [(0, 700), (0.15, 930), (0.7, 880), (1, 520)], 1.0)]:
        metti(x, voce_animale(curva(d, punti), d, [(1100, 1), (2300, 0.9), (3600, 0.35)], 0.07, 0.08) * curva(d, [(0, 0), (0.08, 1), (0.8, 0.85), (1, 0)]), q, forza)
        q += d + 0.05
    return x[:int((q + 0.1) * FREQ)]


def pulcino(v):
    x = np.zeros(int(0.7 * FREQ))
    for i in range(2 + v):
        d = 0.07
        metti(x, tono(curva(d, [(0, 3400), (0.4, 4300), (1, 3100)]), d, (1, 0.2)) * np.sin(np.pi * t(d) / d), 0.02 + i * rng.uniform(0.11, 0.16), 0.8)
    return x


def asino(v):
    x = np.zeros(int(3.6 * FREQ))
    q = 0.02
    for k in range(3 - v):          # «i» alto e inspirato, «o» basso e lungo
        for d, f, form, forza, soff in [(0.42, [(0, 380), (0.4, 560), (1, 500)], [(500, 0.7), (2100, 1)], 0.55, 0.5),
                                        (0.6, [(0, 250), (0.25, 290), (1, 180)], [(480, 1), (950, 0.9), (2400, 0.3)], 1.0, 0.25)]:
            d *= 1 - 0.12 * k
            metti(x, voce_animale(curva(d, f), d, form, 0.18, soff, 24) * curva(d, [(0, 0), (0.15, 1), (0.75, 0.8), (1, 0)]), q, forza * (1 - 0.2 * k))
            q += d + 0.03
    return x[:int((q + 0.1) * FREQ)]


def cane(v):
    x = np.zeros(int(1.0 * FREQ))
    q = 0.02
    for i in range(2 if v == 0 else 1):
        d = 0.17
        f = curva(d, [(0, 320), (0.25, 540), (1, 270)]) * (1.0 - 0.05 * i)
        metti(x, voce_animale(f, d, [(650, 1), (1350, 0.8), (2600, 0.25)], 0.2, 0.45) * curva(d, [(0, 0), (0.06, 1), (0.5, 0.6), (1, 0)]), q)
        q += 0.3
    return x[:int((q + 0.05) * FREQ)]


def gatto(v):
    d = [0.75, 0.55][v]
    f = curva(d, [(0, 520), (0.35, 760 - 60 * v), (1, 450)])
    a = voce_animale(f, d, [(800, 1), (1500, 0.5)], 0.02, 0.05)     # «mi»
    b = voce_animale(f, d, [(550, 1), (1000, 0.6), (3000, 0.15)], 0.02, 0.05)  # «ao»
    u = curva(d, [(0, 0), (0.35, 0.1), (0.7, 1), (1, 1)])
    return (a * (1 - u) + b * u) * curva(d, [(0, 0), (0.15, 1), (0.7, 0.8), (1, 0)])


def fusa():
    s = 1.6
    battito = np.clip(np.sin(2 * np.pi * 26 * t(s)), 0, 1) ** 2
    return banda(rosa(s), 70, 700) * battito * curva(s, [(0, 0), (0.2, 1), (0.45, 0.4), (0.7, 1), (1, 0)])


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


def goccia():
    d = 0.07
    f0 = rng.uniform(700, 1700)
    return tono(curva(d, [(0, f0), (1, f0 * 1.7)]), d) * colpo(d, 0.002, 0.015)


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
    d = 1.1
    giro = 0.5 + 0.5 * np.sin(2 * np.pi * (1.8 + 0.2 * v) * t(d) - 1.5)
    x = banda(rumore(d), 250, 1800) * giro ** 2 * 0.45
    for q in [0.18, 0.72]:          # il mestolo di legno tocca il coccio
        metti(x, modi(0.18, [(820 + 60 * v, 0.6, 0.025), (1930, 0.3, 0.015), (340, 0.5, 0.03)]), q + rng.uniform(-0.03, 0.03), 0.6)
    for _ in range(12):
        metti(x, goccia(), rng.uniform(0, d - 0.1), 0.12)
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
    d = 0.3
    tacco = banda(rumore(d), 60, 350) * colpo(d, 0.003, 0.022) * 2.0
    if suolo == "ghiaia":
        return tacco * 0.5 + granuli(d, 55, 1400, 7000, 0.008, lambda: rng.beta(1.5, 4))
    if suolo == "terra":
        return tacco + granuli(d, 18, 500, 2500, 0.012, lambda: rng.beta(1.5, 5)) * 0.35
    if suolo == "erba":
        return tacco * 0.6 + banda(rumore(d), 2500, 8000, 1) * colpo(d, 0.035, 0.05) * 0.3
    if suolo == "foglie":
        return tacco * 0.4 + granuli(d, 40, 2500, 9000, 0.01, lambda: rng.beta(1.6, 3)) * 0.8
    if suolo == "bagnato":
        return tacco + banda(rumore(d), 800, 5000) * colpo(d, 0.02, 0.04) * 0.5 + granuli(d, 10, 2000, 6000, 0.006) * 0.3
    # pietra e cotto: urto secco della suola e un corpo breve
    corpo = modi(d, [(230 + 30 * v, 0.6, 0.016), (610 + 40 * v, 0.3, 0.01)]) if suolo == "cotto" else modi(d, [(340 + 40 * v, 0.4, 0.01), (1250, 0.2, 0.005)])
    return tacco * 0.7 + corpo + banda(rumore(d), 1200, 6000) * colpo(d, 0.001, 0.006) * 0.5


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
    d = 2.4
    x = banda(rumore(d), 3000, 11000, 1) * (0.25 + 0.2 * lento(d, 18))
    for _ in range(420):
        k = rng.uniform(0.002, 0.009)
        metti(x, banda(rumore(k), rng.uniform(1500, 4000), 10000) * colpo(k, 0.0003, k / 4), rng.uniform(0, d - 0.01), rng.random() ** 3 * 1.2)
    return x * curva(d, [(0, 0), (0.08, 1), (0.6, 0.8), (1, 0)])


# ---------- scrittura ----------
def scrivi(nome, fn, picco_db, giro=False, filtro=40):
    global rng
    rng = np.random.default_rng(zlib.crc32(nome.encode()))
    x = np.asarray(fn(), dtype=np.float64)
    if giro:
        x = signal.sosfiltfilt(signal.butter(2, filtro, "highpass", fs=FREQ, output="sos"), np.tile(x, 3))[len(x):2 * len(x)]
    else:
        x = banda(x, filtro)
        su, giu = int(0.003 * FREQ), min(int(0.02 * FREQ), len(x) // 4)
        x[:su] *= np.linspace(0, 1, su)
        x[-giu:] *= np.linspace(1, 0, giu) ** 2
    x = x / (np.abs(x).max() + 1e-9) * 10 ** (picco_db / 20)
    wav = QUI / "_t.wav"
    sf.write(wav, x, FREQ, subtype="FLOAT")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "2" if giro else "3",
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(QUI / f"{nome}.ogg")], check=True)
    wav.unlink()


def main():
    QUI.mkdir(exist_ok=True)
    # ambiente: cicli, il livello lo decide il gioco
    for nome, fn in [("amb_mare", mare), ("amb_vento", vento), ("amb_cicale", cicale), ("amb_grilli", grilli),
                     ("amb_pioggia", pioggia), ("amb_fuoco", fuoco)]:
        scrivi(nome, fn, -6, giro=True)
    for v in range(4):
        scrivi(f"uccello_{v + 1}", lambda: uccello(v), -6, filtro=800)
    for v in range(3):
        scrivi(f"gallina_{v + 1}", lambda: gallina(v), -5, filtro=200)
        scrivi(f"tocco_{v + 1}", lambda: tocco(v), -9, filtro=200)
        scrivi(f"pagina_{v + 1}", lambda: pagina(v), -10, filtro=400)
    for v in range(2):
        scrivi(f"asino_{v + 1}", lambda: asino(v), -4, filtro=100)
        scrivi(f"cane_{v + 1}", lambda: cane(v), -5, filtro=120)
        scrivi(f"gatto_{v + 1}", lambda: gatto(v), -7, filtro=200)
        scrivi(f"pulcino_{v + 1}", lambda: pulcino(v), -9, filtro=1000)
    scrivi("gatto_3", fusa, -9)
    scrivi("gallo_1", gallo, -4, filtro=200)
    scrivi("timer_1", timer, -4)
    scrivi("festa_1", festa, -6)
    scrivi("sfrigolio_1", sfrigolio, -7, filtro=800)
    for fn, picco in [(farina, -8), (taglio, -6), (secchio_giu, -6), (secchio_su, -8), (versa_acqua, -8), (legna, -6),
                      (mescola, -8), (vapore, -10), (zappa, -5), (semina, -9), (soffia, -9)]:
        for v in range(3):
            scrivi(f"{fn.__name__}_{v + 1}", lambda: fn(v), picco)
    for suolo, picco in [("ghiaia", -8), ("terra", -9), ("erba", -11), ("foglie", -10), ("bagnato", -10), ("pietra", -9), ("cotto", -9)]:
        for v in range(3):
            scrivi(f"passo_{suolo}_{v + 1}", lambda: passo(v, suolo), picco)
    print("fatti", len(list(QUI.glob("*.ogg"))), "file,", sum(f.stat().st_size for f in QUI.glob("*.ogg")) // 1024, "KB")


if __name__ == "__main__":
    main()
