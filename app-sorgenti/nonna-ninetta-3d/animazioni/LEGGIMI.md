# Le animazioni della nonna: come si rifanno

Qui si scrivono a mano, in Python, i gesti di Nonna Ninetta: niente motion capture e niente clip comprate. Ogni
luogo in cui si ferma ha una scena sua, con gli oggetti che usa davvero (il secchio al pozzo, il cesto e la cicoria
all'orto, il mestolo al focolare, la spianatoia e la pasta sulla tavola). `fai.py` cuoce le scene in clip e le scrive
dentro `apps/nonna-ninetta/assets/models/nonna-ninetta.glb`, insieme agli oggetti di scena.

## Rifare tutto

Serve Python 3.13 con `bpy` 5.3 e `numpy` (nel cloud: `/home/claude/bvenv`). Dalla cartella `nonna-ninetta-3d`:

```sh
run.sh pozzo.py LAV M              # il pozzo e il secchio di rame (LAV/oggetti-pozzo.glb)
run.sh oggetti_scena.py LAV        # tutti gli oggetti di scena (LAV/oggetti-scena.glb)
python animazioni/fai.py --oggetti LAV/oggetti-scena.glb
python quantizza.py ../../apps/nonna-ninetta/assets/models/nonna-ninetta.glb   # sempre, dopo fai.py
```

`pesi_collo.py` (una volta sola, poi si segna nel file e non fa più niente) rifà i pesi della pelle del collo dentro
`nonna-ninetta.glb`: va rilanciato solo se il modello della nonna viene sostituito da uno nuovo di Meshy.

`fai.py` si può rilanciare quante volte si vuole: toglie ciò che aveva aggiunto la volta prima e lo rimette.
`--solo Pozzo,Orto` rifà solo quelle clip; `--prova` aggiunge la scena `Prova` (pose ferme per controllare gli assi,
non va nel gioco). Dopo, si passa `quantizza.py` (fai.py esporta tutto in virgola mobile: senza, il file pesa
0,6 MB in più) e si alza `?v=` in `apps/nonna-ninetta/index.html` e `redazione.html`.

## I file

| File | Che cosa fa |
|---|---|
| `nucleo.py` | Quaternioni `(x, y, z, w)` e vettori: `qasse`, `qbasi`, `qslerp`, `qmul`, `qrot`, `unita`. |
| `posa.py` | Lo scheletro Meshy (66 ossa, nomi Mixamo) in posa di riposo; `Stato` è una posa completa. |
| `gesti.py` | `Traccia` (un valore nel tempo con chiavi morbide), `TracciaMano` (dove sta la mano, come è girata, le dita), la cinematica inversa del braccio e `cuoci()`, che campiona una scena in chiavi. |
| `scena.py` | `Scena`: bacino, schiena, testa, sguardo, mani e piedi di una scena, più gli aiuti `lungo_i_fianchi(lato)` e `sul_grembiule(lato)`. `M(x, y, z)` porta metri del mondo nelle misure del modello (che è scalato a 0,95). |
| `pesi_collo.py` | I pesi della pelle del collo: il collo porta il collo, la testa comincia a metà collo. Prima la nuca seguiva la testa fin quasi alle spalle e, a capo chino, il collo pareva staccato. |
| `pesi_gonna.py` | I pesi della gonna e del grembiule, solo per Godot (la chiama `aggiungi_godot.py`): il rig li divideva a metà fra le gambe e da china il grembiule si apriva a lembi. Prova: `test_nonna_gonna.gd`. |
| `impacchetta.py` | Scrive clip e oggetti nel GLB (nodi `og_<luogo>`, con i loro dati negli `extras`). |
| `scene_pause.py` | Solo Godot: le sei piccole cose delle attese (`Pausa…`, 3-5 s), dalla posa di `Idle` alla posa di `Idle`, piedi fermi. Un braccio che va alla testa deve tornare per la stessa strada, sennò la torsione non si srotola e il polso resta girato di 150°. |
| `scene_base.py` | Ferma (`Idle`), mentre parla (`Parla`), i saluti (`SalutoD`, `SalutoS`, `SalutoT`), il cenno del capo (`Cenno`) e i giri a piccoli passi (`GiraS45`, `GiraS90`, `GiraS135`, `GiraD45`, `GiraD90`, `GiraD135`, `Gira180`). |
| `scene_pozzo.py` | Slega la corda, cala il secchio, lo riempie, quattro bracciate, versa nella conca, rilega. 20 s. |
| `scene_orto.py` | Si piega, torce e strappa un cespo di cicoria, lo scuote, lo lascia nel cesto, si asciuga la fronte. 13 s. |
| `scene_focolare.py` | Prende il mestolo, gira il sugo, si volta verso la stanza, soffia, assaggia, fa di sì, lo rimette. 15 s. |
| `scene_tavola.py` | Impasta sulla spianatoia (spinge, ripiega, gira la pasta), sparge una presa di farina, si pulisce le mani. 14 s. |
| `scene_belvedere.py` | Fa ombra agli occhi, scorre l'orizzonte, mani sulle reni, si stira la schiena. 14 s. |
| `scene_sala.py` | Al posto apparecchiato (la sedia scostata, D-57) raddrizza la tovaglietta, il piatto, le posate e il bicchiere. 12 s. |
| `scene_forno.py` | Apre il chiusino del forno e lo tiene al fianco, sente il caldo col palmo, guarda il pane, richiude (D-58). 12 s. |
| `scene_taglia.py` | Al tagliere (postazione `tagliere`, D-59) affetta una zucchina con le dita ad artiglio, mette le fette nella ciotola. 12 s. |
| `scene_cantina.py` | Prende la brocca dal coperchio della botte, si china, la tiene sotto la cannella e apre la chiave, richiude, annusa il vino, la rimette (D-60). 14 s. |
| `prese.py` | `Oggetto`: un oggetto preso, portato e lasciato da una mano (la posa dell'oggetto segue il palmo vero); `mano_porta()`: dove va la mano quando l'oggetto deve stare in un punto. |
| `tocchi.py` | `Luogo`: legge la postazione `ST_<luogo>` e i punti `TOCCO_<luogo>_<punto>` di `sorgenti/interni-arredi.glb` (li scrive `../tocchi_arredi.py`) nelle misure della scena. |
| `controlla.py` | `python controlla.py Cantina`: quanto manca alla mano per arrivare dove la scena la vuole, e per ogni presa se il palmo è sull'oggetto quando lo prende, lo tiene e lo lascia. Deve finire con «tutto a posto». |
| `fluidita.py` | `python fluidita.py Pozzo Orto`: rifà ogni clip come la legge il gioco (chiavi diradate, lineari, 60 al secondo) e conta per palmi, viso e petto le «frenate» (la mano rallenta quasi a zero e riparte nella stessa direzione) e le accelerazioni brusche. Se una scena ne ha, il gesto scatta anche se le chiavi sono giuste. |
| `fermezza.py` | `python fermezza.py [--json uscita.json] Pozzo`: misura la clip come la vede il gioco (60 al secondo, chiavi diradate) nel mondo: quanto va il bacino avanti e indietro, quanto scivolano i piedi, quanto si china il petto, la velocità della testa nel mondo e rispetto al petto (secondi oltre 60°/s), i salti dello sguardo fra un bersaglio e l'altro, e quanto le mani mancano i loro bersagli. Il GLB va aperto (non compresso). Pozzo del 12/12: bacino 0,9 cm (era 3,3 e 40 cm di strada), testa al massimo 45°/s (era 382), china 23,5° solo quando afferra il secchio. |

## Le regole che contano

- **Al lavoro la testa non frusta** (Davide, 12/12: al pozzo «non deve fare la frusta con la testa»). Una scena può
  dire `sguardo_vmax = 40.0` (gradi al secondo): `cuoci` in `gesti.py` fa inseguire i bersagli dello sguardo da una
  molla smorzata (`_sguardo_molla`) che lavora sugli angoli visti dagli occhi veri, fotogramma per fotogramma, e non
  supera quella velocità. Sugli angoli e non sulle direzioni perché guardando in basso (la conca, a -60°) un piccolo
  spostamento del punto è un grande giro della testa. Al pozzo il bacino resta in una posa di lavoro (`LAVORO`) e lo
  sguardo verso chi gioca è spento per tutto il gesto (`testa=[[0, 20]]` in `dati()`).
- **Il braccio è corto.** Dalla spalla al centro del palmo ci sono circa 0,515 m (misure del modello). Una mano messa
  più lontano resta tesa e il palmo non arriva: prima di dire che un gesto è fatto si controlla, per ogni
  fotogramma, la distanza fra dove la scena vuole la mano e dove è finita (deve stare sotto 1 cm quando tocca
  qualcosa).
- **Le misure dei luoghi si prendono dai modelli veri**, non a occhio: il pozzo da `misure_pozzo.py` (lo usa anche
  `pozzo.py`), la cucina da `interni.glb`, cercando gli oggetti per nome o per materiale (`WoodenTable_01`,
  `pentola_fuoco`, `pot_enamel_01`). Le scene scrivono in testa le misure che usano: se la cucina cambia, si
  ricontrollano lì.
- **Un oggetto che lei tiene in mano si muove con la stessa clip delle ossa**: gli oggetti di un luogo stanno in un
  gruppo `og_<luogo>` del modello e il gioco li porta nel loro luogo (`ANCORE` in `mondo.js`). Quando la clip si
  spegne tornano al loro posto da soli.
- **Ogni scena ha un `dati()`** che finisce negli `extras` del gruppo `og_<luogo>` e il gioco legge come
  `ANCORE[luogo].userData`:

  | Chiave | Che cosa dice al gioco |
  |---|---|
  | `libera` | Gli intervalli (secondi della clip) in cui non tiene niente: lì, se la si tocca, lascia il lavoro, si volta e saluta con la mano (`SalutoT`). Fuori, fa un cenno col capo da sopra la spalla (`Cenno`). |
  | `testa` | Gli intervalli in cui la testa la muove la scena (la mano alla fronte, il mestolo alla bocca): lo sguardo verso chi gioca si spegne. |
  | `mira` | Il punto che guarda la camera durante il gesto, perché mani e viso restino sopra il pannello delle ricette. Può essere una lista di punti con il loro tempo, `[[t, x, y, z], …]`: in cantina scende quando lei si accovaccia e risale quando annusa la brocca. |
  | `vicino` | Di quanto il gioco avvicina la postazione al mobile (focolare 0,44 m, tavola 0,16 m, forno e cantina 0,15 m). |
  | `lato` | Di quanto la sposta di lato, verso la sua sinistra (il tagliere: −0,52 m, cioè a destra della tavola). |
  | `piove` | Tavola: quando cade la farina dalle dita (il gioco ci fa cadere i granelli). |
  | `corda` | Pozzo: ruota, gancio e capi della corda, che il gioco tende fotogramma per fotogramma. |

- **I giri a piccoli passi non girano il corpo.** Le clip `Gira…` muovono i piedi (un passo ogni 45° circa) e tengono
  il corpo dritto: la direzione la porta il gioco, con lo stesso profilo (`profilo_giro` in `scene_base.py` e
  `profiloGiro` in `mondo.js`, smootherstep fra il 6 % e il 94 % della clip). Se si cambia l'uno si cambia l'altro.
  Le usano il cammino (si volta da ferma, angoli stretti) e il saluto intero (`preparaVolta` in `mondo.js`).
- **La camminata di Meshy è ricucita una volta sola** (`cuci_anello` in `impacchetta.py`, chiamata da `fai.py`): nel
  modello l'ultima chiave non era uguale alla prima e a ogni passo le mani scattavano di 7 cm. Le gambe si correggono
  solo mentre il piede è in aria (tempi misurati in `fai.py`, `volo`), il resto su tutto il passo. Il GLB porta il
  segno `asset.extras.camminata_cucita`: per rifarla, riprendere il GLB da git e rilanciare `fai.py`. Se la
  camminata cambia, rimisurare la velocità naturale (`velocitaNaturaleMps` del banco di prova) e scriverla in
  `CAMM.vNat` di `mondo.js`.
- **La mano non si rigira** (D-56): fra due chiavi `TracciaMano` ruota il palmo come un pezzo solo (slerp delle due
  pose, `gesti.py`). Se la mano deve passare dal davanti al dietro (ginocchio → reni, fronte → reni) metterci una chiave
  di mezzo: `sul_fianco(lato)` di `scena.py` o una posa accanto alla spalla, come in `scene_orto.py` e
  `scene_belvedere.py`; altrimenti l'avambraccio gira di 180° in un fotogramma. Controllo: nessun osso del braccio
  oltre ~30° in un fotogramma e la mano che non salta più di 2 cm (misurare a 240 Hz: a 30 Hz il salto non si vede).
- **La torsione dell'avambraccio non riparte dall'altra parte** (23/12): `braccio()` la spartisce fra braccio e
  avambraccio, e passando da +180° a −180° tutto il braccio si rivoltava per un fotogramma (tavola e orecchiette).
  `cuoci` la rende continua lungo la clip (`srotola` in `gesti.py`). La «Sala» del GLB three.js ha ancora il difetto:
  `aggiungi_godot.py` la ricuoce per la sola versione Godot (`RIFATTE`). Di una scena rifatta si riscrivono solo gli
  oggetti che la clip muove: uno fermo da spostare va anche in `FERMI`, sennò resta dov'era nel GLB di partenza.
- **Le prese si misurano, non si guardano.** Un oggetto che lei prende (`Oggetto.prendi` di `prese.py`) segue il palmo
  vero dal momento della presa a quello in cui lo lascia; `controlla.py <Scena>` misura che nel momento della presa il
  palmo sia sull'oggetto (sotto 1 cm e qualche grado) e che mentre lo tiene non giri rispetto a lui. Le posizioni dei
  mobili si prendono dai punti `TOCCO_…` (`tocchi.py`), misurati sulle maglie vere: la botte della cantina è larga
  74 cm, non 1,03 m come dice il suo ingombro in diagonale.
- **Dove il braccio non arriva, si piega il corpo, non si allunga la mano.** Sotto la cannella (55 cm da terra) chinata
  in due le spalle non scendevano sotto i 90 cm e la mano restava 15 cm sopra l'ansa; chinata di più arrivava, ma la
  testa entrava nell'orlo della botte. La nonna si accovaccia (`CHINATA` in `scene_cantina.py`): si controllano la
  portata, la testa contro la botte e le ginocchia contro la brocca in ogni fotogramma.
  (23/12: piegata fino in fondo era una palla dietro la botte: se il corpo deve piegarsi così tanto, si alza il mobile —
  la cannella ora sta a 70 cm, con `scene_cantina.py`.)
- **Un oggetto che compare solo a un certo punto** (la cicoria strappata) sta a scala quasi zero prima di quel
  punto: con una chiave «salto» la scala passa a 1 nello stesso fotogramma in cui la mano lo prende.
- **Le chiavi non frenano** (12/12, Davide: al pozzo «sembra epilettica»). Le chiavi morbide (`"io"`, il modo di
  sempre) passano per il punto con la velocità giusta, come le curve automatiche di Blender (tangenti di
  Fritsch-Butland in `_pendenza`, `gesti.py`): la mano si ferma su una chiave solo dove torna indietro, resta ferma o
  è il primo o l'ultimo istante della clip. Prima ogni chiave era un fermo, e al pozzo, con chiavi a 0,1-0,5 s, le
  mani andavano a strattoni. Per un fermo voluto basta un altro modo (`"i"`, `"o"`, `"l"`, `"io2"`) sulla chiave
  prima o dopo.
- **Ogni osso si dirada con la sua tolleranza** (`tolleranze()` in `impacchetta.py`, usata da `fai.py`): un osso con
  un braccio di leva lungo (il bacino porta tutto il corpo) tiene le chiavi a 0,03°, le dita a mezzo grado, in modo
  che nessuna punta si sposti più di mezzo millimetro. Con 0,2° per tutti, gli errori del bacino, della schiena e
  della spalla si sommavano alla mano in un tremolio di qualche centimetro, visibile nei gesti lenti. Le clip
  pesano un po' di più (+80 KB in tutto).
- **La corda del pozzo passa fra le mani, non salta** (`corda_fra_le_mani` in `scene_pozzo.py`): i due punti di presa
  stanno sulla linea della corda e si spostano sulla mano solo quanto la mano stringe, con un passaggio morbido
  quando le mani si incrociano. Prima, a ogni cambio di mano, la corda saltava fino a 20 cm in un fotogramma.
- **Collo e testa si spartiscono lo sguardo** (`COLLO_TESTA` in `posa.py`: 60 % il collo, 40 % la testa; il gioco fa
  lo stesso in `sguardoTick`). Il capo si alza al più di 28° e si china al più di 45° rispetto al petto (`BECC_SU`,
  `BECC_GIU`): il resto lo fa la schiena. Niente sguardi che vanno su e giù a ogni bracciata: mentre lavora guarda la
  cosa che sta facendo (al pozzo, il secchio che sale).
- **Col busto chino lo sguardo verso chi gioca si spegne**: ogni scena segna in `testa` gli intervalli in cui lavora
  china; lì, se la si tocca, il cenno resta breve (poco giro, quasi niente su e giù).

## Come si guarda il risultato

Con l'anteprima locale (`strumenti/anteprima-locale.sh`) e Playwright, aprendo il gioco con `?prova=1`:
`window.__mondo.clip('Pozzo', 8.5)` ferma la nonna su un istante, `vista([camera], [bersaglio])` mette la camera,
`vista(null)` la rende al gioco, `salta('orto')` la porta in un luogo. Si guardano sempre anche le foto con la camera
vera del gioco e il pannello delle ricette aperto, a misura di telefono (375 × 812): metà schermo è pannello.
