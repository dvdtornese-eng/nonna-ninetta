# Nonna e camera

Entrate: `nonna/nonna.tscn` (`Gioco.nonna`) e `camera/camera.tscn` (`Gioco.camera`).

| File | Compito |
|---|---|
| `nonna.gd` | ordine del fotogramma e ciò che usano gli altri reparti |
| `luoghi.gd` `percorso.gd` `cammino.gd` | grafo dei luoghi, strada a curve, esecuzione (porta col `velo.gd`) |
| `animazioni.gd` `gesti.gd` `saluto.gd` | miscelatore delle clip, lavoro di ogni luogo, saluti (anche camminando) |
| `sguardo.gd` `piedi.gd` `oggetti.gd` | collo e testa, piedi a terra, oggetti `og_*` e corda del pozzo |
| `parlato.gd` `giro.gd` | stati e fumetto a pagine, giro quotidiano |
| `../camera/camera.gd` `ostacoli.gd` | inseguimento, dito e mouse, muri e muretti |

## Eventi.gesto emessi
`secchio_giu` `tonfo` `secchio_su` `versa_acqua` `versa_fine` (pozzo) · `versa_vino` `versa_fine` (cantina) ·
`zappa` `cesto` (orto) · `mescola` `soffia` `vapore` (focolare) · `impasta` `farina` (tavola; `farina` anche da `rifai()`) ·
`bicchiere` `piatto` (sala) · `forno_apre` `vapore` `forno_chiude` (forno) · `taglio` (tagliere) · `passo_ghiaia`.
Non emessi: `legna`, `semina` (nelle clip non c'è quel momento).

## Per chi si collega
- Fumetto: ascolta `Eventi.battuta`; lettere visibili `Gioco.nonna.caratteri_mostrati()`, clic → `salta_battuta()`.
- Pannello aperto: `Gioco.camera.inquadra_libero(riquadro_libero)`; fumetto su `punto_fumetto()`.
- All'ingresso: `Gioco.nonna.saluto_arrivo({ora, stagione, tempo, festa})`.
- Ricette: `Eventi.passo_ricetta` (`stazione`, `atto`) la sposta; `ricetta_finita` e `timer_finito` li dice già lei.
- La voce non la avvia lei: il reparto del suono ascolti `Eventi.discorso` e fornisca `Suoni.bocca()`.

## Da sapere
- Dopo `strumenti/converti.mjs` va rilanciato `python3 nonna/sana_modello.py` (scale a zero che rompono l'importazione).
- Il modello non ha forme del viso né ossa per le stoffe: niente occhi/bocca (annuisce) e niente SpringBone.
- Prove visive: `nonna/prova.sh 390x844 '[…]'` sulla scena `prova_nonna.tscn` (modelli grezzi, terreno bianco).
