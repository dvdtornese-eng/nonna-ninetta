# Cucina a mani («Lo faccio io»)

`cucina.tscn` (la carica `nucleo/principale.gd`), classe `CucinaMani`, gruppo `cucina_mani`.

- `CucinaMani.si_puo(passo)` · `comincia(passo, finito)` · `lascia()` · `CucinaMani.attiva`.
  `finito` si chiama senza argomenti, una volta, sia a gesto compiuto sia lasciato.
- Niente punti, tempo o errori. «Fai tu, nonna» o Esc per lasciare. Da tastiera: spazio o una freccia tenuti giù.
- Gesti (`gesti/`, base `gesto.gd`): `knead` impasta, `cut` taglia, `stir` mescola, `pour` `water` `sprinkle` versa,
  `roll` stendi, `shape` forma (12 orecchiette), `plate` impiatta, `oven` forno (pala, teglia, chiusino), `fry` friggi
  (7 pezzi, girati due volte), `pick` monda (baccelli o foglie nella ciotola), `taste` assaggia (pesca, soffia, porgi).
  `wait` non ha gesto. Il dito arriva come punti sul piano: la tastiera usa `guida(t)`.
- Ortaggio, liquido, polvere e cibo si scelgono dalle parole del testo del passo; se non ce n'è una nota, forma generica.
- La prima volta di ogni gesto un'ombra di dito fa il movimento per 1,5 s (`accenno(t)`, che non deve cambiare niente);
  si ricorda in `Memoria`, chiave `ninetta-gesti-visti`.
- Quantità: ogni gesto chiede circa 2–3 m di dito (i versamenti 9 s di tasto): 10–15 secondi di movimento normale.
- Il forno si fa sulla soglia della bocca vera (`TOCCO_forno_bocca`); la nonna si fa da parte.
- Se la casa c'è: la nonna va al posto (`ManiCasa.POSTI`), guarda le mani, camera `mani()`. Se non c'è: banco di ripiego a y = −400.
- Il pannello va a `linea` durante il gesto e torna com'era.

## Suoni usati (`Suoni.effetto` / `continuo`)
`impasto coltello mattarello orecchietta spolvera piatto bravo sfrigolio soffia posa tonfo bicchiere forno_apre forno_chiude`,
continui `mestolo versa`; via `Eventi.gesto`: `farina mescola`. Mancano (reparto suono): frittura continua, pala che
striscia sulla pietra, baccello che si apre.

## Come si prova
- `strumenti/unita.sh test_cucina` (finiscono, si lasciano, da tastiera).
- `cucina/foto.sh 390x844 '[{"chiama":["ProvaCucina","tasto",[true]]},{"aspetta":2},{"foto":"/tmp/a.png"}]' --azione=stir --testo=fave`
- Nel gioco intero: `{"chiama":["Principale/Mondo/CucinaMani","prova_gesto",["knead"]]}`.

## Numeri
Per differenza nel gioco vero (con e senza il gesto): 700 – 19 000 triangoli, 1 – 11 chiamate (massimo: `cut` 19 000, `fry` 11).

## Trappole già viste
- Nelle prove lente la camera impiega parecchi fotogrammi ad arrivare: prima di fotografare o toccare un punto preciso
  usare `{"fotogrammi":22}`, non pochi secondi.
- Molte maglie uguali o ferme vanno unite (vedi `taglia._unisci`).

## Manca
Telefono vero e browser (WebGL2), vibrazione e suono ascoltati. Le mani non si vedono, di proposito.
