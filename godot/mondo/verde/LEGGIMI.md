# Verde — piante, vento, campagna

`verde.tscn` (la carica `nucleo/principale.gd`) legge `modelli/vegetazione.glb` (solo posti e maglie) e rimonta tutto.

| File | Che cosa fa |
|---|---|
| `verde.gd` | montaggio, stagioni, pioggia, vento calmo (`Preferenze.calmo()`) |
| `alberi.gd` | ulivi: maglia intera → leggera → impostore; fichi d'India: maglia intera → semplificata (niente impostore); ombre a macchia |
| `piante_basse.gd` | gerani, pomodori coi pali, zucchine col fiore (maglie costruite in codice) |
| `erba.gd`, `suolo_verde.gd` | ciuffi a gruppi in 4 forme e papaveri; dove: miscela e sentieri del suolo del reparto terra |
| `campagna.gd`, `pezzi_campagna.gd` | dove stanno uliveti, erba, muretti e filari lontani; le loro maglie |
| `geometrie.gd` | unire maglie (con normali morbide), alleggerirle, togliere le carte isolate, MultiMesh |
| `imp/` | impostori degli ulivi: `-imp` (piena), `-imp-leggera`, `-imp-n` (normali, solo piena) |
| `../../materiali/vegetazione/` | shader, materiali e tessiture: `foglie.webp`, `basse.webp` (le ridisegna `atlante.py`) |

Numeri: LOD ulivi 13-16 m e 32-38 m (leggera 9-11 e 20-24); erba fino a 48-115 m (leggera 26-62), ≤ 9.000 ciuffi nella
masseria e ≤ 3.800 fuori; 800 ulivi di campagna (leggera 300); in leggera metà viti, senza ombre vere, una vista sola per
impostore. La campagna usa la formula degli appezzamenti del suolo (26 × 18 m, girati): arato < 0,38 ≤ prato < 0,72 ≤ uliveto.

Prove: `strumenti/unita.sh test_verde`; foto nella scena vera con `strumenti/prova.sh 640x400 '[{"attendi":"tutto"},…]'
--stagione=estate --tempo=sereno --ora=0.45 --senza=interfaccia,casa,animali`. Punti utili: fico `[[8,2.4,16],[8,3,-8]]`,
orto `[[-12.5,1.8,4.6],[-15.5,0.4,0.8]]`, gerani `[[2.2,1.2,-1.2],[3.6,0.4,-3]]`.

La qualità si legge all'avvio: cambiarla a gioco aperto non rimonta il verde.

Che cosa manca: gli impostori degli ulivi sono ancora quelli cotti col fogliame di prima (la tinta è pareggiata a mano);
`prova_verde.tscn` (sole e cielo finti) non serve più per tarare i colori.
