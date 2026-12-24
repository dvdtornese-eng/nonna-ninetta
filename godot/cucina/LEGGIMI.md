# Cucina a mani («Lo faccio io»)

`cucina.tscn` (la carica `nucleo/principale.gd`), classe `CucinaMani`, gruppo `cucina_mani`.

- `CucinaMani.si_puo(passo)` · `comincia(passo, finito)` · `lascia()` · `CucinaMani.attiva`.
  `finito` si chiama senza argomenti, una volta, sia a gesto compiuto sia lasciato.
- Niente punti, tempo o errori. «Fai tu, nonna» o Esc per lasciare. Da tastiera: spazio o una freccia tenuti giù.
- Gesti (`gesti/`, base `gesto.gd`): `knead` impasta (`rigira` se nella teglia c'è la carne), `cut` taglia, `stir` mescola,
  `pour` `water` `sprinkle` versa, `roll` stendi (coi tagli se dice «a strisce»), `shape` forma, `stampini` (pasticciotti)
  o `cucchiaio` (pittule nell'olio), `plate` impiatta, `oven` forno, `fry` friggi, `pick` monda, `taste` assaggia.
  `wait` non ha gesto. La scelta è in `CucinaMani.quale`. Il dito arriva come punti sul piano: la tastiera usa `guida(t)`.
- Il gesto segue le parole del passo, non solo l'azione: «tuffali», «lessa», «butta la pasta» → `lessa` (si calano
  nell'acqua che bolle e si tirano su; nel brodo si schiuma; l'ammollo e l'acqua fredda restano da versare); «scalda
  l'olio» e basta → `riscalda` (si sventola il fuoco); un passo che comincia con «taglia» → `taglia`. Formati di
  `forma` (`quale_forma`): sagne, gnocchi (forchetta o grattugia), orecchiette, cappelletti, taralli, salame, palline;
  le maglie sono in `forma_forme.gd`. Dove nessun gesto racconta il passo (`SENZA_GESTO`: tappi, spago, setaccio) non
  c'è il tasto. Un passo nuovo che sbaglia gesto: un caso in `prove/unita/test_cucina_gesti_passo.gd`.
- Il cibo (`cibo.gd`): riconosce le parole (da inizio parola) nel passo, poi nel titolo, poi negli ingredienti della
  ricetta (`GestoMani.cibo`), e ne fa le forme: legumi, ortaggi, carne, paste, pittule, pasticciotti, frisa… Nel tegame,
  nella terrina, in teglia, nell'olio e nel piatto ci va quello della ricetta; i colori del sugo in `mescola.COLORI`, i piatti in `portata.PIATTI`. Se una parola manca, forma generica.
- Tagliare: che cosa sta sul tagliere lo decide `taglio_scelta.gd` (vince il cibo che segue il verbo del taglio; se il
  passo non lo nomina, titolo e ingredienti); le forme sono in `taglio_forme.gd` (corpi, strati, funghi e carciofi,
  mucchi che diventano trito, ricci). Una parola nuova si aggiunge in `PAROLE` con la sua riga in `COSE`, e un caso in
  `prove/unita/test_cucina_taglio.gd`.
- Le mani sono le sue (`mani_nonna.gd`): ritagliate dal modello della nonna (mani, avambracci, risvolto della manica),
  cinque pose, una maglia ferma per posa e per lato, preparate in ozio da `scalda`. Nei gesti: `porta_mano` (un punto della
  mano va in un posto) e `impugna` (un manico). L'avambraccio deve uscire **di lato o in basso**: puntato verso la camera
  riempie lo schermo (con la vista dall'alto `china` piccola e `giro` grande). Gesto nuovo = foto in piedi e sdraiato.
- Cose che hanno un loro disegno: la fontana coi liquidi dell'impasto (`gesti/fontana.gd`), l'olio che frigge
  (`olio.gdshader`), l'acqua versata (`acqua.gdshader`), il fuoco basso sotto le pentole nella cucina vera
  (`fuoco_sotto.gd`, `fiamma_bassa.gdshader`: le lingue alte del focolare si spengono per la durata del gesto).
  Uno shader nuovo va in `scalda.SHADER`.
- Niente pezzi clonati: `Cibo.misura/tinta/caso` danno a ognuno misura e colore suoi (sempre uguali fra una prova e
  l'altra), `Cibo.maglia(nome, variante)` un'altra foglia.
- La scritta sta su una targhetta (stile `Fumetto` del tema) insieme al filo di quanto manca; la riga dello Spazio
  c'è solo col mouse. Frasi brevi (una riga, due al massimo sul telefono).
- Telefono sdraiato (basso e largo): targhetta a sinistra, tasto a destra (`di_lato`), in mezzo solo il lavoro.
- La camera sta in asse col tavolo e col camino (`FRONTE`): di sbieco il piano e i muri venivano storti. Il lavoro
  riempie circa 60–85% della larghezza (`raggio` di ogni gesto). Attorno i bordi si scuriscono (`_penombra`, strato -1)
  e solo al tavolo c'è una lucetta calda senza ombre.
- Il «succo» (niente col movimento ridotto): rimbalzo degli oggetti all'ingresso; `sbuffo()` (farina, gocce, stelle) e
  `pezzo_fatto()` nella base `gesto.gd`; stelline, colpetto alla targhetta e vibrazione a ogni quarto; alla fine due
  scoppi di faville e la vista che fa un passo indietro.
- La mano che fa vedere (`ombra_dito.gd`, triangoli messi insieme: cerchio per cerchio erano 100 disegni): un dito che percorre la strada tratteggiata (freccia sola se
  `sola_andata`, due se avanti e indietro, in tondo) finché non si tocca; torna dopo 6 s fermi. Strada corta = onde di
  «premi qui»; `tieni_fermo` = cerchio che si riempie; spargendo cadono i granelli. `accenno(t)` non cambia niente.
- Quanto manca: un filo che si riempie (`anello.gd`, nella targhetta), non un cerchio (sembrava un tasto spento).
- Senza trascinare: dito o mouse fermo (entro 18 punti, anche se trema) per 0,6 s = come tenere spazio; un tocco = 0,7 s
  di movimento. Se il dito poi si muove, torna a chi gioca.
- Riuscita: la nonna dice una riga fissa, suono `bravo`, faville dorate, spunta nel cerchio. Niente punti.
- Durante il gesto la nonna non si vede (da vicino restavano un corpo tagliato e il braccio dentro il tavolo), ma si
  vedono le sue mani al lavoro: torna appena finito. Si tolgono anche i suoi oggetti (`nascondi_oggetti`) e quelli della
  casa: niente doppioni.
- Quantità: ogni gesto chiede circa 2–3 m di dito (i versamenti 9 s di tasto): 10–15 secondi di movimento normale.
- Il forno si fa sulla soglia della bocca vera (`TOCCO_forno_bocca`); per il chiusino la vista si allarga a destra.
- L'acqua dei passi «al pozzo» (ammollo, frisa, lievito) si fa lì, su un banchetto (`AL_POZZO`), non in cucina.
- Col mouse le istruzioni dicono «mouse» e sotto c'è la riga dello Spazio (`CucinaMani.parole`).
- Il tasto sta sopra la lineetta del foglio e la barra di casa (`margine_sotto`); col pannello riaperto resta solo il suo.
- Pannello riaperto, telefono girato o gesto che cambia `centro`/`raggio`: l'inquadratura si rifà sulla parte libera.
- Se la casa c'è: la nonna va al posto (`ManiCasa.POSTI`), guarda le mani, camera `mani()`. Se non c'è: banco di ripiego a y = −400.
- Il pannello va a `linea` durante il gesto e torna com'era.

## Senza scatti al primo gesto
- `scalda.gd` (figlio di `CucinaMani`) prepara in ozio, al più 4 ms a fotogramma, gli script dei gesti, le grane di
  `Forme.GRANE`, il piatto, le maglie dei cibi e le fette della ricetta aperta: un cibo o una grana nuovi passano di lì.

## Fine ricetta e «Fammi vedere»
- `piatto_finale.gd` (usato da `ui/viste/fine.gd`): il piatto in 3D in un `SubViewport`, con `portata.gd` (lo stesso di
  «impiatta»): maiolica o coccio, cibo, condimento, vapore. Appena finita: faville e il piatto che si presenta per 6 s,
  poi si ferma (`UPDATE_ONCE`). Chiama `Gioco.nonna.festeggia()` se c'è. Angoli tondi e ombra li fa `tavola.gdshader`
  (un riquadro che ritaglia costa un buffer in più).
- «Fammi vedere» (`ui/viste/cucina.gd`): rifà il gesto, chiama `Gioco.nonna.sprona()` se c'è e fa lo sbuffo di farina.

## Suoni usati (`Suoni.effetto` / `continuo`)
`impasto coltello mattarello orecchietta spolvera piatto bravo soffia posa tonfo bicchiere versa_fine pala forno_apre forno_chiude`,
continui `mestolo versa friggere`; via `Eventi.gesto`: `farina mescola posa`. Il baccello che si apre è qui:
`suoni/baccello_*.ogg` (sintesi nostra, CC0, `python3 cucina/suoni/genera.py`).

## Come si prova
- `strumenti/unita.sh test_cucina` (finiscono, si lasciano, da tastiera; con ogni passo delle ricette di `prove/dati`).
- `cucina/foto.sh 390x844 '[{"chiama":["ProvaCucina","tasto",[true]]},{"aspetta":2},{"foto":"/tmp/a.png"}]' --azione=stir --testo=fave`
- Nel gioco intero: `{"chiama":["Principale/Mondo/CucinaMani","prova_gesto",["knead"]]}`.
- Giocati con un dito vero e fotografati (`prova_dito.gd`):
  `{"chiama":["Principale/Mondo/CucinaMani","prova_dito",["/tmp/g",["cut","roll:gira","stir:fermo","knead:tocchi"]]]}` e poi
  `{"aspetta":900}` (il 3D si disegna solo per le foto, sennò qui non finisce più). `"frisa#3"` al posto dell'azione
  gioca il passo vero (contando da zero) di quella ricetta. Sono circa 5 s a gesto, versamenti compresi.

## Numeri
Nel gioco vero, telefono in piedi, col suggerimento a schermo, su otto passi veri (mani comprese): 27 – 50 chiamate in
tutto (interfaccia compresa) e 46 000 – 70 000 triangoli; il tetto della qualità leggera è 110 e 200 000.

## Trappole già viste
- Nelle prove lente la camera impiega parecchi fotogrammi ad arrivare: prima di fotografare o toccare un punto preciso
  usare `{"fotogrammi":22}`, non pochi secondi.
- Molte maglie uguali o ferme vanno unite (vedi `taglia._unisci`).

## Manca
Telefono vero e browser (WebGL2), vibrazione e suono ascoltati.
Di altri reparti: accanto alla spianatoia l'avambraccio della nonna finisce dentro il tavolo (la mano non si vede).
