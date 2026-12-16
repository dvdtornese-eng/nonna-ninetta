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

## Da provare prima del lancio

- [ ] Telefono vero (Android e iPhone): tocco, foglio, qualità leggera, voce del browser.
- [ ] Tablet in orizzontale e in verticale.
- [ ] Link pubblico `/p/<token>/`: sola lettura, risposte senza IA.
- [ ] Contrasto dei colori con uno strumento.
- [ ] Rilettura delle 50 ricette da parte della redazione.
