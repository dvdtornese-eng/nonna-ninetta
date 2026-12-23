#!/usr/bin/env python3
"""Ambiente ed effetti della masseria, tutti creati con la sintesi (nessun campione di altri).

    nice -n 10 /home/claude/voci/v/bin/python sintesi.py        # riscrive audio/effetti/*.ogg
    nice -n 10 /home/claude/voci/v/bin/python sintesi.py amb_ tuono   # solo i nomi che cominciano così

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

from sintesi_gesti import *  # noqa: F401,F403 — mattoni, gesti, passi, interfaccia

QUI = Path(__file__).resolve().parent / "effetti"


# ---------- ambiente (cicli) ----------
# Cicli senza giunta: rumori filtrati «in tondo» e curve con un numero intero di giri, così fine e inizio combaciano.
def periodico(x, basso=None, alto=None, ordine=2):
    """banda() senza transitorio: il filtro gira su tre copie e si tiene quella di mezzo."""
    n = len(x)
    return banda(np.tile(x, 3), basso, alto, ordine)[n:2 * n]


def morbida(sec, cicli):
    """Curva casuale fra 0 e 1 senza spigoli: poche sinusoidi, ognuna con `cicli` giri interi."""
    u = t(sec) / sec
    y = sum(np.sin(2 * np.pi * k * u + rng.uniform(0, 2 * np.pi)) / (i + 1) ** 0.5 for i, k in enumerate(cicli))
    return (y - y.min()) / (y.max() - y.min())


def mare():
    s = 15.0
    x = periodico(rosa(s), 55, 420) * (0.22 + 0.2 * morbida(s, [1, 2, 3]))                  # il respiro di fondo
    x += periodico(rosa(s), 400, 1600) * 0.05 * (0.5 + morbida(s, [2, 3, 5]))
    for q, forza in [(0.3, 0.9), (4.4, 0.55), (7.1, 1.0), (11.8, 0.7)]:  # onde diverse, a distanze diverse
        d = rng.uniform(4.0, 5.2)
        u = t(d) / d
        fine = np.clip((1 - u) / 0.2, 0, 1)
        su = np.where(u < 0.38, (u / 0.38) ** 2.2, np.exp(-(u - 0.38) * 4.6)) * fine
        metti(x, banda(rosa(d), 100, rng.uniform(900, 1700)) * su, q, 0.5 * forza, giro=True)
        sch = np.clip((u - 0.32) / 0.09, 0, 1) * np.exp(-np.maximum(0, u - 0.41) * rng.uniform(3.8, 5.0)) * fine
        metti(x, banda(rumore(d), 1400, 6500) * sch * (0.45 + 0.75 * lento(d, 22)), q, 0.085 * forza, giro=True)
        risacca = np.clip((u - 0.55) / 0.15, 0, 1) * np.clip((1 - u) / 0.3, 0, 1)   # l'acqua che torna fra i sassi
        metti(x, banda(rumore(d), 700, 3000) * risacca * np.clip(lento(d, 30) * 2 - 0.6, 0, 1), q, 0.06 * forza, giro=True)
    return x


def vento():
    s = 12.0
    folata, alta, dove = morbida(s, [1, 3, 4]), morbida(s, [2, 5, 7]), morbida(s, [1, 2, 6])
    x = periodico(rosa(s), 70, 380) * (0.35 + 0.75 * folata ** 1.5)
    # il corpo del soffio sale e scende di tono: tre fasce, e si passa dall'una all'altra
    for centro, basso, alto in [(0.15, 300, 520), (0.5, 520, 850), (0.85, 850, 1400)]:
        x += periodico(rosa(s), basso, alto) * np.exp(-((dove - centro) / 0.28) ** 2) * (0.25 + 0.75 * folata) * 0.75
    x += periodico(rumore(s), 900, 990) * alta ** 4 * 0.09                             # il fischio nella cornice
    x += periodico(rumore(s), 2500, 7000) * np.clip(lento(s, 22) * 2 - 0.7, 0, 1) * folata ** 2 * 0.07  # le foglie d'olivo
    return x + periodico(rumore(s), 1800, 4500) * folata * alta * 0.02


def cicale():
    s = 10.0
    u = t(s)
    x = np.zeros(int(s * FREQ))
    # le grandi: un ronzio teso che monta e cala a ondate, col tremito che non è mai uguale
    for f, ritmo, forza, ondate in [(4600, 182, 1.0, 3), (5350, 214, 0.55, 2), (4150, 161, 0.45, 5)]:
        porta = periodico(rumore(s), f * 0.93, f * 1.07, 3)
        battito = np.clip(np.sin(2 * np.pi * ritmo * u + 14 * lento(s, 6)), 0, 1) ** 0.4
        onda = 0.5 + 0.5 * np.sin(2 * np.pi * (ondate / s) * u + rng.uniform(0, 2 * np.pi))
        x += porta * battito * (0.2 + 0.8 * onda ** 2) * (0.75 + 0.5 * morbida(s, [7, 11])) * forza
    # le piccole, sugli ulivi: «zì-zì-zì» a colpetti, a frasi che si fermano e ricominciano
    for f, colpi, forza in [(4850, 52, 0.95), (4400, 43, 0.55)]:
        porta = periodico(rumore(s), f * 0.9, f * 1.1, 3)
        zi = np.clip(np.sin(2 * np.pi * (colpi / s) * u + 4 * morbida(s, [2, 3])), 0, 1) ** 1.6
        frase = np.clip(morbida(s, [2, 3, 5]) * 2.4 - 0.7, 0, 1)
        x += porta * zi * (0.55 + 0.45 * np.sin(2 * np.pi * 240 * u)) * frase * forza
    return x + periodico(rumore(s), 3600, 6800) * (0.05 + 0.03 * morbida(s, [3, 4]))     # il coro lontano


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


# ---------- porta, secchio del pozzo, voci del cielo, tetto ----------
def porta(v):
    """La porta di casa: il saliscendi di ferro, l'anta che smuove l'aria, poi il legno che si richiude."""
    x = np.zeros(int(1.6 * FREQ))
    ferro = modi(0.12, [(2100 + 140 * v, 1, 0.012), (3400 + 100 * v, 0.55, 0.008), (880, 0.5, 0.018)])
    ferro = ferro + banda(rumore(0.12), 2000, 8000) * colpo(0.12, 0.0005, 0.004) * 0.6
    metti(x, ferro, 0.02, 0.45)
    metti(x, ferro, 0.085 + 0.01 * v, 0.25)
    d = 0.55
    metti(x, banda(rumore(d), 90, 700) * curva(d, [(0, 0), (0.45, 1), (1, 0)]) * (0.6 + 0.4 * lento(d, 18)), 0.12, 0.35)
    q = 0.82 + 0.08 * v
    legno = modi(0.5, [(92 + 8 * v, 1, 0.08), (215 + 15 * v, 0.7, 0.05), (505, 0.35, 0.025), (1230, 0.12, 0.012)])
    metti(x, legno + banda(rumore(0.5), 150, 2200) * colpo(0.5, 0.002, 0.018) * 0.9, q, 1.0)
    metti(x, ferro, q + 0.09, 0.3)
    return x


def secchiata():
    """Ciclo: il secchio che si svuota, più grosso del filo di vino: scroscio, gorgoglio e schizzi."""
    s = 3.0
    x = ciclo(banda(rumore(s + 0.3), 350, 3200, 1), 0.3) * (0.16 + 0.09 * lento(s, 11))
    x += ciclo(banda(rosa(s + 0.3), 110, 600), 0.3) * (0.07 + 0.11 * lento(s, 8))
    for _ in range(int(s * 120)):
        metti(x, goccia(), rng.uniform(0, s), rng.uniform(0.03, 0.2), giro=True)
    for _ in range(int(s * 6)):  # i «glu» dell'acqua che esce a ondate
        d = rng.uniform(0.04, 0.09)
        f = rng.uniform(220, 420)
        metti(x, tono(curva(d, [(0, f), (1, f * 1.9)]), d) * np.sin(np.pi * t(d) / d), rng.uniform(0, s), rng.uniform(0.08, 0.2), giro=True)
    return x


def rondine(v):
    """Il garrito: pochi «vit» acuti e svelti, a volte chiusi da un trillo secco."""
    x = np.zeros(int(1.6 * FREQ))
    q = 0.02
    for _ in range([3, 5, 2][v]):
        d = rng.uniform(0.045, 0.07)
        f = curva(d, [(0, 3600), (0.45, 5600), (1, 4200)]) * rng.uniform(0.93, 1.07)
        metti(x, tono(f, d, (1, 0.22, 0.06)) * np.sin(np.pi * t(d) / d) ** 1.4, q, rng.uniform(0.6, 1.0))
        q += d + rng.uniform(0.05, 0.14)
    if v != 2:
        d = 0.18
        trillo = np.clip(np.sin(2 * np.pi * (48 + 8 * v) * t(d)), 0, 1) ** 2
        metti(x, tono(curva(d, [(0, 4700), (1, 4100)]), d, (1, 0.3)) * trillo * np.sin(np.pi * t(d) / d), q, 0.5)
        q += d
    return x[:int((q + 0.05) * FREQ)]


def civetta(v):
    """La civetta degli ulivi: un «chiù» che sale e scende, quasi puro; la seconda variante lo ripete."""
    x = np.zeros(int(2.4 * FREQ))
    d = 0.42
    q = 0.03
    for i in range(1 + v):
        f = curva(d, [(0, 760), (0.3, 1080), (0.55, 1040), (1, 820)]) * (1.0 - 0.02 * i)
        nota = tono(f, d, (1, 0.14, 0.05)) + banda(rumore(d), 700, 1600) * 0.03
        metti(x, nota * curva(d, [(0, 0), (0.18, 0.7), (0.4, 1), (0.75, 0.6), (1, 0)]), q, 1.0 - 0.12 * i)
        q += 1.25
    return x[:int((q - 1.25 + d + 0.08) * FREQ)]


def tetto():
    """La pioggia sentita da dentro: ovattata, con il battere sordo sui coppi e la grondaia che gocciola."""
    s = 9.0
    x = ciclo(banda(rosa(s + 1), 90, 750), 1.0) * (0.11 + 0.03 * lento(s, 1.5))
    for _ in range(int(s * 45)):
        d = rng.uniform(0.012, 0.03)
        g = banda(rumore(d), rng.uniform(180, 450), rng.uniform(800, 1500)) * colpo(d, 0.001, d / 4)
        metti(x, g, rng.uniform(0, s), rng.uniform(0.03, 0.2) * rng.random(), giro=True)
    q = 0.3
    while q < s - 0.2:  # la goccia della grondaia, a tempo suo
        metti(x, banda(goccia(), None, 1400), q, rng.uniform(0.25, 0.45), giro=True)
        q += rng.uniform(0.7, 1.5)
    return banda(x, None, 2000)


# ---------- il paesaggio: suoni singoli (al massimo 3,5 s), il gioco decide quando e da dove ----------
def lontano(x, echi, taglio):
    """Da lontano: spento in alto, con qualche rimbalzo sui muri e sui campi. `echi` = [(ritardo s, forza)]."""
    y = np.concatenate([x, np.zeros(int((max(r for r, _ in echi) + 0.05) * FREQ))])
    for ritardo, forza in echi:
        metti(y, banda(x, None, taglio * 0.6), ritardo, forza)
    return banda(y, None, taglio)


def campana():
    """Un rintocco della chiesa del paese: le parziali di una campana (bordone, fondamentale, terza minore, quinta,
    nominale), l'attacco ammorbidito dalla distanza e due echi. I rintocchi li mette in fila il gioco."""
    d, f = 3.0, 392.0
    x = modi(d, [(f * 0.5, 0.3, 1.8), (f, 0.75, 1.3), (f * 1.004, 0.3, 1.3), (f * 1.19, 0.5, 0.9), (f * 1.5, 0.25, 0.7),
                 (f * 2.0, 0.9, 0.8), (f * 2.008, 0.3, 0.8), (f * 2.52, 0.2, 0.35), (f * 3.0, 0.22, 0.3), (f * 4.1, 0.1, 0.15)])
    y = lontano(x * np.minimum(1, t(d) / 0.012), [(0.17, 0.25), (0.37, 0.13)], 1900)
    return y * np.clip((1 - np.arange(len(y)) / len(y)) / 0.45, 0, 1) ** 1.5


def campanaccio(f, d=0.45):
    """Il campanaccio di una pecora: lamiera stonata che si spegne presto, col colpo del battaglio."""
    x = modi(d, [(f, 1, 0.13), (f * 1.02, 0.5, 0.1), (f * 1.48, 0.7, 0.09), (f * 2.13, 0.45, 0.06), (f * 2.9, 0.25, 0.04)])
    return (x + banda(rumore(d), 1500, 6000) * colpo(d, 0.0005, 0.004) * 0.5) * np.minimum(1, t(d) / 0.003)


def gregge(v):
    d = 3.3
    x = np.zeros(int(d * FREQ))
    for f, forza in [(620, 1.0), (840, 0.55), (505, 0.75), (990, 0.35)][:3 + v]:
        q = rng.uniform(0.02, 0.7)
        while q < 2.6:  # la testa che si muove bruca: uno, due, tre tocchi, poi silenzio
            for _ in range(rng.integers(1, 4)):
                metti(x, campanaccio(f * rng.uniform(0.985, 1.015)), q, forza * rng.uniform(0.35, 1.0))
                q += rng.uniform(0.09, 0.2)
            q += rng.uniform(0.4, 1.1)
    return banda(x, None, 3500) * curva(d, [(0, 1), (0.85, 1), (1, 0)])


def raganella(v):
    """Le raganelle del pozzo: «cra-cra-cra» svelti e nasali; nelle varianti due o tre si rispondono."""
    x = np.zeros(int(3.0 * FREQ))
    fine = 0.0
    for q, quante, f, forza in [[(0.02, 11, 150, 1.0)], [(0.02, 8, 165, 1.0), (0.7, 10, 132, 0.55)],
                                [(0.02, 7, 142, 0.9), (0.45, 9, 178, 0.55), (1.35, 6, 128, 0.4)]][v]:
        for i in range(quante):
            d = 0.055
            nota = voce_animale(curva(d, [(0, f * 0.92), (0.4, f * 1.05), (1, f)]), d,
                                [(1150, 1), (2300, 0.7), (3300, 0.2)], 0.05, 0.12, 24)
            metti(x, nota * np.sin(np.pi * t(d) / d) ** 0.7, q, forza * min(1.0, 0.4 + 0.2 * i))
            q += rng.uniform(0.11, 0.14)
        fine = max(fine, q)
    return x[:int((fine + 0.06) * FREQ)]


def cane_lontano(v):
    """Il cane di un'altra masseria: abbaia a gruppi, e l'eco risponde."""
    x = np.zeros(int(2.3 * FREQ))
    for q, forza, alto in [[(0.02, 1.0, 1.0), (0.38, 0.85, 0.94), (1.55, 0.65, 0.97)],
                           [(0.02, 0.8, 1.16), (0.27, 1.0, 1.12), (0.52, 0.7, 1.1), (1.5, 0.9, 1.14), (1.76, 0.55, 1.08)]][v]:
        d = 0.19
        f = curva(d, [(0, 300), (0.25, 500), (1, 250)]) * alto
        metti(x, voce_animale(f, d, [(600, 1), (1200, 0.7), (2200, 0.15)], 0.2, 0.35)
              * curva(d, [(0, 0), (0.1, 1), (0.5, 0.6), (1, 0)]), q, forza)
    return lontano(x, [(0.21, 0.3), (0.47, 0.15)], 1500)


def onda(v):
    """Una sola onda che arriva, frange e si ritira: va sopra il ciclo del mare, a intervalli irregolari."""
    d = 3.45
    u = t(d) / d
    rompe = [0.30, 0.37, 0.23][v]
    su = np.where(u < rompe, (u / rompe) ** 2.5, np.exp(-(u - rompe) * 4.2))
    x = banda(rosa(d), 90, 1500) * su * 0.5
    botto = np.clip((u - rompe + 0.03) / 0.03, 0, 1) * np.exp(-np.maximum(0, u - rompe) * 16)
    x += banda(rumore(d), 60, 260) * botto * [0.45, 0.6, 0.3][v]
    schiuma = np.clip((u - rompe + 0.04) / 0.07, 0, 1) * np.exp(-np.maximum(0, u - rompe - 0.05) * 3.2)
    x += banda(rumore(d), 1500, 7000) * schiuma * (0.35 + 0.8 * lento(d, 24)) * 0.14
    risacca = np.clip((u - rompe - 0.22) / 0.15, 0, 1)
    x += banda(rumore(d), 700, 3200) * risacca * np.clip(lento(d, 30) * 2 - 0.55, 0, 1) * 0.09
    return x * np.clip((1 - u) / 0.3, 0, 1) ** 1.5


def tuono(v):
    """0 = vicino: lo schiocco che strappa l'aria e poi il rotolare. 1 = lontano: solo il brontolio."""
    d = 3.45
    punti = ([(0, 0), (0.02, 1), (0.1, 0.55), (0.22, 0.9), (0.45, 0.45), (0.6, 0.6), (1, 0)] if v == 0
             else [(0, 0), (0.16, 0.7), (0.3, 1), (0.52, 0.5), (0.68, 0.75), (1, 0)])
    corpo = curva(d, punti)
    x = banda(rosa(d), 35, [240, 170][v]) * corpo * (0.45 + 0.9 * lento(d, 6))
    # il rotolare in mezzo: è ciò che si sente dalle casse piccole del telefono
    x += banda(rosa(d), 160, [1200, 700][v]) * corpo ** 1.5 * np.clip(lento(d, 11) * 1.8 - 0.35, 0, 1) * [1.6, 1.1][v]
    if v == 0:
        for _ in range(40):
            k = rng.uniform(0.006, 0.05)
            g = banda(rumore(k), rng.uniform(200, 900), rng.uniform(2500, 7000)) * colpo(k, 0.0004, k / 4)
            metti(x, g, 0.03 + rng.exponential(0.09), rng.uniform(0.15, 0.8))
    return x


def tuono_casa():
    """Il tuono sentito da dentro: i muri di tufo lasciano passare solo il grave, e il vetro trema."""
    d = 3.45
    x = banda(rosa(d), 35, 190, 3) * curva(d, [(0, 0), (0.08, 1), (0.3, 0.55), (0.45, 0.75), (1, 0)]) * (0.5 + 0.8 * lento(d, 6))
    vetro = banda(rumore(d), 300, 520) * np.clip(np.sin(2 * np.pi * 31 * t(d)), 0, 1) ** 3
    return x + vetro * curva(d, [(0, 0), (0.08, 1), (0.35, 0), (1, 0)]) * 0.07


# ---------- scrittura ----------
def scrivi(nome, fn, picco_db, giro=False, filtro=40):
    if sys.argv[1:] and not nome.startswith(tuple(sys.argv[1:])):
        return
    rng.bit_generator.state = np.random.default_rng(zlib.crc32(nome.encode())).bit_generator.state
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
    ogg = QUI / f"{nome}.ogg"
    for muto in (0.0, 0.004):
        sf.write(wav, np.concatenate([np.zeros(int(muto * FREQ)), x]), FREQ, subtype="FLOAT")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "2" if giro else "3",
                        "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(ogg)], check=True)
        # la compressione può «spargere» l'attacco fin sul primo campione (un clic): allora un filo di silenzio davanti
        if giro or abs(sf.read(ogg)[0][0]) < 0.01:
            break
    wav.unlink()


def main():
    QUI.mkdir(exist_ok=True)
    # ambiente: cicli, il livello lo decide il gioco
    for nome, fn in [("amb_mare", mare), ("amb_vento", vento), ("amb_cicale", cicale), ("amb_grilli", grilli),
                     ("amb_pioggia", pioggia), ("amb_fuoco", fuoco)]:
        scrivi(nome, fn, -6, giro=True)
    # il paesaggio: suoni singoli lontani
    scrivi("campana_1", campana, -6, filtro=120)
    for v in range(3):
        scrivi(f"raganella_{v + 1}", lambda: raganella(v), -8, filtro=300)
        scrivi(f"onda_{v + 1}", lambda: onda(v), -5, filtro=60)
    for v in range(2):
        scrivi(f"gregge_{v + 1}", lambda: gregge(v), -8, filtro=250)
        scrivi(f"cane_lontano_{v + 1}", lambda: cane_lontano(v), -8, filtro=180)
        scrivi(f"tuono_{v + 1}", lambda: tuono(v), -4, filtro=30)
    scrivi("tuono_casa_1", tuono_casa, -7, filtro=30)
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
    for fn, picco, quante in [(barattolo, -9, 3), (olive, -10, 3), (posa, -9, 3), (impasto, -7, 4), (coltello, -7, 4),
                              (versa_fine, -12, 2), (tonfo, -8, 2), (spolvera, -12, 3), (mattarello, -9, 3), (orecchietta, -12, 4),
                              (piatto, -10, 3), (bicchiere, -13, 2), (cesto, -11, 2), (forno_apre, -9, 2), (forno_chiude, -8, 2)]:
        for v in range(quante):
            scrivi(f"{fn.__name__}_{v + 1}", lambda: fn(v), picco)
    scrivi("bravo_1", bravo, -8, filtro=100)
    for v in range(2):
        scrivi(f"porta_{v + 1}", lambda: porta(v), -7)
        scrivi(f"civetta_{v + 1}", lambda: civetta(v), -6, filtro=300)
    for v in range(3):
        scrivi(f"rondine_{v + 1}", lambda: rondine(v), -8, filtro=1500)
    scrivi("secchiata_1", secchiata, -8, giro=True, filtro=90)
    scrivi("amb_tetto", tetto, -6, giro=True, filtro=60)
    scrivi("mestolo_1", mestolo, -10, giro=True, filtro=120)
    scrivi("versa_1", versa, -11, giro=True, filtro=150)
    scrivi("friggere_1", friggere, -11, giro=True, filtro=800)
    for fn, picco, quante in [(voltapagina, -16, 3), (foglio, -14, 2), (pala, -9, 2)]:
        for v in range(quante):
            scrivi(f"{fn.__name__}_{v + 1}", lambda: fn(v), picco)
    passi(scrivi)
    print("fatti", len(list(QUI.glob("*.ogg"))), "file,", sum(f.stat().st_size for f in QUI.glob("*.ogg")) // 1024, "KB")


if __name__ == "__main__":
    main()
