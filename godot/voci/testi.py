"""Che cosa dice la nonna: le frasi fisse e i testi delle ricette, e come si pronunciano."""
import hashlib
import json
import os
import re
import unicodedata
import urllib.request
import http.cookiejar
from pathlib import Path

GODOT = Path(__file__).resolve().parent.parent

# Frasi che il gioco compone nel codice (gioco.js, nonna.js): se cambiano lì, vanno cambiate anche qui
DAL_CODICE = [
    "Eccomi, ora mi senti?",
    # la vigilia e le feste dopo Natale: nucleo/calendario.gd, campo «oggi»
    "Oggi è la vigilia di Natale.",
    "Sono le feste di Natale.",
    "Piano piano, mi gira la testa!",
    "Ciao! Siediti, scegli una ricetta e cuciniamo.",
    "Nel ricettario non trovo niente che corrisponda proprio. Intanto guarda queste.",
    "Con quello che mi dici nel ricettario non trovo niente.",
    "Dimmi cosa hai in casa, o che voglia hai: un dolce, una pasta, qualcosa di veloce.",
    # cucina con le mani: cucina/cucina_mani.gd (FRASI) e cucina/gesti/assaggia.gd
    "Brava gente, chi mette le mani in cucina!",
    "Così, con calma. La fretta lasciala fuori dalla porta.",
    "Mi piace come lo fai.",
    "Ecco fatto. Lo vedi che sai fare?",
    "Bello! Mi hai fatto compagnia.",
    "Le tue mani stanno imparando.",
    "Fammi sentire… Mmh. Mi fido del tuo naso: assaggia anche tu.",
]


def normalizza(testo: str) -> str:
    """La stessa regola di `Suoni.normalizza()` in audio/suoni.gd: se cambia una, cambia l'altra."""
    t = unicodedata.normalize("NFC", testo)
    t = re.sub(r'[«»"“”]', "", t)
    return re.sub(r"\s+", " ", t).strip()


def chiave(testo: str) -> str:
    return hashlib.md5(normalizza(testo).encode("utf-8")).hexdigest()[:12]


def _stringhe(x):
    if isinstance(x, str):
        yield x
    elif isinstance(x, dict):
        for v in x.values():
            yield from _stringhe(v)
    elif isinstance(x, list):
        for v in x:
            yield from _stringhe(v)


def ricette(da_file: str = "", server: str = "http://127.0.0.1:8000") -> list:
    """Il ricettario, dal file indicato o dall'anteprima locale (accesso con TORNIL_UTENTE e TORNIL_PASSWORD)."""
    if da_file:
        return json.loads(Path(da_file).read_text())["ricette"]
    utente, parola = os.environ.get("TORNIL_UTENTE"), os.environ.get("TORNIL_PASSWORD")
    if not utente or not parola:
        raise SystemExit("Imposta TORNIL_UTENTE e TORNIL_PASSWORD (anteprima locale), oppure usa --ricette file.json")
    apri = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()))

    def chiama(percorso, dati=None):
        richiesta = urllib.request.Request(server + percorso, data=json.dumps(dati).encode() if dati else None,
                                           headers={"Content-Type": "application/json", "Accept": "application/json"})
        return json.load(apri.open(richiesta, timeout=30))

    gettone = chiama("/api/sessione.php")["csrf"]
    chiama("/api/accesso.php", {"utente": utente, "password": parola, "csrf": gettone})
    return chiama("/apps/nonna-ninetta/ricettario.php?azione=tutte")["ricette"]


def frasi_fisse(elenco: list) -> list:
    """I dialoghi, le frasi composte nel codice, le feste e i ritorni in cucina. Senza doppioni."""
    dialoghi = json.loads((GODOT / "dati" / "dialoghi.json").read_text())
    testi = list(_stringhe(dialoghi)) + DAL_CODICE
    passi = max((len(r.get("passi") or []) for r in elenco), default=8)
    testi += [f"Rieccoci: eravamo al passo {n}." for n in range(1, max(passi, 10) + 1)]
    feste = {}
    for r in elenco:
        for f in r.get("festivita") or []:
            feste.setdefault(f["chiave"], {"nome": f["nome"], "titoli": []})["titoli"].append(r["titolo"])
    for f in feste.values():
        testi.append(f"Oggi è {f['nome']}.")
        verbo = "c'è" if len(f["titoli"]) == 1 else "ci sono"  # come nonna.gd, frase_festa()
        testi.append(f"Per questa festa nel ricettario {verbo} {' e '.join(f['titoli'])}.")
    testi += [f"Questa è {r['titolo']}." for r in elenco if not r.get("frase_inizio")]
    return _senza_doppioni(testi)


def frasi_ricetta(r: dict, fisse: set) -> list:
    """Ciò che la nonna può leggere seguendo una ricetta: inizio, passi, consigli dei passi, fine."""
    testi = [r.get("frase_inizio") or ""]
    for p in r.get("passi") or []:
        testi += [p.get("testo") or "", p.get("nota") or ""]
    testi.append(r.get("frase_fine") or "")
    return [t for t in _senza_doppioni(testi) if chiave(t) not in fisse]


def _senza_doppioni(testi):
    visti, esito = set(), []
    for t in testi:
        t = normalizza(t)
        if t and chiave(t) not in visti:
            visti.add(chiave(t))
            esito.append(t)
    return esito


# ---------- pronuncia: si riscrive solo ciò che la voce leggerebbe male ----------
UNITA = {"g": "grammi", "kg": "chili", "ml": "millilitri", "cl": "centilitri", "l": "litri", "cm": "centimetri",
         "mm": "millimetri", "min": "minuti", "h": "ore"}

# parole salentine e di cucina: (come è scritta, come va detta). L'accento grave/acuto guida l'appoggio della voce.
PAROLE = [
    (r"beddhu meu", "bèddu mèu"), (r"\bUe'", "Uè"), (r"Bongiornu", "Bongiórnu"), (r"Bonasira", "Bonasìra"),
    (r"\b[Ss]ciamu\b", "Sciàmu"), (r"ciceri e tria", "cìceri e trìa"), (r"\bCiceri\b", "Cìceri"),
    (r"\b[Pp]ittule\b", "pìttule"), (r"\b[Ff]risa\b", "frìsa"), (r"\b[Ff]rise\b", "frìse"),
    (r"\b[Pp]uddhiche\b", "pùddiche"), (r"\bcu loe\b", "cu lòe"), (r"[Pp]urceddhruzzi", "purceddrùzzi"),
    (r"[Pp]izzarieddhi", "pizzarièddi"), (r"[Pp]izzicarieddhi", "pizzicarièddi"), (r"[Tt]ajeddha", "tajèdda"),
    (r"[Ss]tanàtu", "stanàtu"), (r"'ncannulate", "incannulàte"), (r"[Cc]icureddre", "cicurèddre"),
    (r"a pignatu", "a pignàtu"), (r"[Ss]prusciani", "sprusciàni"), (r"[Zz]anguni", "zangùni"),
    (r"\bMo'", "Mo"), (r"\bMena\b", "Ména"), (r"Rieccoci:", "Rieccoci."),
]


# frasi intere da scrivere in altro modo perché si capiscano
SPECIALI = {
    "Ciao, beddhu meu!": "Ciao, bèddu, mèu.",
    "Oh, eccoti qua!": "Oooh, èccoti qua!",
}


def pronuncia(testo: str) -> str:
    t = normalizza(testo)
    if t in SPECIALI:
        return SPECIALI[t]
    t = re.sub(r"(\d)\s*°\s*C\b", r"\1 gradi", t)
    t = re.sub(r"(\d)\s*°", r"\1 gradi", t)
    t = re.sub(r"(\d+)\s*[-–]\s*(\d+)", r"\1 o \2", t)          # «25-30 minuti»
    t = re.sub(r"\b1/2\b|½", "mezzo", t)
    t = re.sub(r"(\d)\s*(kg|ml|cl|cm|mm|min|g|l|h)\b\.?(?!')", lambda m: f"{m[1]} {UNITA[m[2]]}", t)
    t = re.sub(r"(?<![\d,.])1 (minuti|grammi|chili|litri|millilitri|centimetri)\b", lambda m: "1 " + m[1][:-1] + "o", t)
    t = re.sub(r"(?<![\d,.])1 ore\b", "1 ora", t)
    t = re.sub(r"\bn\.\s*(?=\d)", "numero ", t)              # «ricetta n. 126»
    t = t.replace("[DA VERIFICARE]", "Da verificare:")
    for schema, detto in PAROLE:
        t = re.sub(schema, detto, t)
    return t
