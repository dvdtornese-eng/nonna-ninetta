---
name: ninetta-reparto
description: Come lavora un reparto di Nonna Ninetta in Godot: proprietà dei file, prove, consegna all'integratore, trappole.
---
# Lavoro di reparto (Nonna Ninetta, Godot)

1. **Leggere** `godot/ARCHITETTURA.md` §2-§4, la propria sezione di `godot/DIFETTI.md`, il `LEGGIMI.md` della cartella. Non tutto il resto.
2. **Ramo**: partire da `origin/main` aggiornato, lavorare sul proprio ramo, mai spingere su `main`, niente fusioni di PR.
3. **File**: solo i propri (`godot/PROPRIETA.json`). Per un file altrui si chiede all'integratore. Firme di §3: solo aggiunte.
4. **Prove** (da `godot/`): `strumenti/controlla.sh` · `strumenti/unita.sh` · `strumenti/prova.sh 390x844 '[…]'` con foto guardate
   (telefono 390×844 e computer 1280×800) · `misure` nei tetti. Un difetto corretto ha una prova in `prove/unita/`.
   Mentre si corregge si rilanciano solo le prove fallite.
5. **Controllo dell'area**: `node godot/strumenti/proprieta.mjs --ramo HEAD --area <area>` deve essere verde.
6. **Consegna** all'integratore, poche righe: ramo, commit, cosa è verificato, cosa no, cosa serve da altri.
   Consegne piccole e frequenti (meglio una oggi che cinque insieme).

## Trappole
- Il motore web è ridotto: usare una classe o un modulo nuovo (`Decal`, `FogVolume`, rumore, RegEx…) cambia il profilo e la
  pubblicazione torna al motore lento. Controllare: `node godot/strumenti/profilo-motore.mjs` non deve cambiare; se serve, dirlo.
- Gli shader si compilano al primo uso e fermano la pagina: ciò che compare dopo va preparato dietro il velo d'attesa (`Pacchi.prepara()`).
- Dopo un cambio in `materiali/` o `modelli/`: cancellare `.godot/imported/<modello>.glb-*` e reimportare (sennò terreno bianco).
- Repository **pubblico**: solo materiali CC0/CC BY/MIT/OFL/Apache con riga nei crediti; mai chiavi o dati personali. Nessuna spesa.
- Senza scheda grafica un fotogramma può durare un secondo: i tempi di qui non dicono nulla di un telefono. Mai dire «verificato» per
  ciò che non si è visto girare.
