# Animali

`animali.tscn` (caricata da `nucleo/principale.gd`): asino, cane, due gatti (nero sul muretto, rosso in casa), galline,
gallo, pulcini; in aria rondini, gabbiani, farfalle e lucciole (`volanti.gd`, un disegno per specie, moto negli shader).

- `bestia.gd` stati e spostamenti · `recinto.gd` zone e percorsi (AStarGrid2D) · `quadrupede.gd` + `ricette.gd`
  camminata procedurale con i piedi piantati · `pennuto.gd` usa le clip dei modelli · `modello.gd` ripara e alleggerisce le maglie.
- `modelli/asino.glb`, `gatto.glb` sono nostri (quelli di prima: ossa rotte l'uno, informe l'altro). Si rifanno con
  `python3 -I godot/animali/strumenti/modella.py godot/animali/modelli`.
- `griglia.gd` è generata dagli ostacoli (muri, case, pozzo, Ape, bici, mare): se si spostano,
  `godot --headless --path . -s res://animali/strumenti/ostacoli.gd`.
- `tocca(pos_schermo) -> bool`: l'animale sotto il dito reagisce ed emette `Eventi.gesto(specie, posizione)`.
- Ombre vere solo ad asino, cane e gallo (in `leggera` nessuna): gli altri hanno una macchia ai piedi.

Prove: `strumenti/unita.sh test_vita`; foto sul banco di prova `animali/prova.sh 640x400 '[…]'` (terreno grezzo).
