# Cielo, luce e mare

## Come è fatto
| File | Che cosa fa |
|---|---|
| `cielo.tscn` / `cielo.gd` | `WorldEnvironment` (cielo, ambiente, AgX, bagliore, nebbia, correzione colore) e una sola `DirectionalLight3D`: sole, poi luna. Applica e basta |
| `tavolozza.gd` | **tutti i colori, le energie e la nebbia**: tabella per altezza del sole (mattino e sera), poi stagione e tempo. Si ritocca qui |
| `cielo.gdshader` + `cielo_colori.gdshaderinc` | gradiente, alone, sole, luna con la fase di oggi, stelle, Via Lattea, cirri, cumuli, coltre e veli di pioggia. Il gradiente è lo stesso usato dal mare |
| `luci_festa.gd` | lanterna del portale e lucine (natale, immacolata), accese con `Ambiente.lampade_k`. Con la nonna lontana da portale e pozzo la luce del portale passa a lei (da spenta) |
| `rumore.gd` | le immagini di rumore fatte all'avvio: `nubi` (frattale), `cumuli` (forme, gobbe, trama), `onde` (mare) |
| `../mare/` | griglia fitta in riva e rada al largo, onde nel vertice, increspature per pixel, profondità e schiuma |

Il cielo non usa `TIME` né `LIGHT0_*`: la luce riflessa dal cielo si rifà solo quando `cielo.gd` cambia i parametri (4 volte al secondo).
Il mare è `unshaded`: non riceve luci né ombre e non costa passate in più.

## Numeri scelti
- Tonemap AgX: spegne i blu, per questo i colori di giorno in tabella sono più carichi di quel che si vede.
- **Tempo**: sereno pochi cumuli e fili di cirro; nuvoloso cumuli fitti e un velo (`COLTRE` 0,12); pioggia coltre chiusa,
  nuvole scure, rovesci obliqui all'orizzonte, sole smorzato e ombre leggere, qualche squarcio d'inverno.
- **Stagioni**: tinte di cielo e luce, altezza del sole (`ALTEZZA_STAGIONE`: d'inverno 0,8, d'estate 1,12; più basso
  costa chiamate nelle ombre), nebbiolina del mattino d'autunno e d'inverno (`foschia_mattina()`).
- **Notte**: blu vero, non nero (riga `NOTTE`); luna forte e poco satura, stelle e Via Lattea discrete.
- Ombre ortogonali, atlante 2048 / 36 m (piena), 1024 / 28 m (leggera). In leggera niente bagliore.
  `normal_bias` 1,3 (con 2,2 si staccavano dal piede) e `blur` 1,5.
- **Sole netto**: col sereno il sole dà il 20% in più e il riempimento scende a 0,4 (`SOLE_NETTO`, `RIEMPIMENTO_NETTO`):
  con più riempimento le ombre sparivano (le luci con ombra in Compatibility si sommano in sRGB).
- **Profondità**: nebbia a curva 0,65 da 20 m, colore che vira all'azzurro di giorno.
- **Correzione colore**: una curva per canale (`_gradazione`): ombre fredde e luci calde; mezzi toni fermi.
- Sole mai sotto `ALTEZZA_MINIMA_LUCE` (ombre non infinite).

Di notte suolo, muri, intonaco e pozzo perdono colore (`notturno()` in `materiali/comune-terra/`); le luci calde no.

## Come si prova
```
# solo cielo e mare, pochi secondi: tutte le combinazioni in un giro
godot --path . res://mondo/cielo/prova_luce.tscn -- --modelli=0 --scatti=cielo,cielo_sud,luna --ore=0.25,0.42,0.735,0.95 --casi=estate:sereno:x,inverno:pioggia:natale --cartella=/tmp/x
# con masseria e nonna (lento senza scheda grafica)
godot --path . res://mondo/cielo/prova_luce.tscn -- --scatti=aia,portale,ovest --ore=0.42,0.9 --cartella=/tmp/x
strumenti/unita.sh test_cielo   # mai calce bruciata, mai terra o cielo neri, niente scatti di luce
```
`controlla.sh` disegna anche gli shader; dopo averli toccati guardare comunque una foto.

## Che cosa manca
Prova su telefono vero e nel browser (WebGL2).

## Il fattore notte, per tutti
Lo scrive `nucleo/ambiente.gd`; si legge senza chiedere al cielo.

| Valore | Quanto | Per che cosa |
|---|---|---|
| `Ambiente.notte_k` / shader `ora_notte` | 0 di giorno, 1 già alle 19 (sole 0,2 sotto) | perdere colore, stelle |
| `Ambiente.lampade_k` | 0 → 1 poco prima e dopo il tramonto | **finestre, lanterne, lampade**: si moltiplica l'energia per questo |
| `-Ambiente.alto` | 0,3 crepuscolo, 0,6 prima notte, 1 notte fonda | graduare il buio dopo le 19 |

L'esposizione di notte è 1,0–1,15: una luce calda con energia 1–2 non brucia la calce.
La ripresa d'arrivo sta in `camera/camera.gd` (`ARRIVO_DA`, `ARRIVO_A`).
