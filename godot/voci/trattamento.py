"""Rifiniture della voce registrata: silenzi ai bordi, volume uguale per tutte le frasi, inviluppo della bocca.
Solo numpy e scipy."""
import numpy as np
from scipy import signal

FREQ = 24000            # Hz dei file finali
LUFS = -18.0            # volume di tutte le frasi
TETTO = 10 ** (-2.0 / 20.0)   # picco massimo (−2 dBFS: la compressione con perdita può alzarlo di circa 1 dB)

def _filtro(x, tipo, f0, guadagno=0.0, q=0.707):
    """Biquad del «cookbook»: hp, lp, campana, mensola alta."""
    a_ = 10 ** (guadagno / 40.0)
    w = 2 * np.pi * f0 / FREQ
    c, s = np.cos(w), np.sin(w)
    al = s / (2 * q)
    if tipo == "hp":
        b, a = [(1 + c) / 2, -(1 + c), (1 + c) / 2], [1 + al, -2 * c, 1 - al]
    elif tipo == "campana":
        b, a = [1 + al * a_, -2 * c, 1 - al * a_], [1 + al / a_, -2 * c, 1 - al / a_]
    else:  # mensola alta
        r = 2 * np.sqrt(a_) * al
        b = [a_ * ((a_ + 1) + (a_ - 1) * c + r), -2 * a_ * ((a_ - 1) + (a_ + 1) * c), a_ * ((a_ + 1) + (a_ - 1) * c - r)]
        a = [(a_ + 1) - (a_ - 1) * c + r, 2 * ((a_ - 1) - (a_ + 1) * c), (a_ + 1) - (a_ - 1) * c - r]
    return signal.lfilter(np.array(b) / a[0], np.array(a) / a[0], x)


def _inviluppo(x, attacco=0.005, rilascio=0.08):
    a, r = np.exp(-1 / (FREQ * attacco)), np.exp(-1 / (FREQ * rilascio))
    env = np.empty_like(x)
    y = 0.0
    for i, v in enumerate(np.abs(x)):
        k = a if v > y else r
        y = k * y + (1 - k) * v
        env[i] = y
    return env


def lufs(x) -> float:
    """Volume percepito ITU-R BS.1770 (mono), con i due cancelli. Per frasi brevi i blocchi sono di 400 ms."""
    # pre-filtro K ricalcolato per 24 kHz: mensola +4 dB sopra 1,5 kHz e passa-alto a 38 Hz
    y = _filtro(_filtro(x, "alta", 1681.97, 3.9998, 0.7072), "hp", 38.135, q=0.5003)
    blocco, salto = int(0.4 * FREQ), int(0.1 * FREQ)
    if len(y) < blocco:
        y = np.pad(y, (0, blocco - len(y)))
    z = np.array([np.mean(y[i:i + blocco] ** 2) for i in range(0, len(y) - blocco + 1, salto)])
    l = -0.691 + 10 * np.log10(z + 1e-12)
    z = z[l > -70]
    if not len(z):
        return -70.0
    soglia = -0.691 + 10 * np.log10(np.mean(z)) - 10
    z = z[-0.691 + 10 * np.log10(z) > soglia]
    return float(-0.691 + 10 * np.log10(np.mean(z)))


def limita(x):
    """Limitatore morbido con anticipo di 5 ms: nessun campione oltre TETTO."""
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    g = np.minimum(1.0, TETTO / (np.abs(x) + 1e-9))
    k = int(0.005 * FREQ)
    g = uniform_filter1d(minimum_filter1d(g, 2 * k + 1), k)
    return x * g


def rifila(x, soglia_db=-45.0, prima=0.02, dopo=0.08):
    """Toglie il silenzio ai bordi e sfuma, così non ci sono clic."""
    env = _inviluppo(x, 0.002, 0.03)
    vivo = np.nonzero(env > 10 ** (soglia_db / 20))[0]
    if not len(vivo):
        return x
    a = max(0, vivo[0] - int(prima * FREQ))
    b = min(len(x), vivo[-1] + int(dopo * FREQ))
    y = x[a:b].copy()
    su, giu = int(0.008 * FREQ), int(0.04 * FREQ)
    y[:su] *= np.sin(np.linspace(0, np.pi / 2, su)) ** 2
    y[-giu:] *= np.cos(np.linspace(0, np.pi / 2, giu)) ** 2
    return y


def pareggia(x, obiettivo=LUFS):
    for _ in range(3):   # il limitatore toglie un poco di volume: si ricorregge
        x = limita(x * 10 ** ((obiettivo - lufs(x)) / 20))
    return x


def tono(x) -> float:
    """L'altezza mediana della voce (Hz), dall'autocorrelazione delle finestre in cui si sente; 0 se non si trova."""
    n, passo, trovati = int(0.04 * FREQ), int(0.02 * FREQ), []
    for i in range(0, len(x) - n, passo):
        f = x[i:i + n] - np.mean(x[i:i + n])
        if np.sqrt(np.mean(f * f)) < 0.02:
            continue
        a = np.fft.irfft(np.abs(np.fft.rfft(f, 2 * n)) ** 2)[:n]
        da = FREQ // 500
        k = da + int(np.argmax(a[da:FREQ // 90]))
        if a[k] > 0.45 * a[0]:
            trovati.append(FREQ / k)
    return float(np.median(trovati)) if trovati else 0.0


def finale(x) -> float:
    """Quanto sono forti gli ultimi 60 ms rispetto a tutta la frase (dB): vicino a 0 vuol dire parola mozzata."""
    n = int(0.06 * FREQ)
    return float(10 * np.log10((np.mean(x[-n:] ** 2) + 1e-12) / (np.mean(x ** 2) + 1e-12)))


def inviluppo_bocca(x, passo=0.05) -> str:
    """Una cifra 0…9 ogni 50 ms: quanto è aperta la bocca."""
    n = int(passo * FREQ)
    rms = np.array([np.sqrt(np.mean(x[i:i + n] ** 2)) for i in range(0, len(x), n)])
    if not len(rms):
        return ""
    alto = np.percentile(rms, 92) + 1e-9
    v = np.clip((rms / alto - 0.08) / 0.92, 0, 1) ** 0.7
    return "".join(str(int(round(q * 9))) for q in v)
