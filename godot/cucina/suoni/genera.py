"""Il baccello che si apre: sintesi nostra (CC0), stesso metodo di audio/sintesi.py. Uso: python3 cucina/suoni/genera.py
Uno schiocco secco della buccia, lo strappo lungo la costola e due chicchi che cadono nella ciotola."""
import subprocess
import wave
from pathlib import Path

import numpy as np

FREQ = 32000
QUI = Path(__file__).resolve().parent


def rumore_acuto(rng, n):
    return np.diff(rng.standard_normal(n + 1))  # differenza: toglie i bassi


def baccello(v):
    rng = np.random.default_rng(40 + v)
    x = np.zeros(int(0.42 * FREQ))

    def metti(y, quando, forza):
        i = int(quando * FREQ)
        x[i:i + len(y)] += y[:len(x) - i] * forza

    def caduta(sec, tau):
        t = np.arange(int(sec * FREQ)) / FREQ
        return np.minimum(1, t / 0.001) * np.exp(-t / tau)

    s = caduta(0.04, 0.006)
    metti(rumore_acuto(rng, len(s)) * s, 0.005, 1.0)  # lo schiocco
    s = caduta(0.12, 0.05)
    metti(rumore_acuto(rng, len(s)) * s * (rng.random(len(s)) ** 4), 0.03, 0.9)  # lo strappo
    for k, quando in enumerate((0.2, 0.27 + 0.02 * v)):  # i chicchi
        s = caduta(0.07, 0.014)
        t = np.arange(len(s)) / FREQ
        metti(np.sin(2 * np.pi * (620 + 90 * v + 170 * k) * t) * s, quando, 0.35)
    return x / np.abs(x).max() * 10 ** (-12 / 20)


for v in range(2):
    wav = QUI / "_t.wav"
    with wave.open(str(wav), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(FREQ)
        w.writeframes((baccello(v) * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1",
                    "-fflags", "+bitexact", "-flags:a", "+bitexact", str(QUI / f"baccello_{v + 1}.ogg")], check=True)
    wav.unlink()
