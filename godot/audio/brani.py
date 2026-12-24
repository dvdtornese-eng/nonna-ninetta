#!/usr/bin/env python3
"""I brani della masseria, composti per questo gioco e suonati con strumenti campionati.

Melodie e accordi sono scritti qui sotto, nota per nota (nessun brano altrui). Il suono viene da FluidR3 GM
(licenza MIT) eseguito da fluidsynth; ffmpeg porta il volume a −18 LUFS come gli altri brani.

    apt-get install fluidsynth fluid-soundfont-gm ffmpeg
    python3 brani.py                 # riscrive ../../apps/nonna-ninetta/musica/*.mp3 di questi brani
    python3 brani.py --controlla     # solo i controlli sulle note, senza suonare
"""
import os
import random
import re
import struct
import subprocess
import sys
import tempfile

SF2 = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
USCITA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../apps/nonna-ninetta/musica")
TPQ = 480  # tic per quarto

NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
TIPI = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10)}
# strumento: (banco, programma, volume, posizione)
STRUMENTI = {
    "flauto": (0, 73, 92, 58), "clarinetto": (0, 71, 90, 60), "fisarmonica": (8, 21, 84, 56),
    "mandolino": (16, 25, 100, 74), "chitarra": (0, 24, 82, 44), "arpa": (0, 46, 80, 48),
    "basso": (0, 32, 88, 64), "archi": (0, 49, 52, 64),
    "oboe": (0, 68, 84, 66), "zampogna": (0, 109, 46, 50),
}


def altezza(nome):
    m = re.fullmatch(r"([A-G])([#b]?)(\d)", nome)
    return 12 * (int(m[3]) + 1) + NOTE[m[1]] + {"#": 1, "b": -1, "": 0}[m[2]]


def accordo(sigla):
    """(classe della fondamentale, intervalli, classe del basso)"""
    sopra, _, basso = sigla.partition("/")
    m = re.fullmatch(r"([A-G][#b]?)(m|7)?", sopra)
    classe = lambda n: (NOTE[n[0]] + {"#": 1, "b": -1}.get(n[1:], 0)) % 12
    return classe(m[1]), TIPI[m[2] or ""], classe(basso or m[1])


def sopra(classe, minimo):
    """la prima nota di quella classe da `minimo` in su"""
    return minimo + (classe - minimo) % 12


def righe(testo):
    """«Am | A4:2 C5:1» per riga → [(sigla, [(nota o None, durata)])]"""
    battute = []
    for riga in testo.strip().splitlines():
        sigla, note = riga.split("|")
        parti = [p.split(":") for p in note.split()]
        battute.append((sigla.strip(), [(None if n == "r" else altezza(n), float(d)) for n, d in parti]))
    return battute


ALBA_A = righe("""
D    | F#5:2 A5:1
A/C# | E5:2 C#5:1
Bm   | D5:1.5 C#5:.5 B4:1
G    | B4:2 D5:1
D    | A4:1 D5:1 F#5:1
Em   | G5:2 E5:1
A7   | E5:1 F#5:.5 E5:.5 C#5:1
D    | D5:3
""")
ALBA_A2 = righe("""
D    | F#5:1.5 G5:.5 A5:1
A/C# | E5:2 A5:1
Bm   | F#5:1.5 E5:.5 D5:1
G    | D5:2 B4:1
D/F# | A4:1 D5:1 A5:1
A7   | G5:2 C#5:1
D    | D5:3
D    | r:1 A4:1 D5:1
""")
ALBA_B = righe("""
G    | B5:2 A5:1
A    | A5:2 E5:1
F#m  | C#5:1 F#5:1 A5:1
Bm   | F#5:2 D5:1
G    | D5:1 G5:1 B5:1
Em   | G5:2 E5:1
A7   | E5:1.5 D5:.5 C#5:1
A7   | E5:2 r:1
""")

PIZZICA_A = righe("""
Am | A4:2 C5:1 E5:3 E5:2 D5:1 C5:3
Am | C5:2 D5:1 E5:3 C5:2 B4:1 A4:3
E7 | B4:2 C5:1 D5:3 D5:2 C5:1 B4:3
Am | C5:2 B4:1 A4:3 E5:3 r:3
Am | E5:2 F5:1 E5:3 A5:3 E5:3
Am | E5:2 D5:1 C5:2 D5:1 E5:6
E7 | D5:2 E5:1 F5:3 D5:2 C5:1 B4:3
Am | C5:2 B4:1 A4:9
""")
PIZZICA_B = righe("""
C  | G5:3 E5:3 G5:2 F5:1 E5:3
G7 | D5:3 B4:3 D5:2 E5:1 F5:3
Am | E5:3 C5:3 E5:2 D5:1 C5:3
E  | B4:3 G#4:3 B4:6
C  | C5:2 E5:1 G5:3 G5:2 A5:1 G5:3
G7 | F5:2 G5:1 D5:3 B4:2 C5:1 D5:3
E7 | E5:2 D5:1 B4:3 G#4:2 A4:1 B4:3
Am | A4:3 C5:3 A4:6
""")

SERENATA_A = righe("""
Am | E5:2 C5:1
Am | A4:2 B4:.5 C5:.5
Dm | D5:2 F5:1
Am | E5:3
E7 | D5:2 B4:1
E7 | G#4:2 B4:1
Am | C5:2 E5:1
E7 | B4:3
Am | E5:2 C5:1
Am | A4:1 C5:1 E5:1
Dm | A5:2 F5:1
Am | E5:2 C5:1
E7 | B4:1.5 C5:.5 D5:1
E7 | G#5:2 E5:1
Am | C5:1.5 B4:.5 A4:1
Am | A4:3
""")
SERENATA_B = righe("""
C  | G5:2 E5:1
C  | C5:1 E5:1 G5:1
G7 | F5:2 D5:1
C  | E5:3
F  | A5:2 F5:1
C  | G5:2 E5:1
G7 | D5:1 E5:.5 F5:.5 B4:1
C  | C5:3
Dm | F5:2 D5:1
Am | E5:2 C5:1
E7 | D5:1 C5:1 B4:1
Am | A4:3
""")

BARCHETTA_A = righe("""
F  | A4:3 C5:3
C/E| G4:4 C5:2
Dm | F4:3 A4:3
Bb | D5:4 C5:2
F  | C5:3 A4:2 G4:1
Gm | Bb4:3 D5:3
C7 | C5:2 Bb4:1 G4:2 E4:1
F  | F4:6
""")
BARCHETTA_B = righe("""
Bb | F5:3 D5:3
F  | C5:3 A4:3
Gm | D5:2 C5:1 Bb4:3
Dm | A4:6
Bb | D5:3 F5:3
F  | C5:2 D5:1 C5:3
C7 | Bb4:3 G4:2 E4:1
F  | F4:6
""")


# La pastorale delle feste (8 dicembre – 6 gennaio): melodia nuova, col bordone della zampogna e i sonagli
PASTORALE_A = righe("""
G  | D5:3 B4:2 C5:1
C  | E5:3 C5:2 D5:1
G  | B4:3 D5:3
D  | A4:5 r:1
G  | D5:3 G5:2 F#5:1
C  | E5:3 G5:2 E5:1
D7 | D5:2 C5:1 A4:2 F#4:1
G  | G4:6
""")
PASTORALE_B = righe("""
C  | G5:3 E5:3
G  | D5:3 B4:3
Am | C5:2 B4:1 A4:3
D  | D5:3 F#5:3
C  | G5:2 A5:1 G5:2 E5:1
G  | D5:3 G5:3
D7 | F#5:2 E5:1 D5:2 C5:1
G  | B4:6
""")


def giro(battute, voce, **altro):
    return dict(battute=battute, voce=voce, **altro)


def vuote(battute, quante=4):
    """introduzione: gli accordi delle prime battute, senza melodia"""
    return [(sigla, []) for sigla, _ in battute[:quante]]


# battuta = quante unità; unita = tic di un'unità; bpm = quarti al minuto
BRANI = {
    "alba-in-masseria": dict(battuta=3, unita=TPQ, bpm=80, stile="arpeggio", giri=[
        giro(vuote(ALBA_A), None), giro(ALBA_A, "flauto"), giro(ALBA_A2, "flauto"),
        giro(ALBA_B, "flauto", archi=True), giro(ALBA_A, "mandolino", archi=True),
        giro(ALBA_A2, "flauto", archi=True)], coda=("D", "D5")),
    "pizzica-della-nonna": dict(battuta=12, unita=TPQ // 2, bpm=186, stile="pizzica", giri=[
        giro(vuote(PIZZICA_A, 2), None), giro(PIZZICA_A, "fisarmonica"),
        giro(PIZZICA_A, "fisarmonica", doppio="mandolino"), giro(PIZZICA_B, "mandolino"),
        giro(PIZZICA_A, "fisarmonica"), giro(PIZZICA_B, "fisarmonica", doppio="mandolino"),
        giro(PIZZICA_A, "fisarmonica", doppio="mandolino")], coda=("Am", "A4")),
    "serenata-sotto-la-pergola": dict(battuta=3, unita=TPQ, bpm=98, stile="valzer", giri=[
        giro(vuote(SERENATA_A), None), giro(SERENATA_A, "mandolino"), giro(SERENATA_B, "mandolino", archi=True),
        giro(SERENATA_A, "fisarmonica", archi=True)], coda=("Am", "A4")),
    "barchetta-al-tramonto": dict(battuta=6, unita=TPQ // 2, bpm=150, stile="barcarola", giri=[
        giro(vuote(BARCHETTA_A), None), giro(BARCHETTA_A, "clarinetto"), giro(BARCHETTA_B, "clarinetto", archi=True),
        giro(BARCHETTA_A, "flauto", archi=True), giro(BARCHETTA_B, "mandolino", archi=True),
        giro(BARCHETTA_A, "clarinetto", archi=True),
        giro(BARCHETTA_B, "flauto"), giro(BARCHETTA_A, "mandolino", archi=True)], coda=("F", "F4")),
    "pastorale-di-natale": dict(battuta=6, unita=TPQ // 2, bpm=112, stile="pastorale", giri=[
        giro(vuote(PASTORALE_A), None), giro(PASTORALE_A, "oboe"), giro(PASTORALE_B, "oboe", archi=True),
        giro(PASTORALE_A, "flauto", archi=True), giro(PASTORALE_B, "mandolino", archi=True),
        giro(PASTORALE_A, "oboe", doppio="flauto", archi=True)], coda=("G", "G4")),
}


class Partitura:
    def __init__(self, seme):
        self.caso = random.Random(seme)
        self.eventi = []  # (tic, ordine, byte)
        self.canali = {}
        self.eventi.append((0, 0, bytes([0xB9, 7, 76])))  # il tamburello sta un passo indietro

    def canale(self, strumento):
        if strumento not in self.canali:
            c = len(self.canali)  # il 9 è delle percussioni, qui non ci si arriva
            self.canali[strumento] = c
            banco, programma, volume, posto = STRUMENTI[strumento]
            for dati in ([0xB0 | c, 0, banco], [0xC0 | c, programma], [0xB0 | c, 7, volume],
                         [0xB0 | c, 10, posto], [0xB0 | c, 91, 55]):
                self.eventi.append((0, 0, bytes(dati)))
        return self.canali[strumento]

    def nota(self, strumento, inizio, durata, n, forza):
        c = 9 if strumento == "tamburello" else self.canale(strumento)
        inizio = max(1, int(inizio) + self.caso.randint(-6, 6))  # la mano non è un metronomo
        forza = max(1, min(127, forza + self.caso.randint(-5, 5)))
        self.eventi.append((inizio, 2, bytes([0x90 | c, n, forza])))
        self.eventi.append((inizio + max(30, int(durata) - 12), 1, bytes([0x80 | c, n, 0])))

    def midi(self, percorso, bpm):
        traccia = bytearray(b"\x00\xff\x51\x03" + struct.pack(">I", int(60e6 / bpm))[1:])
        prima = 0
        for tic, _, dati in sorted(self.eventi, key=lambda e: (e[0], e[1])):
            delta, byte = tic - prima, []
            byte.append(delta & 0x7F)
            while delta > 0x7F:
                delta >>= 7
                byte.append(0x80 | (delta & 0x7F))
            traccia += bytes(reversed(byte)) + dati
            prima = tic
        traccia += b"\x00\xff\x2f\x00"
        with open(percorso, "wb") as f:
            f.write(b"MThd" + struct.pack(">IHHH", 6, 0, 1, TPQ) + b"MTrk" + struct.pack(">I", len(traccia)) + traccia)


def melodia(p, strumento, t, u, note, forza):
    for n, d in note:
        if n is not None:
            if strumento == "mandolino" and d * u >= TPQ:  # le note lunghe del mandolino si tengono col tremolo
                passo = TPQ // 6
                colpi = int(d * u // passo)
                for i in range(colpi):
                    p.nota(strumento, t + i * passo, passo, n, forza - (14 if i % 2 else 0) - int(10 * i / colpi))
            else:
                p.nota(strumento, t, d * u, n, forza)
        t += d * u


def accompagna(p, stile, t, u, sigla, pari):
    fond, gradi, basso = accordo(sigla)
    voci = sorted(sopra((fond + g) % 12, 52) for g in gradi)  # accordo stretto per la chitarra
    giu, quinta = sopra(basso, 40), sopra((fond + 7) % 12, 40)
    # col basso diverso dalla fondamentale (C/E) la terza è già sotto: in cima all'arpeggio va la fondamentale
    colore = (fond + gradi[1]) % 12 if basso == fond else fond
    if stile == "arpeggio":
        r = sopra(basso, 45)
        terza = sopra(colore, r + 8)
        p.nota("basso", t, 3 * u, giu, 62)
        for i, n in enumerate([r, r + 7 if basso == fond else voci[1], r + 12, terza, voci[-1] + 12, terza]):
            p.nota("chitarra", t + i * u / 2, u * 1.4, n, 66 if i == 0 else 52)
    elif stile == "valzer":
        p.nota("basso", t, u, giu if pari else quinta, 74)
        for battito in (1, 2):
            for i, n in enumerate(voci):
                p.nota("chitarra", t + battito * u + i * 14, u * 0.8, n, 56 if battito == 1 else 48)
    elif stile == "barcarola":
        r = sopra(basso, 41)
        p.nota("basso", t, 3 * u, giu, 60)
        p.nota("basso", t + 3 * u, 3 * u, quinta, 50)
        terza = sopra(colore, r + 12)
        for i, n in enumerate([r, sopra((fond + 7) % 12, r + 1), r + 12, terza, r + 12, sopra((fond + 7) % 12, r + 1)]):
            p.nota("arpa", t + i * u, u * 2, n, 62 if i % 3 == 0 else 46)
    elif stile == "pastorale":
        r = sopra(fond, 43)
        for n in (r, r + 7):  # il bordone della zampogna, tenuto tutta la battuta
            p.nota("zampogna", t, 6 * u + 20, n, 52)
        for i, n in ((0, voci[0]), (2, voci[1]), (3, voci[-1]), (5, voci[1])):
            p.nota("arpa", t + i * u, u * 2, n + 12, 50 if i % 3 == 0 else 38)
        for i in (0, 3):
            p.nota("tamburello", t + i * u, u, 83, 34 if i == 0 else 22)  # sonagli di Natale, lontani
    else:  # pizzica: basso sui quattro battiti, chitarra battente, tamburello
        for i, n in enumerate([giu, quinta, giu, quinta]):
            p.nota("basso", t + 3 * i * u, 2 * u, n, 78 if i % 2 == 0 else 66)
        for i in (0, 2, 3, 5, 6, 8, 9, 11):
            corde = voci if i % 3 == 0 else list(reversed(voci))
            for j, n in enumerate(corde):
                p.nota("chitarra", t + i * u + j * 9, u * 0.9, n, 58 if i % 3 == 0 else 40)


def tamburello(p, t, u, piano):
    for i in range(12):
        p.nota("tamburello", t + i * u, u, 54, (58 if i % 3 == 0 else 24 if i % 3 == 1 else 34) - piano)  # sonagli, leggeri
        if i % 3 == 0:
            p.nota("tamburello", t + i * u, u, 64, (78 if i in (0, 6) else 58) - piano)  # pollice sulla pelle


def componi(nome):
    b = BRANI[nome]
    p, u, lunga = Partitura(nome), b["unita"], b["battuta"] * b["unita"]
    t = TPQ // 2
    for g in b["giri"]:
        for i, (sigla, note) in enumerate(g["battute"]):
            accompagna(p, b["stile"], t, u, sigla, i % 2 == 0)
            if b["stile"] == "pizzica":
                tamburello(p, t, u, 0 if g["voce"] else 8)
            if g["voce"]:
                melodia(p, g["voce"], t, u, note, 86)
                if g.get("doppio"):
                    melodia(p, g["doppio"], t, u, note, 64)
            if g.get("archi"):
                fond, gradi, _ = accordo(sigla)
                for grado in gradi[:3]:
                    p.nota("archi", t, lunga, sopra((fond + grado) % 12, 55), 48)
            t += lunga
    # coda: l'accordo di casa lasciato suonare
    sigla, ultima = b["coda"]
    fond, gradi, basso = accordo(sigla)
    p.nota("basso", t, lunga * 1.5, sopra(basso, 40), 66)
    for j, grado in enumerate(gradi):
        p.nota("chitarra", t + j * 60, lunga * 1.5, sopra((fond + grado) % 12, 52), 58)
    p.nota(b["giri"][-1]["voce"], t, lunga * 1.5, altezza(ultima), 70)
    secondi = (t + lunga * 1.5) / TPQ * 60 / b["bpm"]
    return p, secondi


def controlla():
    """Ogni battuta ha la durata giusta e le note lunghe sui battiti forti stanno nell'accordo."""
    guai = []
    for nome, b in BRANI.items():
        forte = {"arpeggio": 3, "valzer": 3, "pizzica": 6, "barcarola": 3, "pastorale": 3}[b["stile"]]
        for k, g in enumerate(b["giri"]):
            for i, (sigla, note) in enumerate(g["battute"]):
                dove = f"{nome} giro {k} battuta {i + 1} ({sigla})"
                if note and abs(sum(d for _, d in note) - b["battuta"]) > 1e-6:
                    guai.append(f"{dove}: dura {sum(d for _, d in note)}")
                fond, gradi, _ = accordo(sigla)
                t = 0.0
                for n, d in note:
                    if n is not None and t % forte == 0 and d >= (2 if b["battuta"] != 3 else 1.5):
                        if (n - fond) % 12 not in gradi:
                            guai.append(f"{dove}: nota {n} fuori dall'accordo sul battito forte")
                    t += d
    return guai


def suona(nome, cartella):
    p, secondi = componi(nome)
    midi, wav = os.path.join(cartella, nome + ".mid"), os.path.join(cartella, nome + ".wav")
    p.midi(midi, BRANI[nome]["bpm"])
    subprocess.run(["fluidsynth", "-q", "-ni", "-g", "0.5", "-r", "44100", "-C", "0",
                    "-o", "synth.reverb.room-size=0.55", "-o", "synth.reverb.level=0.6", "-F", wav, SF2, midi],
                   check=True)
    taglio = f"atrim=0:{secondi + 1.5:.2f},afade=t=out:st={secondi - 1.0:.2f}:d=2.5"
    misura = subprocess.run(["ffmpeg", "-nostats", "-i", wav, "-af", taglio + ",ebur128", "-f", "null", "-"],
                            capture_output=True, text=True, check=True).stderr
    forte = float(re.findall(r"I:\s+(-?[\d.]+) LUFS", misura)[-1])
    filtro = f"{taglio},volume={-18.0 - forte:.2f}dB,alimiter=limit=0.84:level=false"
    uscita = os.path.join(USCITA, nome + ".mp3")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-af", filtro, "-ar", "44100",
                    "-b:a", "96k", "-map_metadata", "-1", uscita], check=True)
    print(f"{nome}: {secondi:.0f} s, {os.path.getsize(uscita) // 1024} KB")


def main():
    guai = controlla()
    print("\n".join(guai) or "note a posto")
    if guai:
        sys.exit(1)
    if "--controlla" not in sys.argv:
        with tempfile.TemporaryDirectory() as cartella:
            for nome in BRANI:
                suona(nome, cartella)


if __name__ == "__main__":
    main()
