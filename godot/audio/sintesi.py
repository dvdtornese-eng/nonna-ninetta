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

from sintesi_gesti import *  # noqa: F401,F403 — mattoni, gesti, passi, interfaccia

QUI = Path(__file__).resolve().parent / "effetti"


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


# ---------- scrittura ----------
def scrivi(nome, fn, picco_db, giro=False, filtro=40):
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
    for suolo, picco in [("ghiaia", -8), ("terra", -9), ("erba", -11), ("foglie", -10), ("bagnato", -10), ("pietra", -9), ("cotto", -9)]:
        for v in range(3):
            scrivi(f"passo_{suolo}_{v + 1}", lambda: passo(v, suolo), picco)
    print("fatti", len(list(QUI.glob("*.ogg"))), "file,", sum(f.stat().st_size for f in QUI.glob("*.ogg")) // 1024, "KB")


if __name__ == "__main__":
    main()
