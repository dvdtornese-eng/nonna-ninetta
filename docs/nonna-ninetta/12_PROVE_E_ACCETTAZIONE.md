# 12 · Prove e accettazione

## Prove automatiche

`strumenti/prova-nonna.py` (solo in locale; aggiunge una ricetta di prova e la lascia archiviata). Ultimo esito: 33 controlli, 0 falliti. Controlla:
- il ricettario parte con 50 ricette pubblicate (le sei iniziali e 44 aggiunte), ognuna con almeno una fonte;
- i filtri (stagione, festa, difficoltà, testo) restituiscono le ricette giuste;
- la scheda contiene fonti, ingredienti e passi; una ricetta non pubblicata non si vede;
- preferite, salvate, preparazioni e scoperte si salvano per l'utente;
- la redazione salva una bozza, rifiuta la pubblicazione senza fonti, pubblica con una fonte, archivia;
- un ingrediente già esistente scritto per nome non crea un doppione;
- chi non ha fatto l'accesso riceve un rifiuto (il controllo per un account senza diritti di redazione è `nn_e_redazione()`, da provare con un secondo account).

## Prove a mano fatte il 6/12/2026 (Chromium senza GPU)

| Prova | Esito |
|---|---|
| Accesso, caricamento delle sei ricette, nessun errore JavaScript | ✅ |
| Filtro inverno: ciceri e tria, fave e cicorie, pittule | ✅ |
| Preferita e preparazione salvate sul server | ✅ |
| Macchina a stati: passaggi registrati, passaggi vietati rifiutati | ✅ |
| Nonna GLB visibile e animata; sala, cantina, uliveto raggiungibili | ✅ (schermate) |
| Redazione: salvataggio, rifiuto senza fonti | ✅ |

## Provato nel primo giro (D-100…D-105) e nel lotto I (D-108)

Tutto con Playwright e Chromium senza GPU (swiftshader): telefono 320×640, 390×844 col tocco, 844×390 girato e PC 1440×900.

| Prova | Esito |
|---|---|
| Cucina guidata senza rete («Non riesco a raggiungere il ricettario», Riprova, copia salvata), timer con pausa e ore leggibili, «Riprendi» dopo la ricarica, ricerca senza accenti | ✅ (D-102) |
| Aree di tocco di almeno 44 px col dito su ogni vista; barra in alto su una riga; maniglia, «Solo nonna», Esc; «Dove va la nonna» da tastiera | ✅ (D-103) |
| Contrasti misurati (giallo/olive, testo muto, interruttore) | ✅ (D-103) |
| Triangoli e chiamate per vista contro i tetti (`strumenti/prova-nonna-mondo.mjs`) | ✅ (D-100…D-105) |
| Barra in alto a 320 px su una riga, senza taglio dell'ora | ✅ (D-108) |
| Fumetto spento: il tasto «Avanti» non si raggiunge col Tab e non è nell'albero accessibile; riacceso, torna subito | ✅ (D-108) |
| Esc nel campo «Chiedi alla nonna»: il pannello resta (PC, telefono in piedi, telefono girato) | ✅ (D-108) |
| Audio che parte con un trascinamento del dito, solo con un gesto vero (prova con l'attivazione utente simulata come su iPhone) | ✅ (D-108) |
| Zero errori in console (restano gli avvisi di swiftshader sulle letture GPU) | ✅ |

Quello che il Chromium senza GPU non può dire resta nella lista qui sotto.

## Da provare prima del lancio

- [ ] Telefono vero (Android e iPhone): tocco, foglio, qualità leggera, voce del browser.
- [ ] Telefono vero: fotogrammi al secondo (fps) in qualità piena e leggera: senza GPU non si misurano.
- [ ] Telefono vero: schermo che resta acceso mentre si cucina (Wake Lock), vibrazione e suono a fine timer.
- [ ] Telefono vero: lettore di schermo (VoiceOver su iPhone, TalkBack su Android) su Casa, ricetta, cucina guidata e fumetto.
- [ ] Telefono vero: audio che parte con il primo trascinamento o tocco, musica e ambiente in sottofondo.
- [ ] Tablet in orizzontale e in verticale.
- [ ] Link pubblico `/p/<token>/`: sola lettura, risposte senza IA.
- [ ] Rilettura delle 50 ricette da parte della redazione.
