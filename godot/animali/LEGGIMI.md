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
- Reazioni alla nonna: il cane le va dietro (di lato, mai davanti ai piedi); se si ferma le galline accorrono (anche al
  gesto `semina`), il gatto va a strusciarsi, l'asino le va incontro. Se lei riparte, il gatto lascia perdere.
- Scansarsi: quando la nonna cammina le bestie si spostano solo di lato rispetto al suo passo (`Bestia.scansata`),
  mai avanti: spinte in fuori da lei finivano trascinate per metri. Il gatto rosso scansa dentro `Gatto.FUGA_CASA`,
  fuori dallo sgabello; quello nero sta sul muretto, fuori portata. Misura: `prove/unita/test_vita_scansa.gd`.
  Dall'altra parte della sua strada si passa solo se si fa in tempo o se le si è dritti davanti, e mai contro un muro.
- Chi è seduto o sdraiato non scivola mai: si alza quando lei sta per arrivargli addosso (`Bestia.PREAVVISO`), si
  muove solo in piedi (`ritta()`) e al passo suo (`vel_scanso`). I posti dove un animale dorme stanno fuori dalle sue
  corsie: nel giro lungo il gatto rosso veniva trascinato sul fianco perché dormiva sulla strada del focolare.
  Misura: `prove/unita/test_vita_strada.gd`.
- A riposo (`sdraiato`, `seduto`, `raccolto`, `curva`) ogni specie mette le zampe nei posti scritti in `ricette.gd`:
  il gatto a pagnotta o a ciambella, il cane a sfinge o seduto. Il piede dietro sta sempre davanti al garretto.
  Misura sulla maglia vestita: `prove/unita/test_vita_riposo.gd`.
- Di notte galline, gallo e pulcini stanno al riparo, seduti e col collo rientrato (`Pennuto.COLLO`, `SI_ABBASSA`):
  non accorrono alla nonna né al becchime; se la sera scende mentre lei è in casa, uscendo li trova già a dormire.
  Sotto la chioccia i pulcini non si scansano fra loro. Misura: `prove/unita/test_vita_notte.gd`.
- L'asino vive al belvedere (`Asino.CASA`), accanto alla panca che guarda il mare: si vede con la panca e la barchetta,
  lontano dal posto della nonna e dai percorsi (`prove/unita/test_vita_asino.gd`).
- I gatti passeggiano fra `Gatto.posti` (cima del muretto, pavimento fino al focolare): punti scritti in `animali.gd`.
- Tocco: chi è toccato resta fermo `Bestia.DURATA_TOCCO` (6,5 s) e fa la sua scena (`_scena` in ogni bestia); intanto
  `animali.toccato` dice quale (per la camera), poi torna null. La scena comincia sempre con uno scatto che si vede da
  lontano, entro 0,3 s, anche di notte (salto con `Bestia.balzo` e `Quadrupede.alzata`, testa su, giro del pulcino);
  poi il cane dà la zampa e abbaia, il gatto si inarca, si stira e si lava, l'asino raglia e si scrolla, la gallina
  arruffa le piume, il gallo canta. Misura in cm: `prove/unita/test_vita_tocco.gd`.
- L'asino che bruca arriva a terra col collo teso in avanti, quasi tutto piegato dalle spalle (`collo_pesi` nella
  ricetta: a parti uguali si arrotolava), e le gambe davanti dritte. Le ha «elastiche» (`elastiche`, `giu_max`): sul
  prato in pendenza stava accovacciato. Misura: `prove/unita/test_vita_pose.gd`.
- Mai statue (`vezzi.gd`): chi sta fermo annusa, si gratta, si lecca, si stiracchia, si scrolla, guarda in giro; il
  gatto si lava davvero (`lecca`: la zampa al muso). Ogni bestia ha il suo elenco (`SEDUTO`, `TOELETTA`…) e il suo
  orologio, così non vanno a tempo. Un vezzo si sovrappone alla posa voluta (`Quadrupede.vezzo`, `scosse`). Quanto
  stanno fermi di giorno lo misura `prove/unita/test_vita_ozio.gd`.
- La coda non scende sotto il pavimento (`coda_min`): seduti, la punta pareva staccata. Il cane ha l'osso del piede
  davanti (`FrontPaw`), resta piatto al suolo e si piega in volo; di notte va a dormire alla cuccia (`Cane.CUCCIA`),
  sennò steso in mezzo all'aia non lasciava passare le galline verso il riparo.
- Lucciole (notti d'estate): 48, 28 in `leggera`, lontane dall'aia (orto, ulivi, costa).
- `griglia.gd` è generata dagli ostacoli (muri, case, pozzo, piante grosse, arredi di `mondo/terra/arredi.gd`, Ape,
  bici, mare): se si spostano, `godot --headless --path . -s res://animali/strumenti/ostacoli.gd`. La conca del
  belvedere sta sotto lo zero ma è terra: mare è solo sotto `Costa.SOTTO`.
- `tocca(pos_schermo) -> bool`: l'animale sotto il dito reagisce ed emette `Eventi.gesto(specie, posizione)`. Il
  bersaglio è la sagoma a schermo (testa, groppa, pancia, zampe), non solo un cerchio sulla pancia. Foto con un clic
  vero del mouse nel gioco: `{"mostra":"res://animali/strumenti/prova_tocco.tscn"}`, poi `mira` e `clic`.
- Ombre vere solo ad asino, cane e gallo (in `leggera` nessuna): gli altri hanno una macchia ai piedi. Il gatto di casa
  ha l'ombra di contatto di `casa/ombra.gd`, che gli mette `animali.gd` (la casa non lo trova fra i suoi nodi).

Manca: un muso che si apre (i modelli non hanno la mandibola), ali che sbattono (la gallina non ha ossa d'ala).

Prove: `strumenti/unita.sh test_vita` e `test_animali` (un disegno, occhi, zampe intere, triangoli); foto sul
banco di prova `animali/prova.sh 640x400 '[…]'` (terreno grezzo), con `{"chiama":["ProvaAnimali","inquadra",["cane",1.9,0.55,0.5]]}`,
`tocca_bestia`, `avanti`, `metti_nonna`.
