# Nonna e camera

Entrate: `nonna/nonna.tscn` (`Gioco.nonna`) e `camera/camera.tscn` (`Gioco.camera`).

| File | Compito |
|---|---|
| `nonna.gd` | ordine del fotogramma e ciò che usano gli altri reparti |
| `luoghi.gd` `percorso.gd` `cammino.gd` | grafo dei luoghi, strada a curve, esecuzione (porta col `velo.gd`) |
| `animazioni.gd` `gesti.gd` `saluto.gd` | miscelatore delle clip, lavoro di ogni luogo, saluti (anche camminando) |
| `viso.gd` `viso.gdshader` `viso_*.png` | occhi che guardano, palpebre, bocca a tre forme, sorriso e sopracciglia disegnati sul viso (immagini da `mappa_viso.gd`) |
| `sguardo.gd` `piedi.gd` `oggetti.gd` | collo e testa, piedi a terra, oggetti `og_*` |
| `feste.gd` | «festeggia» e «sprona», chiamati dalla cucina; batte le mani a passo fatto con le mani |
| `richiamo.gd` | toccata (o al timer) al lavoro: alza la mano che non tiene niente, l'altra resta sull'attrezzo |
| `accanto.gd` | dove si mette mentre chi gioca cucina con le mani: fuori dal piano e dall'inquadratura |
| `fune.gd` | fune del pozzo: canapa ritorta disegnata, tesa col secchio appeso, molle quando lo versa |
| `pioggia.gd` `fazzoletto.gd` | sotto la pioggia: fazzoletto in testa (maglia tagliata sulla sua testa), al coperto, frasi adatte |
| `respiro.gd` | petto e spalle che si muovono piano (fermo col movimento ridotto) |
| `pause.gd` | le piccole cose nelle attese (grembiule, capelli, reni, fianco, mento, annusa): mai due volte di fila la stessa |
| `piatto.gd` | fine ricetta: porta il piatto, lo posa in sala (o lo porge al belvedere) |
| `mani.gd` | le braccia che accompagnano le parole (`Dice1-3`, una per pagina) quando non ha niente in mano |
| `parlato.gd` `giro.gd` | stati e fumetto a pagine, giro quotidiano |
| `../camera/camera.gd` `ostacoli.gd` | inseguimento, dito e mouse, muri e muretti |

## Eventi.gesto emessi
`secchio_giu` `tonfo` `secchio_su` `versa_acqua` `versa_fine` (pozzo) · `versa_vino` `versa_fine` (cantina) ·
`zappa` `cesto` (orto) · `mescola` `soffia` `vapore` (focolare) · `impasta` `farina` (tavola; `farina` anche da `rifai()`) ·
`bicchiere` `piatto` (sala) · `forno_apre` `vapore` `forno_chiude` (forno) · `taglio` (tagliere) · `barattolo` `posa` (dispensa) · `olive` (uliveto) · `posa` (servire il piatto) · `passo_ghiaia` · `legna` (focolare) · `semina` (orto).

## Sguardo
La testa va verso chi gioca con le orecchie in piano (mai girata attorno agli assi del petto: china si coricava). Limiti in
`sguardo.gd`; prova `prove/unita/test_nonna_sguardo.gd` (rollio e angoli di testa e collo in tutte le clip). Anche mentre
lavora non sta coricata di lato più di 14° (nell'orto e con la legna la clip arriva a 37°).

## Attese, riposo, arrivo (quarto giro)
- Dove farebbe solo `Idle` (aspetta il forno, guarda le mani, ha servito) dopo 1,5-3 s fa una piccola cosa, poi ogni
  2-4 s (guardando le mani solo mento, grembiule, capelli, ogni 3,5-6 s). Al fuoco e al forno annusa. La testa in quei
  secondi è della clip (la mano va al mento dov'è la testa); toccata o chiamata smette e guarda.
- Il riposo dura 75 s, poi riprende il giro (prima restava al belvedere per sempre, con la stessa clip). Intanto fra un
  giro e l'altro di `Belvedere`/`Sera` fa due piccole cose.
- Negli ultimi 9 cm (`cammino.in_arrivo`) comincia già ciò che farà da ferma: la camminata non resta a metà passo.
- Senza voce la bocca segue il fumetto mentre si scrive (`parlato.apertura`).
- Prove: `prove/unita/test_nonna_attese.gd`. Clip: `scene_pause.py`.

## Con la pioggia
- All'aperto porta il fazzoletto (in casa no). Il giro e il riposo non la portano fuori (riposa in sala); se sta fuori e
  non ha da parlare, dopo 3 s rientra. Se la mandano fuori (`vai_a`) lo dice, lavora 14 s e torna dentro. Cucinando
  resta dove vuole la ricetta, coperta. Prove: `prove/unita/test_nonna_pioggia.gd` (le altre prove fissano il sereno).

## Due lavori nello stesso luogo
Focolare: `Focolare` e `Legna` (atto `wood`). Orto: `Orto` e `Semina` (atto `sow`). Il secondo sta in `luoghi.GESTO_ALTRO`,
nel giro si alterna col primo e i suoi dati di scena hanno il nome in coda (`libera_Legna`, `mira_Legna`…).
Allo stesso modo: in cantina `Asciuga` (atto `wait`, solo se il passo dice «asciugare»: le sagne stese sulla botte,
`gesti.sagne`) e al belvedere `Sera`, che prende il posto di `Belvedere` di notte o col cielo coperto (`gesti.qui`).

## Un gesto per ogni atto della ricetta
`luoghi.GESTO_ATTO` dice quale clip fa ogni atto: tavola `roll` → `Stendi`, `shape` → `Forma`, `sprinkle` → `Spargi`,
`stir` → `Ciotola` (`knead` → `Tavola`); focolare `fry`/`shape` → `Friggi`, `taste` → `Assaggia`, `pour` → `Aggiungi`
(`stir` → `Focolare`, `wood` → `Legna`). `luoghi.GIRO_ATTI` li alterna nel giro quotidiano. I dati di scena portano il nome
in coda (`libera_Friggi`…), i momenti stanno in `gesti.MOMENTI`. Alla pentola, in dispensa e nell'uliveto, quando la destra
lavora, la sinistra accompagna le parole (`DiceS1-2`, `gesti.SINISTRA`).
Scene: `scene_impasto.py`, `scene_pentola.py`; le maglie nuove (mattarello, ciotola, schiumarola, sgabello, piatto) in
`maglie_atti.py`. Un nome `og_*` nuovo non deve già esistere nel modello: il primo trovato vincerebbe.

## Al passo di una ricetta
`cammino.sbrigati`: se la strada dura più di 4 s si spegne (`velo`), ricompare a 1,2 m dalla stazione senza scavalcare la
porta e finisce a piedi (2-6 s in tutto, prima 10-44). `luogo` e `atto` valgono subito. Vicina, ci va camminando.
Se chi guarda le vede la schiena (al forno, al pozzo) dopo un po' di lavoro, a mani libere, si volta un momento
(`saluto.volta`) e riprende; al passo dopo smette subito (`saluto.rientra`). Prova: `test_nonna_volta.gd`.

Da seduta al belvedere la camera passa dall'altro capo del sedile (`Luoghi.CAMERA_SEDUTA`, `nonna.camera_seduta`): da
quello di sempre si vedeva solo il grembiule. La clip `Focolare` si rifà in `aggiungi_godot.py` (mestolo alla bocca).

## Per chi si collega
- Cucina: `Gioco.nonna.vai_a/salta(luogo)`, poi `Gioco.nonna.guarda_mani(punto)` (si fa di lato, osserva, approva col capo; subito dopo un `salta` compare già di lato) e `Gioco.camera.mani(trasformazione, campo, durata)`; `Gioco.camera.lascia_mani()` libera tutti e due.
- Fine ricetta: `Gioco.nonna.servi(&"sala" | &"belvedere")` (la chiama già lei a `ricetta_finita`: belvedere fra le 17 e le 20 se non piove).
- Cucinando insieme: `Gioco.nonna.festeggia()` a ricetta finita (batte le mani e le alza; se ha appena preso il piatto lo
  porta dopo) e `Gioco.nonna.sprona()` sull'aiuto (al lavoro ci mette lena e fa sì col capo, libera alza il pugno). La
  battuta la dicono solo se non sta già parlando: vince quella della cucina (`feste.gd`, `test_nonna_feste.gd`).
- Fumetto: ascolta `Eventi.battuta`; lettere visibili `Gioco.nonna.caratteri_mostrati()`, clic → `salta_battuta()`.
- Pannello aperto: `Gioco.camera.inquadra_libero(riquadro_libero)`; fumetto su `punto_fumetto()`.
- All'ingresso: `Gioco.nonna.saluto_arrivo({ora, stagione, tempo, festa})`.
- Ricette: `Eventi.passo_ricetta` (`stazione`, `atto`) la sposta; `ricetta_finita` e `timer_finito` li dice già lei.
- La voce non la avvia lei: il reparto del suono ascolti `Eventi.discorso` e fornisca `Suoni.bocca()`.

## Gesti solo di Godot
`Dispensa`, `Uliveto`, `Porta` (solo braccia), `Serve` in `app-sorgenti/nonna-ninetta-3d/animazioni/scene_nuove.py`;
`Asciuga` e `Sera` in `scene_attesa.py`; `Dice1-3`,
`Ride`, `Spavento`, `Vieni`, `Festa`, `Forza` (e le versioni di tutto il corpo con la `T`) in `scene_parole.py`; `Legna` e `Semina` in `scene_lavori.py`. Dopo ogni riconversione della
nonna si lancia `python aggiungi_godot.py` (bastano numpy e scipy, non serve Blender; per node i pacchetti `@gltf-transform`,
`meshoptimizer` e `sharp` in `GLTF_LIB`): lavora su una copia, il GLB del gioco three.js non cambia. Il risultato è identico
byte per byte se le scene non cambiano: dopo un'unione con conflitto sul GLB basta rilanciarlo. In qualità piena le immagini vengono da `nonna-ninetta-hd` (2048).
Quando la si manda altrove a metà di un gesto, se ha qualcosa in mano (intervalli `TIENE` di `gesti.gd`) prima lo posa:
porta la clip avanti o indietro, al più 4 volte più svelta e senza che le mani passino 2 m/s, poi la ferma e va (al più
2,2 s, voltarsi compreso nella misura di `test_nonna_risposta.gd`). A mani vuote parte o si volta entro 0,35 s; per
partire i giri vanno 1,15 volte più svelti (`cammino.gd`). Le prove: `test_nonna_gesti.gd`.

## Mani, reazioni, cose lasciate
- Al tocco: a turno mano alzata, risata, «vieni», spavento (la frase di `dialoghi.tocco` può chiedere il suo); con le mani
  occupate il `Cenno` e una mano alzata (`richiamo.gd`: il solo «sì» a 9 m non si vedeva). Se tengono tutte e due, solo il `Cenno`.
- Timer finito: stessa risposta del tocco, col viso sorpreso. Passo fatto con le mani (`di(…, {"perche": "gesto compiuto"})`):
  batte le mani appena ricompare.
- Gli `og_*` restano dove li ha lasciati se se ne va a mani libere (`oggetti.resta`); dietro un salto tornano al loro posto.
- Gli oggetti ridotti a niente non si disegnano (`oggetti.sfoltisci`): in cucina piena 154 chiamate, leggera 145.
- Il piatto cresce mentre alza le braccia (anche quando è già in sala), resta in tavola finché lei è vicina (4,5 m) e si
  sparecchia fuori vista. In tavola sta 6 cm verso di lei e più grande (`piatto.SERVITO_*`): la brocca di fiori della
  sala lo copriva. In mano poggia sulle dita sotto l'orlo e sta davanti al petto (`piatto._tra_le_mani`); intanto quello
  apparecchiato si ritira: mai due piatti. Le braccia di «Porta» restano su finché «Serve» non le ha alzate.
- Ciò che ha in mano c'è davvero (`prove/unita/test_nonna_cose.gd`): olive fra le dita e poi nella cesta sullo sgabello,
  sacco dei semi sul palmo, ciocco che resta sul fuoco, cicorie dentro il cesto. Versare e attingere fuori dal loro luogo
  non mimano niente: aspetta.
- Braccia, busto e testa fuori da oggetti e mobili, viso libero, ai lavori: `test_nonna_penetrazioni_lavori.gd` (usa il
  conto di `penetrazioni.gd`, che resta lanciabile da solo).
- Le prese si misurano in `prove/unita/test_nonna_mani.gd`: al più 4,2 cm dal centro di un'articolazione alla superficie.

## Camera e luoghi (terzo giro)
- La testa ha un posto fisso nella parte libera (`TESTA_IN_FOGLIO`, `TESTA_IN_SCENA` in `camera.gd`); col foglio a metà il campo si allarga a 66°.
- La vista di un luogo si cambia in `luoghi.gd` (`FUORI`, `CAMERA_GESTO`). Aprire una ricetta chiude la discesa iniziale.
- `Gioco.nonna.nascondi_oggetti(si)` toglie o rimette gli `og_*` del luogo; `di(testo, {"ia": true})` segna la risposta (`risposta_ia`, `fumetto.segna_ia` se c'è).
- L'olivo di `og_uliveto` usa `materiali/nonna-ninetta/ulivo_*.tres` (atlante e corteccia di `materiali/vegetazione/`).

## Piedi (misurati da `prove/unita/test_nonna_movimento.gd`)
- Un piede a terra resta dov'è, anche girato: punta e tallone si spostano al più di 3 cm (prima, ferma, tornavano al posto strisciando fino a 32 cm).
- Se resta a più di 2,5 cm da dove lo vuole la posa, fa un passetto (0,26 s, 5 cm), uno alla volta, 0,2 s dopo l'arrivo.
- Se la gamba non ci arriva il bacino scende (6 cm al massimo); il resto del giro all'arrivo si fa piano, senza scatto.
- Il respiro muove `Spine1`, `Neck` e le spalle (il braccio resta orientato): le mani sugli oggetti si spostano meno di 1 cm.

## L'aspetto (deciso da Davide il 23/12/2026)
La nonna è il modello Meshy di Davide, così com'è: stesse immagini, stesse normali (capelli scuri, vestito a fiorellini,
grembiule bianco). Non si ritocca l'età né il vestito: un giro di «invecchiamento» (grigi, rughe) è stato tolto su sua
richiesta. La prova è `test_e_il_modello_di_davide` in `prove/unita/test_nonna_aspetto.gd`.

## Da sapere
- Dopo `strumenti/converti.mjs` va rilanciato `python3 nonna/sana_modello.py` (scale a zero che rompono l'importazione) e, con `BASISU=…`,
  `python3 nonna/riempi_pelle.py`: il nero fra i pezzi dell'immagine faceva righe sul viso.
- Il modello non ha forme del viso né ossa per le stoffe: il viso lo disegna lo shader, niente SpringBone.
  `viso_uv.png` dice dove sta sulla testa ogni punto dell'immagine, `viso_fronte.png` è il viso di fronte da cui si
  ripesca la pelle quando si sposta. Se cambia il modello: `godot --headless --path godot -s res://nonna/mappa_viso.gd`
  (e si rimisurano `OCCHIO_*` e `BOCCA_X` nello shader).
- Batte le palpebre ogni 2-5 s; l'iride segue chi gioca (o le mani di chi cucina); la bocca cambia forma a ogni sillaba
  quando `Suoni` parla. Espressioni: `viso.umore(&"…")` di fondo, `viso.espressione(&"…", secondi)` per un momento
  (`sorriso` `cordiale` `concentrata` `sorpresa`). Col movimento ridotto bocca e occhi stanno fermi.
  Prove: `Gioco.nonna.viso.forza(palpebre, bocca, forma, sorriso, sopracciglia, stupore)`, `forza(-1)` per liberarlo.
- A testa china rispetto a chi guarda (`viso.china`): niente sorriso né sopracciglia, palpebre un poco giù e occhi sul
  lavoro. Alzati da sotto in su, di sera, facevano paura. Nell'orto e al tagliere la testa si alza (`ALZA_*` in nonna.gd).
  Nell'orto, guardata di spalle o di fianco, gira anche un poco il capo dalla parte di chi guarda (`SBIRCIA_DA`).
- La luce è la `light()` di `viso.gdshader`: la stessa della luce standard (Burley e GGX) con il confine dell'ombra
  sfumato. Nel rendering Compatibility la luce che porta le ombre si somma in sRGB e il confine netto ritagliava sul viso
  macchie a poligoni (le «cuciture»): non erano la mappa delle normali né le ombre proiettate. All'aperto aggiunge
  anche la luce calda di rimando sul lato senza sole (`riempi`): controluce il viso veniva grigio-viola.
- Sguardo curioso: ferma e con la camera entro 11 m (la vista di partenza sta a 9,5), ogni 11 s guarda chi gioca per 3,5 s
  e sorride. Al pozzo il gesto non le tiene la testa (`nonna.OCCHIATA`).
- Il portello del forno (`og_chiusino`) sta a terra; va sulla bocca solo durante la clip `Forno` (`oggetti.riponi`).
- `rifai()` («Fammi vedere») ricomincia il gesto del passo, anche senza un gesto proprio del luogo.
- Foto nel gioco intero: `{"mostra":"res://nonna/inquadra.tscn"}`, poi `chiama ["Principale/Inquadra","viso"|"gesto"|"posto"|"dove",[…]]`.
- Prove visive: `nonna/prova.sh 390x844 '[…]'` sulla scena `prova_nonna.tscn` (modelli grezzi, terreno bianco).
