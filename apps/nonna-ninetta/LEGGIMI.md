# Cucina di Nonna Ninetta (app del portale)

Gioco 3D di cucina salentina (three.js r149, senza librerie esterne). Nonna Ninetta vive nella masseria e
guida passo passo nelle ricette del **ricettario verificato**: ogni ricetta ha una classificazione e le sue
fonti, e la scrivono solo gli amministratori. Documenti completi in `docs/nonna-ninetta/`.

## File

| File | Che cosa fa |
|---|---|
| `index.html`, `stile.css` | La pagina del gioco. Niente script né stili scritti nell'HTML (CSP del sito). |
| `gioco.js` | Interfaccia: archivio con filtri, scheda ricetta, cucina passo passo, quaderno, mappa, impostazioni, chat. |
| `mondo.js` | La scena 3D: la masseria di Davide (GLB) con campagna e mare intorno, gli interni arredati (cucina, sala, cantina), i percorsi della nonna e il passaggio dal portale; animali; giorno e notte, stagioni, meteo, luci delle feste. |
| `nonna.js` | La nonna come macchina a stati (AttivitaQuotidiana, SalutoContestuale, Cucina, Spiegazione, Interazione, Riposo) e il fumetto. |
| `dialoghi.js` | Le battute della nonna. Nessuna battuta afferma fatti sul cibo: quelli vengono solo dal ricettario. |
| `audio.js` | Quattro canali indipendenti (musica, ambiente, effetti, voce), salvati nel browser. Musica da file MP3 in `musica/`; voce del browser; voce remota predisposta ma spenta. |
| `musica/` | Quattro brani chill in pubblico dominio (CC0) da OpenGameArt.org. Fonti e licenze in `musica/CREDITS.md`. |
| `ricettario.php` + `lib/ricettario.php` | API del ricettario: elenco e filtri, scheda, dati personali, redazione. Tabelle `nn_*` create da sole. |
| `lib/semi.php` | Le sei ricette di partenza con le loro fonti (consultate il 6/12/2026). |
| `lib/semi-salento.php` | Le 44 ricette salentine aggiunte, ognuna con la sua scheda di Salentonline.it come fonte. |
| `lib/semi-salento-2.php` | Altre 25 ricette da schede di Salentonline.it (blocco B8, lotto 1, 15/12/2026), tutte in «revisione» e quindi nascoste fino all'approvazione della redazione; caricate una volta sola da `nn_semina_salento_2()`. |
| `redazione.html/.css/.js` | Pannello per gli amministratori: scrivere, rivedere, pubblicare, archiviare; fonti, territori, media con licenza. |
| `chiedi.php` | Domande alla nonna con l'IA del portale, che risponde **solo** dal ricettario verificato e dice quando una cosa manca. |
| `assets/models/` | Masseria, interni, nonna, ape e bici, mappa delle altezze. Vedi `assets/models/README.md` e `CREDITS.md`. |
| `gltf-loader.js` | GLTFLoader di three.js r149 (MIT), adattato per la build globale. |
| `meshopt-decoder.js` | Decodificatore di meshoptimizer (MIT): apre i modelli compressi senza perdita (D-75). È WebAssembly, permesso solo a questo gioco dal campo `csp` di `apps/apps.json`. |
| `ktx2/` | Trascodificatore delle immagini KTX2 dei modelli (D-78): `ktx2.js` (`window.NNKtx2`, dato a `GLTFLoader.setKTX2Loader`), `lavoratore.js` (Web Worker), `trascodifica.wasm` (da Basis Universal 1.60, sorgente in `app-sorgenti/nonna-ninetta-ktx2/`). WebAssembly puro: basta lo stesso `'wasm-unsafe-eval'`. |
| `effetti.js` | Effetti scritti in three.js, senza librerie (D-76, D-77). Un solo disegno di particelle per tutto: vapore della pentola, fumo dei comignoli e della bocca del forno, scintille e braci, farina, polvere dei passi, lucciole d'estate, gocce del pozzo; l'acqua del pozzo (nastro, cerchi, chiazza bagnata) è una maglia sola. Al più 200 particelle vive (120 in leggera). Tacciono oltre 30 m dalla camera (i comignoli oltre 70 m); con il risparmio dati resta solo la farina. `mondo.js` le guida con `FXS` (posti, luce, piedi, forno aperto). |

## Regole che il codice rispetta

- Il gioco si usa senza audio: ogni battuta è scritta. Musica, ambiente e voce partono spenti.
- Niente punteggi, livelli o classifiche. Il quaderno raccoglie ricette fatte, luoghi e feste, senza conteggi da gara.
- Una ricetta si pubblica solo con almeno una fonte. Gli stati sono bozza, revisione, pubblicata, archiviata; ogni modifica lascia una revisione.
- I dati personali (preferite, salvate, preparate) stanno sul server se c'è un account, altrimenti nel browser (`ninetta-locale`).
- I link condivisi sono `#ricetta/<slug>`: nessun dato personale nell'indirizzo.
- Dal link pubblico `/p/<token>/` la chat usa solo risposte cercate nel database, senza IA.

## Provare in locale

```bash
TORNIL_UTENTE=prova TORNIL_PASSWORD='…' python3 strumenti/prova-nonna.py   # API, filtri, redazione, dati personali
```

`?giorno=AAAA-MM-GG` nell'indirizzo finge un'altra data (stagioni, feste, luci di Natale).
`?qualita=leggera` forza la scena leggera (niente modelli GLB, niente ombre).

## Licenze

three.js e GLTFLoader: MIT (`LICENZA-three.txt`). Decodificatore di meshoptimizer: MIT (`LICENZA-meshoptimizer.txt`). Trascodificatore KTX2: Basis Universal 1.60 (Apache 2.0) e zstd (BSD), testi in `ktx2/LICENZE.txt`. Font Gloock, Figtree, Kalam: SIL OFL 1.1 (`font/`).
Modelli 3D: generati con Meshy da Davide Tornese (piano Pro). Musica: brani CC0 (pubblico dominio), elenco in
`musica/CREDITS.md`. Le fonti delle ricette sono citate in ogni scheda.
