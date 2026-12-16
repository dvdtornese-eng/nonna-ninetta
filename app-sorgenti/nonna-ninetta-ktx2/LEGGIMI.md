# Trascodificatore KTX2 di Nonna Ninetta

Le immagini dei modelli 3D del gioco sono file KTX2 (Basis Universal, ETC1S): restano compresse anche sulla scheda
video del telefono, che così usa molta meno memoria (in piena da ~317 a ~85 MB, misura del 12/12/2026). Il passo 21
dei modelli (`app-sorgenti/nonna-ninetta-3d/ktx2.mjs`) le prepara; il gioco le apre con questo trascodificatore.
Decisione D-78 in `docs/nonna-ninetta/11_DECISIONI_APERTE.md`.

## Perché un trascodificatore nostro

Quello di three.js (e quello già compilato di Basis Universal) è fatto con Emscripten ed embind, che crea funzioni
JavaScript al volo con `new Function`: servirebbe `'unsafe-eval'` nella CSP, e Davide ha permesso solo
`'wasm-unsafe-eval'`, solo per Nonna Ninetta (12/12/2026). Questo invece è WebAssembly puro: poche funzioni C
esportate e nessun JavaScript generato. Importa soltanto tre funzioni WASI (`fd_close`, `fd_seek`, `fd_write`), che
`lavoratore.js` finge.

## I file

| File | Dove | Cosa fa |
|---|---|---|
| `trascodifica.cpp` | qui | le funzioni esportate (`nt_apri`, `nt_info`, `nt_comincia`, `nt_livello`, `nt_byte`, `nt_trascodifica`, …) attorno a `basist::ktx2_transcoder` |
| `compila.sh` | qui | scarica Basis Universal 1.60 e compila `trascodifica.wasm` con Zig |
| `trascodifica.wasm` | `apps/nonna-ninetta/ktx2/` | il modulo compilato (~500 KB, ~250 KB compresso dal server) |
| `lavoratore.js` | `apps/nonna-ninetta/ktx2/` | il Web Worker: sceglie il formato per la scheda video e trascodifica tutti i livelli |
| `ktx2.js` | `apps/nonna-ninetta/ktx2/` | `window.NNKtx2`: avvia uno o due lavoratori, dà a `GLTFLoader` il caricatore KTX2 (`setKTX2Loader`) |
| `LICENZE.txt` | `apps/nonna-ninetta/ktx2/` | licenze di Basis Universal (Apache 2.0), zstd (BSD) e della libreria di Zig |

## Ricompilare

Serve Zig 0.14.1 (`pip install ziglang==0.14.1`, oppure dal sito di Zig) e git:

```bash
bash app-sorgenti/nonna-ninetta-ktx2/compila.sh
# altre cartelle: LAVORO=/tmp/x ZIG="/percorso/zig" bash …/compila.sh
```

Poi cambiare `VERSIONE` in `ktx2.js` e il `?v=` di `ktx2.js` in `index.html`, così i telefoni non tengono il vecchio.

## Quale formato arriva alla scheda video

`lavoratore.js` (funzione `scegli`) segue l'ordine di three.js: ASTC per UASTC, ETC2 per ETC1S, poi BC7, poi S3TC
(solo se c'è anche la sua estensione sRGB per le immagini a colori), poi ETC1 (mai per colori sRGB), infine RGBA
semplice. Prove: `?prova=1&ktx2=rgba|etc2|bc7|dxt|astc|etc1`; `NNKtx2.stato()` dice formati, millisecondi e byte.

I lavori vanno subito tutti ai lavoratori (al meno carico): se ne ricevessero uno per volta, ogni immagine
aspetterebbe un fotogramma della pagina e su un telefono lento la casa arrivava 15 secondi dopo. I lavoratori partono
con `NNKtx2.prepara()` e si spengono da soli dopo 5 secondi senza lavoro.
