# Casa, Mappa, Impostazioni

| File | Che cosa |
|---|---|
| `casa.gd` | saluto, data e stagione, festa, riprendi la cucina, «cosa preparo», luoghi, ricette di stagione |
| `mappa.gd` | due fogli: «La masseria» (stato della nonna, pianta fuori e in casa) e «Il Salento» (`mappa/salento`) |
| `mappa_pianta.gd` | la pianta: un tasto per luogo dov'è davvero, il segno della nonna; `_disegna_*` per i colori |
| `mappa_dati.gd` | scritto da `mappa_cuoci.gd`: edifici, muretti, scogli, piante e mobili presi dai modelli |
| `carta_salento.gd` | lo schema disegnato a mano (approssimato, e lo dice) |
| `impostazioni.gd` | grandezza del testo, quattro canali, grafica, movimento, tasti, crediti, gioco di prima |

Se cambiano edifici, muri, scogliera, posti delle piante o mobili:
`xvfb-run -a godot --path . --rendering-driver opengl3 -s res://ui/viste/mappa_cuoci.gd` (con `--headless` le piante escono a zero).

Prove: `strumenti/unita.sh test_casa_mappa`.

Manca: prova nel browser e su telefono vero (provato nativo, con grafica software, a 320, 390, 844×390 e 1280×800).
