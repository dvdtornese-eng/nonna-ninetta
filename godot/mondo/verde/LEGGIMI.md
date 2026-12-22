# Verde — piante, vento, campagna

`verde.tscn` (la carica `nucleo/principale.gd`) legge `modelli/vegetazione.glb` (solo posti e maglie) e rimonta tutto.

| File | Che cosa fa |
|---|---|
| `verde.gd` | montaggio, stagioni e pioggia |
| `alberi.gd` | ulivi e fichi d'India: maglia intera → leggera (solo ulivi) → impostore, a retino; ombre a macchia |
| `campagna.gd`, `pezzi_campagna.gd` | dove stanno uliveti, erba, muretti e filari lontani; le loro maglie |
| `geometrie.gd` | unire maglie, alleggerirle, MultiMesh |
| `imp/` | impostori (colore e normali) dal gioco di prima; `-l` per la leggera |
| `../../materiali/vegetazione/` | shader e materiali (il vento è in `comune.gdshaderinc`) |

Numeri: LOD ulivi 13-16 m e 32-38 m (leggera 9-11 e 20-24); erba fino a 48-115 m (leggera 26-62); 800 ulivi di campagna
(leggera 300); in leggera metà viti, senza ombre vere, una vista sola per impostore. La campagna usa la formula degli
appezzamenti del suolo di prima (26 × 18 m, girati): arato < 0,38 ≤ prato < 0,72 ≤ uliveto.

Prova (sole, cielo e suolo finti): scrivere gli scatti in un JSON e
`godot --path . res://mondo/verde/prova_verde.tscn -- --scatti=/percorso/scatti.json [--qualita=leggera --nascondi=unite,erba --ombre=0]`.
I colori sono tarati con quelle luci: con cielo e suolo veri vanno riguardati (`tinta`, `cielo`, `argento`).

La qualità si legge all'avvio: cambiarla a gioco aperto non rimonta il verde.
