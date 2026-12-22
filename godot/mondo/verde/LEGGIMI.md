# Verde — piante, vento, campagna

`verde.tscn` (la carica `nucleo/principale.gd`) legge `modelli/vegetazione.glb` (solo posti e maglie) e rimonta tutto.

| File | Che cosa fa |
|---|---|
| `verde.gd` | montaggio, stagioni, pioggia, vento calmo (`Preferenze.calmo()`) |
| `alberi.gd` | ulivi: maglia intera → leggera → impostore; fichi d'India: maglia intera → semplificata (niente impostore); ombre a macchia |
| `piante_basse.gd` | gerani, pomodori coi pali, zucchine col fiore (maglie costruite in codice) |
| `spogli.gd` | d'inverno: viti ad alberello pugliese, 62 triangoli (in tutte le stagioni, sotto le foglie) e chioma di rametti nudi su fico, mandorlo, melograno (casella 2ª colonna, 4ª riga di `foglie.webp`); corteccia chiara `CORTECCIA_CHIARA` in `verde.gd`, stessa chiamata per tutti i tronchi |
| `erba.gd`, `suolo_verde.gd` | fili d'erba veri entro 12 m (7,5 in leggera, 2 MultiMesh rifatti quando la camera si muove), cartelli oltre; papaveri e margherite a chiazze; dove: miscela e sentieri del suolo del reparto terra |
| `campagna.gd`, `pezzi_campagna.gd` | dove stanno uliveti, erba, muretti e filari lontani; le loro maglie |
| `geometrie.gd` | unire maglie (con normali morbide), alleggerirle, togliere le carte isolate, MultiMesh |
| `imp/` | impostori degli ulivi: `-imp` (piena), `-imp-leggera`, `-imp-n` (normali, solo piena) |
| `../../materiali/vegetazione/` | shader, materiali e tessiture: `foglie.webp`, `basse.webp`, corteccia d'olivo (le ridisegna `atlante.py`); `olivi.py` |
| `../../modelli/vegetazione-ulivi.glb` | tronco e chioma degli ulivi: li scrive `olivi.py`, che cuoce anche gli impostori (serve un Python con bpy, numpy, scipy, Pillow) |

Numeri: LOD ulivi 13-16 m e 32-38 m (leggera 9-11 e 20-24); erba fino a 48-115 m (leggera 26-62), ≤ 9.000 ciuffi nella
masseria e ≤ 3.800 fuori; 800 ulivi di campagna (leggera 300); in leggera metà viti, senza ombre vere, una vista sola per
impostore. La campagna usa la formula degli appezzamenti del suolo (26 × 18 m, girati): arato < 0,38 ≤ prato < 0,72 ≤ uliveto.

Prove: `strumenti/unita.sh test_verde`; foto nella scena vera con `strumenti/prova.sh 640x400 '[{"attendi":"tutto"},…]'
--stagione=estate --tempo=sereno --ora=0.45 --senza=interfaccia,casa,animali`. Punti utili: fico `[[8,2.4,16],[8,3,-8]]`,
orto `[[-12.5,1.8,4.6],[-15.5,0.4,0.8]]`, gerani `[[2.2,1.2,-1.2],[3.6,0.4,-3]]`.

La qualità si legge all'avvio: cambiarla a gioco aperto non rimonta il verde.

## Ramo d'olivo da riusare (per il reparto nonna, gruppo `og_uliveto`)

Dentro Godot bastano due materiali, da mettere al posto di quelli del modello (`material_override` o per superficie):

- `res://materiali/vegetazione/ulivo_foglie.tres` — foglie a carte; atlante `res://materiali/vegetazione/foglie.webp`
  (1024², con trasparenza). Vento già piccolo, argento sul rovescio, due facce.
- `res://materiali/vegetazione/ulivo_corteccia.tres` — corteccia grigia a solchi; `corteccia_ulivo.webp` e
  `corteccia_ulivo_n.webp` (512², si ripetono; U attorno al ramo, V lungo il ramo, un giro di V ogni 0,5 m circa).

Coordinate dell'atlante (Godot/glTF: origine in alto a sinistra): 4 rametti nella riga in alto, casella `i` = 0…3 in
`u ∈ [i/4, (i+1)/4]`, `v ∈ [0, 0.25]`; la 3 ha le olive. **Il picciolo del rametto è in basso al centro**
(`u = i/4 + 0.125`, `v = 0.25`), la punta verso `v = 0`. In Blender la V è capovolta: `v ∈ [0.75, 1]`, picciolo a 0.75.

Come si monta: ogni rametto è una carta di 4 vertici (quadrato di 0,22-0,32 m), col picciolo sul ramo di legno e la
punta verso fuori e un po' in su; 40-70 carte incrociate (girate anche attorno al proprio asse) fanno un ramo pieno.
Normali: verso l'esterno del ramo, uguali sulle due facce. Colore dei vertici bianco (o assente). Il legno: tubi a
6-8 lati, storti, grossi 4-5 cm alla base e 1 cm in punta, niente cilindri lisci.

Il colore dell'erba parte da quello del suolo (`erba_comune.gdshaderinc` legge le tessiture di `terreno.tres` e ripete
le regole di stagione di `suolo.gdshaderinc`: se cambiano là, vanno cambiate anche qui).

Che cosa manca: prova nel browser e su telefono vero; `prova_verde.tscn` (sole e cielo finti) non serve più per i colori.
