# Il mare

## Come è fatto
| File | Che cosa fa |
|---|---|
| `mare.gd` | griglia fitta in riva e rada al largo; dà allo shader colori per ora, stagione e cielo, quanto è mosso, pioggia, lanterna |
| `mare.gdshaderinc` | fondale visto attraverso l'acqua (sabbia, scogli, posidonia, rifrazione, rete di luce), riflesso di cielo e costa, sole, luna, lampara, schiuma, gocce, foschia. `mare_leggera.gdshader` = stessa cosa con `LEGGERA` |
| `scogli.gd` + `scoglio.gdshader` | 18 scogli sotto la scogliera, una maglia sola, bagnati a pelo d'acqua |
| `barche.gd` + `barca.gdshader` | tre gozzi alla fonda che dondolano (un disegno); la sera quello del belvedere accende la lanterna |
| `riva.gd`, `cuoci_riva.tscn` → `riva.res` | la mappa «quanto dista la roccia», presa dalla geometria vera di scogliera e costa lontana più gli scogli |
| `grana.gd` | rumori fatti all'avvio (le increspature usano `RumoreCielo.onde`, il gradiente del cielo `cielo_colori.gdshaderinc`) |

Il mare è `unshaded` e non legge schermo né profondità: la trasparenza è calcolata (raggio rifratto contro un fondale
disegnato), così costa lo stesso su WebGL2 e non dipende dal terreno sotto l'acqua.

## Quando rifare la mappa
Se cambiano `muri.glb` (scogliera), `terra.gd` → `_scogliere_lontane`, o `SCOGLI`:
`godot --headless --path . res://mondo/mare/cuoci_riva.tscn` (lo ricorda `prove/unita/test_mare_riva.gd`).
Oltre i 180 m dal pozzo lo shader usa la formula della costa lontana (`da_riva`).

## Numeri scelti
Col sole alto la qualità piena aggiunge le scintille dalla parte del sole (lo specchio vero cade sotto la scogliera).
Scogli e gozzi si disegnano solo se almeno uno è nel campo visivo (`ScogliMare.in_vista`): i loro riquadri sono larghi 140 m.
Fondale `0,3 + 0,27 × distanza` m; si vede fino a 30 m dalla riva. Mosso: sereno 0,3, nuvoloso 0,48, pioggia 0,72,
inverno +0,08. Triangoli: acqua ≈ 7.400 (leggera ≈ 3.000), scogli ≤ 9.000, gozzi ≈ 2.000; 3 disegni in tutto.

## Come si prova
`godot --path . res://mondo/mare/prova_mare.tscn -- --scatti=belvedere,riva,dalmare,sole --ore=0.42,0.93
--cartella=/tmp/x [--tempo=pioggia --stagione=estate --qualita=leggera]` (mezzo minuto senza scheda grafica).

## Che cosa manca
Prova su telefono vero e nel browser (WebGL2): costo per pixel e precisione delle gocce.
