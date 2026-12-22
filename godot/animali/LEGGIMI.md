# Animali

`animali.tscn` (caricata da `nucleo/principale.gd`): asino, cane, due gatti (nero sul muretto, rosso in casa), galline,
gallo, pulcini; in aria rondini, gabbiani, farfalle e lucciole (`volanti.gd`, un disegno per specie, moto negli shader).

- `bestia.gd` stati, spostamenti, tocco · `recinto.gd` zone e percorsi (AStarGrid2D) · `pennuto.gd` usa le clip dei modelli ·
  `modello.gd` carica le maglie (piena o `-leggera`) e dà il manto alle galline.
- Zampe: `andatura.gd` (piedi piantati nel mondo, regolati sulla velocità di ogni piede: vale anche in curva e a spinte),
  usata da `quadrupede.gd` + `ricette.gd` e da `zampette.gd` (gambe di gallina e gallo sopra la clip, che scivolava di
  5-15 cm). Il pulcino tiene la sua clip. Misura: ≤ 3 cm in `prove/unita/test_vita_moto.gd`.
- Le maglie di `modelli/` sono tutte nostre e si rifanno con `python3 -I godot/animali/strumenti/modella.py
  godot/animali/modelli [specie…]` (solo numpy): `forme.py` attrezzi, `quadrupedi.py` asino, gatto, cane,
  `pennuti.py` gallina, gallo, pulcino (scheletri e clip in `strumenti/sorgenti/`). Dopo, si reimporta.
- Una superficie per animale. L'alfa del colore dei vertici dice che cosa è (1 pelo, 0,67 piume, 0,33 pelle nuda,
  0 occhio); UV e UV2 sono la posizione di riposo, così le venature non nuotano. Shader: `pelo.gdshader`,
  `gatto.gdshader`, in comune `mantello.gdshaderinc` (pelo, occhio con pupilla e riflesso).
- Ritratti da vicino in un quarto di minuto: `SCENA=res://animali/strumenti/prova_ritratti.tscn animali/prova.sh
  480x480 '[]' --cartella=/tmp/ritratti [--quali=cane,gallo] [--viste=muso] [--qualita=leggera]`.
- Niente compenetrazioni: corpi a capsula (`ingombro.gd`), le bestie si fanno largo a vicenda e dalla nonna. I raggi dei
  recinti gonfiano i muri solo da 25 cm (una casella) in su: non metterli più piccoli.
- Reazioni alla nonna: il cane le va dietro; se si ferma le galline accorrono (anche al gesto `semina`), il gatto va a
  strusciarsi, l'asino le va incontro.
- I gatti passeggiano fra `Gatto.posti` (cima del muretto, pavimento fino al focolare): punti scritti in `animali.gd`.
- Tocco: chi è toccato resta fermo `Bestia.DURATA_TOCCO` (6,5 s) e fa la sua scena (`_scena` in ogni bestia); intanto
  `animali.toccato` dice quale (per la camera), poi torna null. Il cane si siede, dà la zampa, piega la testa, abbaia; il
  gatto si stira, chiude piano gli occhi, si passa la zampa; l'asino raglia, si scrolla, fa sì e batte lo zoccolo; la
  gallina arruffa le piume, saltella, guarda di lato; il gallo canta.
- L'asino che bruca arriva a terra con la voce `allunga` del quadrupede (collo disteso), gambe davanti piegate.
- Lucciole (notti d'estate): 48, 28 in `leggera`, lontane dall'aia (orto, ulivi, costa).
- `griglia.gd` è generata dagli ostacoli (muri, case, pozzo, piante grosse, Ape, bici, mare): se si spostano,
  `godot --headless --path . -s res://animali/strumenti/ostacoli.gd`.
- `tocca(pos_schermo) -> bool`: l'animale sotto il dito reagisce ed emette `Eventi.gesto(specie, posizione)`.
- Ombre vere solo ad asino, cane e gallo (in `leggera` nessuna): gli altri hanno una macchia ai piedi.

Manca: un muso che si apre (i modelli non hanno la mandibola), ali che sbattono (la gallina non ha ossa d'ala).

Prove: `strumenti/unita.sh test_vita` e `test_animali_aspetto` (un disegno, occhi, zampe intere, triangoli); foto sul
banco di prova `animali/prova.sh 640x400 '[…]'` (terreno grezzo), con `{"chiama":["ProvaAnimali","inquadra",["cane",1.9,0.55,0.5]]}`,
`tocca_bestia`, `avanti`, `metti_nonna`.
