"""Toglie da modelli/interni.glb e interni-leggera.glb (e dai loro .json) i pezzi che la riduzione aveva rovinato:
li rifanno modelli/interni-ricordi.glb, casa/rifatti.gd e casa/dettagli_*.gd. Cancella le immagini che erano solo loro.
Si rilancia dopo ogni conversione (lo fa da sé cuoci.mjs); la seconda volta non trova niente e non tocca niente.
I nodi che li reggono restano: ricordi.py ci legge il posto di ogni ricordo.
Uso, da godot/: python3 casa/strumenti/togli.py     (poi si reimporta)"""
import json
import struct
from pathlib import Path

MODELLI = Path(__file__).resolve().parents[2] / "modelli"
ROVINATI = {
    "botte_agrumi_rifatto", "wicker_basket_01", "formaggio_rifatto", "piatto_zuppa-di-pesce_rifatto",
    "vaso_fiori_rifatto", "ramo_ulivo_rifatto", "ricordo_piazza-vizinada_rifatto", "ricordo_basco-frutti-bosco_rifatto",
    "ricordo_cittadella-deserto_rifatto", "ricordo_costa-sarda_rifatto", "ricordo_mappa-illinois_rifatto", "rame",
}
IMMAGINI = ("colore", "normali", "orm", "emissione", "occlusione")


def leggi_glb(percorso):
    b = percorso.read_bytes()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[20 + n + 8:]


def scrivi_glb(percorso, j, corpo):
    testa = json.dumps(j, separators=(",", ":"), ensure_ascii=False).encode()
    testa += b" " * (-len(testa) % 4)
    corpo += b"\0" * (-len(corpo) % 4)
    percorso.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(testa) + len(corpo))
                         + struct.pack("<I4s", len(testa), b"JSON") + testa
                         + struct.pack("<I4s", len(corpo), b"BIN\0") + corpo)


def tieni(elenco, usati):
    """l'elenco ridotto agli indici usati, e la tabella vecchio -> nuovo"""
    ordine = sorted(usati)
    return [elenco[i] for i in ordine], {vecchio: nuovo for nuovo, vecchio in enumerate(ordine)}


def sfoltisci(j, corpo):
    """toglie i nodi rovinati con i loro figli, poi tutto ciò che così non usa più nessuno"""
    nodi = j["nodes"]
    via = [i for i, n in enumerate(nodi) if n.get("name") in ROVINATI]
    for i in via:  # l'elenco si allunga mentre lo si scorre: dentro anche i discendenti
        via.extend(nodi[i].get("children", []))
    via = set(via)
    if not via:
        return None

    j["nodes"], nuovo_nodo = tieni(nodi, set(range(len(nodi))) - via)
    for scena in j["scenes"]:
        scena["nodes"] = [nuovo_nodo[i] for i in scena["nodes"] if i not in via]
    for n in j["nodes"]:
        if "children" in n:
            figli = [nuovo_nodo[i] for i in n.pop("children") if i not in via]
            if figli:
                n["children"] = figli

    j["meshes"], nuova_maglia = tieni(j["meshes"], {n["mesh"] for n in j["nodes"] if "mesh" in n})
    for n in j["nodes"]:
        if "mesh" in n:
            n["mesh"] = nuova_maglia[n["mesh"]]
    prim = [p for m in j["meshes"] for p in m["primitives"]]

    j["materials"], nuovo_materiale = tieni(j["materials"], {p["material"] for p in prim if "material" in p})
    for p in prim:
        if "material" in p:
            p["material"] = nuovo_materiale[p["material"]]

    usati = {i for p in prim for i in [*p["attributes"].values(), p["indices"]]}
    j["accessors"], nuovo_accessore = tieni(j["accessors"], usati)
    for p in prim:
        p["attributes"] = {k: nuovo_accessore[i] for k, i in p["attributes"].items()}
        p["indices"] = nuovo_accessore[p["indices"]]

    # le viste intrecciate (vertici) si copiano intere; dalle altre (indici) solo i pezzi ancora usati
    viste, pezzi, lungo = [], [], 0
    for k, vista in enumerate(j["bufferViews"]):
        suoi = [a for a in j["accessors"] if a["bufferView"] == k]
        if not suoi:
            continue
        da = vista.get("byteOffset", 0)
        if "byteStride" in vista:
            dati = corpo[da:da + vista["byteLength"]]
        else:
            dati = b""
            for a in suoi:
                quanto = a["count"] * {5121: 1, 5123: 2, 5125: 4, 5126: 4}[a["componentType"]] \
                    * {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
                inizio = da + a.get("byteOffset", 0)
                a["byteOffset"] = len(dati)
                dati += corpo[inizio:inizio + quanto]
                dati += b"\0" * (-len(dati) % 4)
        for a in suoi:
            a["bufferView"] = len(viste)
        viste.append({**vista, "byteOffset": lungo, "byteLength": len(dati)})
        dati += b"\0" * (-len(dati) % 4)
        pezzi.append(dati)
        lungo += len(dati)
    j["bufferViews"] = viste
    j["buffers"] = [{"byteLength": lungo}]
    return b"".join(pezzi)


def main():
    lasciate = set()
    for nome in ("interni", "interni-leggera"):
        glb, scheda = MODELLI / (nome + ".glb"), MODELLI / (nome + ".json")
        j, corpo = leggi_glb(glb)
        corpo = sfoltisci(j, corpo)
        if corpo is None:
            print(nome, "già a posto")
            continue
        scrivi_glb(glb, j, corpo)
        info = json.loads(scheda.read_text())
        vivi = {m["name"] for m in j["materials"]}
        for materiale in [m for m in info["materiali"] if m not in vivi]:
            lasciate |= {info["materiali"][materiale][k] for k in IMMAGINI if info["materiali"][materiale].get(k)}
            del info["materiali"][materiale]
        nomi = {n.get("name") for n in j["nodes"]}
        for voce in ("istanze", "extra"):
            info[voce] = {k: v for k, v in info[voce].items() if k in nomi}
        scheda.write_text(json.dumps(info, separators=(",", ":"), ensure_ascii=False))
        print(nome, "%.2f MB" % (glb.stat().st_size / 1e6))
    ancora = {v.get(k) for s in MODELLI.glob("*.json") for v in json.loads(s.read_text())["materiali"].values() for k in IMMAGINI}
    for immagine in sorted(lasciate - ancora):
        for file in MODELLI.glob("tex/" + immagine + "*"):
            file.unlink()
        print("cancellata", immagine)


if __name__ == "__main__":
    main()
