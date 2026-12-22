# Nonna e camera

Entrate: `nonna/nonna.tscn` (`Gioco.nonna`) e `camera/camera.tscn` (`Gioco.camera`).

| File | Compito |
|---|---|
| `nonna.gd` | ordine del fotogramma e ciò che usano gli altri reparti |
| `luoghi.gd` `percorso.gd` `cammino.gd` | grafo dei luoghi, strada a curve, esecuzione (porta col `velo.gd`) |
| `animazioni.gd` `gesti.gd` `saluto.gd` | miscelatore delle clip, lavoro di ogni luogo, saluti (anche camminando) |
| `viso.gd` `viso.gdshader` `viso_uv.png` | palpebre e bocca disegnate sul viso (mappa da `mappa_viso.py`) |
| `sguardo.gd` `piedi.gd` `oggetti.gd` | collo e testa, piedi a terra, oggetti `og_*` e corda del pozzo |
| `respiro.gd` | petto e spalle che si muovono piano (fermo col movimento ridotto) |
| `piatto.gd` | fine ricetta: porta il piatto, lo posa in sala (o lo porge al belvedere) |
| `mani.gd` | le braccia che accompagnano le parole (`Dice1-3`, una per pagina) quando non ha niente in mano |
| `parlato.gd` `giro.gd` | stati e fumetto a pagine, giro quotidiano |
| `../camera/camera.gd` `ostacoli.gd` | inseguimento, dito e mouse, muri e muretti |

## Eventi.gesto emessi
`secchio_giu` `tonfo` `secchio_su` `versa_acqua` `versa_fine` (pozzo) · `versa_vino` `versa_fine` (cantina) ·
`zappa` `cesto` (orto) · `mescola` `soffia` `vapore` (focolare) · `impasta` `farina` (tavola; `farina` anche da `rifai()`) ·
`bicchiere` `piatto` (sala) · `forno_apre` `vapore` `forno_chiude` (forno) · `taglio` (tagliere) · `barattolo` `posa` (dispensa) · `olive` (uliveto) · `posa` (servire il piatto) · `passo_ghiaia` · `legna` (focolare) · `semina` (orto).

## Due lavori nello stesso luogo
Focolare: `Focolare` e `Legna` (atto `wood`). Orto: `Orto` e `Semina` (atto `sow`). Il secondo sta in `luoghi.GESTO_ALTRO`,
nel giro si alterna col primo e i suoi dati di scena hanno il nome in coda (`libera_Legna`, `mira_Legna`…).

## Per chi si collega
- Cucina: `Gioco.nonna.vai_a/salta(luogo)`, poi `Gioco.nonna.guarda_mani(punto)` (si fa di lato, osserva, approva col capo) e `Gioco.camera.mani(trasformazione, campo, durata)`; `Gioco.camera.lascia_mani()` libera tutti e due.
- Fine ricetta: `Gioco.nonna.servi(&"sala" | &"belvedere")` (la chiama già lei a `ricetta_finita`: belvedere fra le 17 e le 20 se non piove).
- Fumetto: ascolta `Eventi.battuta`; lettere visibili `Gioco.nonna.caratteri_mostrati()`, clic → `salta_battuta()`.
- Pannello aperto: `Gioco.camera.inquadra_libero(riquadro_libero)`; fumetto su `punto_fumetto()`.
- All'ingresso: `Gioco.nonna.saluto_arrivo({ora, stagione, tempo, festa})`.
- Ricette: `Eventi.passo_ricetta` (`stazione`, `atto`) la sposta; `ricetta_finita` e `timer_finito` li dice già lei.
- La voce non la avvia lei: il reparto del suono ascolti `Eventi.discorso` e fornisca `Suoni.bocca()`.

## Gesti solo di Godot
`Dispensa`, `Uliveto`, `Porta` (solo braccia), `Serve` in `app-sorgenti/nonna-ninetta-3d/animazioni/scene_nuove.py`; `Dice1-3`,
`Ride`, `Spavento`, `Vieni` (e le versioni di tutto il corpo con la `T`) in `scene_parole.py`; `Legna` e `Semina` in `scene_lavori.py`. Dopo ogni riconversione della
nonna si lancia `python aggiungi_godot.py` (bastano numpy e scipy, non serve Blender; per node i pacchetti `@gltf-transform`,
`meshoptimizer` e `sharp` in `GLTF_LIB`): lavora su una copia, il GLB del gioco three.js non cambia. Il risultato è identico
byte per byte se le scene non cambiano: dopo un'unione con conflitto sul GLB basta rilanciarlo. In qualità piena le immagini vengono da `nonna-ninetta-hd` (2048).
Quando la si manda altrove a metà di un gesto, entro circa 4 s lo conclude o lo ripercorre all'indietro (`gesti.gd`).

## Mani, reazioni, cose lasciate
- Al tocco: a turno mano alzata, risata, «vieni», spavento (la frase di `dialoghi.tocco` può chiedere il suo); con le mani
  occupate resta il `Cenno`.
- Gli `og_*` restano dove li ha lasciati se se ne va a mani libere (`oggetti.resta`); dietro un salto tornano al loro posto.
- Gli oggetti ridotti a niente non si disegnano (`oggetti.sfoltisci`): in cucina piena 154 chiamate, leggera 145.
- Il piatto cresce mentre alza le braccia, resta in tavola finché lei è vicina (4,5 m) e si sparecchia fuori vista.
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

## Da sapere
- Dopo `strumenti/converti.mjs` va rilanciato `python3 nonna/sana_modello.py` (scale a zero che rompono l'importazione).
- Il modello non ha forme del viso né ossa per le stoffe: palpebre e bocca le disegna lo shader, niente SpringBone.
  Batte le palpebre ogni 2-5 s; la bocca si muove solo quando `Suoni` parla (ferma col movimento ridotto).
  Prove: `Gioco.nonna.viso.forza(palpebre, bocca)`, `forza(-1)` per liberarlo. Se cambia il modello: `mappa_viso.py`.
- Sguardo curioso: ferma e con la camera entro 3,6 m, ogni 10 s alza la testa per 4 s (massimo 35°).
- Il portello del forno (`og_chiusino`) sta a terra; va sulla bocca solo durante la clip `Forno` (`oggetti.riponi`).
- `rifai()` («Fammi vedere») ricomincia il gesto del passo, anche senza un gesto proprio del luogo.
- Foto nel gioco intero: `{"mostra":"res://nonna/inquadra.tscn"}`, poi `chiama ["Principale/Inquadra","viso"|"gesto"|"posto"|"dove",[…]]`.
- Prove visive: `nonna/prova.sh 390x844 '[…]'` sulla scena `prova_nonna.tscn` (modelli grezzi, terreno bianco).
