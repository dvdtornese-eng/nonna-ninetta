# Cucina a mani («Lo faccio io»)

`cucina.tscn` (la carica `nucleo/principale.gd`), classe `CucinaMani`, gruppo `cucina_mani`.

- `CucinaMani.si_puo(passo)` · `comincia(passo, finito)` · `lascia()` · `CucinaMani.attiva`.
  `finito` si chiama senza argomenti, una volta, sia a gesto compiuto sia lasciato.
- Niente punti, tempo o errori. «Fai tu, nonna» o Esc per lasciare. Da tastiera: spazio o una freccia tenuti giù.
- Gesti (`gesti/`, base `gesto.gd`): `knead` impasta, `cut` taglia, `stir` mescola, `pour` `water` `sprinkle` versa,
  `roll` stendi, `shape` forma (8 orecchiette), `plate` impiatta. Il dito arriva come punti sul piano: la tastiera usa `guida(t)`.
- Ortaggio, liquido, polvere e cibo si scelgono dalle parole del testo del passo; se non ce n'è una nota, forma generica.
- Se la casa c'è: la nonna va al posto (`ManiCasa.POSTI`), guarda le mani, camera `mani()`. Se non c'è: banco di ripiego a y = −400.
- Il pannello va a `linea` durante il gesto e torna com'era.

## Suoni usati (`Suoni.effetto` / `continuo`)
`impasto coltello mattarello orecchietta spolvera piatto bravo`, continui `mestolo versa`; via `Eventi.gesto`: `farina mescola`.

## Come si prova
- `strumenti/unita.sh test_cucina` (finiscono, si lasciano, da tastiera).
- `cucina/foto.sh 390x844 '[{"chiama":["ProvaCucina","tasto",[true]]},{"aspetta":2},{"foto":"/tmp/a.png"}]' --azione=stir --testo=fave`
- Nel gioco intero: `{"chiama":["Principale/Mondo/CucinaMani","prova_gesto",["knead"]]}`.

## Numeri
Gesti: 2 600 – 24 000 triangoli (il massimo è `sprinkle`). Chiamate con l'interfaccia di prova: 16–22 (circa 8–10 sono i comandi 2D).

## Manca
Telefono vero e browser (WebGL2), vibrazione e suono ascoltati. Le mani non si vedono, di proposito.
