# Crediti e licenze dei modelli 3D

## Modelli Meshy di Davide

Le case della masseria (`masseria-edifici.glb`, `masseria-edifici-leggera.glb`), `nonna-ninetta.glb` (e
`nonna-ninetta-hd.glb`, che porta solo le sue immagini a 2048/1024 prese dallo stesso originale),
`ape-camper-arancione.glb`, `bici-vintage.glb`, `gallina.glb`, `pulcino.glb` e gli accessori dentro `interni.glb` (ciotola, forma di formaggio, porta
della cantina con agrumi, prosciutto, ramo d'ulivo, vaso a pois, panini, pizza, carbonara, zuppa di pesce, basco ai
frutti di bosco e i quattro plastici dei viaggi: piazza di Vizinada, cittadella nel deserto, costa sarda, mappa
dell'Illinois) sono stati generati con **Meshy** (https://www.meshy.ai) da Davide Tornese con un abbonamento Meshy Pro,
che gli assegna la proprietà degli asset generati. Dal 12/12/2026 gli accessori di casa sono ridotti di nuovo dai
file originali di Davide (D-75), senza aggiungere modelli di altri. Dal 16/12/2026 anche la gallina
(`Meshy_AI_chicken_model_…_animate.glb`) e il pulcino (`Meshy_AI_Golden_Chick_…_texture.glb`) vengono dal suo account Meshy,
non da una libreria pubblica (D-94); i clip di gallina e pulcino e lo scheletro del pulcino sono nostri.
Nella versione Godot (`godot/modelli/`) l'Ape e la bicicletta sono gli originali Meshy di Davide (versione del 6/12,
circa 20.000 triangoli), ripresi il 23/12/2026 dalla storia del repository: colore a 512 px, ruvidità e metallo a 128
(`app-sorgenti/nonna-ninetta-3d/godot_meshy.py`). Il gioco three.js tiene le riduzioni a 4.000 triangoli.
Sempre nella versione Godot, i plastici dei viaggi, il basco, il ripieno della zuppa di pesce, il vaso e il ramo d'ulivo
stanno in `interni-ricordi.glb` (e in `interni-ricordi-leggera.glb`, con meno triangoli, per i telefoni deboli):
`godot/casa/strumenti/ricordi.py` li riprende dagli originali di Davide (`sorgenti/interni-arredi.glb`).
La masseria viene dall'originale `Meshy_AI_Mediterranean_Vineyard_Villa_20261206_texture.glb`
(copia in `app-sorgenti/nonna-ninetta-3d/sorgenti/masseria.glb`): ne restano le case, le scale e il portale.

## Fatti da zero per il gioco

Terreno, muretti a secco, scogliera, pozzo, piante, animali (con ossa e animazioni) e tutte le loro tessiture
(suoli, pietra dei muretti, roccia, pietra leccese, lastre, intonaco, foglie, cortecce) sono modellati e disegnati da
Claude con script Python e Blender 5.3, in `app-sorgenti/nonna-ninetta-3d/`. Le tessiture sono generate con rumore e
celle di Voronoi: nessuna foto o immagine di terzi, quindi nessuna licenza da rispettare. Lo stesso vale per
le immagini cotte o calcolate dal gioco: le viste degli alberi lontani (`ulivoN-imp*`, `ficoindiaN-imp*`, fotografate
con Cycles dai nostri alberi), il rilievo delle chianche (`suolo-2.webp`), muschio, licheni, fuliggine e umidità
(calcolati nello shader, nessun file) e le macchie degli effetti (vapore, fumo, scintille, farina, polvere, lucciole,
acqua del pozzo: disegnate dal codice in `effetti.js`). Rifacimento del 12-15/12/2026: nessuna immagine di terzi in più.

## Cane (modello di terzi, CC0)

`cane.glb` viene dallo **Shiba Inu** di **Quaternius** (https://poly.pizza/m/y4wdQpg767, 7/9/2021), licenza **CC0 1.0**
(pubblico dominio, nessun obbligo di attribuzione: lo citiamo per correttezza; licenza letta il 16/12/2026). Il file
originale è in `app-sorgenti/nonna-ninetta-3d/sorgenti/animali/shiba.glb`; lo adatta `animali_modelli.mjs` (misura, nomi di
clip, ossa e materiali; il clip `scodinzola` è nostro, ricavato dal clip di riposo con la coda che oscilla). Dal
16/12/2026 sostituisce il cane disegnato da noi (D-91). Gallina e pulcino sono Meshy (D-94); l'asino resta fatto da zero. Gatto e gallo: vedi sotto (D-95).

## Gatto e gallo (modelli di terzi, CC0)

- `gatto.glb` viene dal **Cat** di **Quaternius** (https://poly.pizza/m/2f54vbV0In, 22/10/2022), licenza **CC0 1.0**
  (pubblico dominio, nessun obbligo di attribuzione: lo citiamo per correttezza; licenza letta il 16/12/2026). Originale in
  `app-sorgenti/nonna-ninetta-3d/sorgenti/animali/gatto.glb`. Il clip `dorme` è nostro: l'ultimo fotogramma del clip
  «Death» tenuto fermo 2 secondi.
- `gallo.glb` viene dal **Rooster (Animated)** di **CDmir** (Čestmír Dammer, con TinyWorlds; https://opengameart.org/content/rooster-animated),
  licenza **CC0** (come dice la pagina e il suo `license.txt`, copiato in `sorgenti/animali/gallo-LICENZA.txt`; letta il
  16/12/2026). La tessitura è derivata da una documentazione fotografica di Rick Hoppmann, come scrive l'autore. Il
  `.blend` originale è stato convertito in GLB con Blender 5.3 (`sorgenti/animali/gallo.glb`); lo adatta `animali_modelli.mjs`
  (misura, clip `cammina`, `becca`, `ferma`, tessitura da 512 px in WebP). Dal 16/12/2026 sostituiscono gatto e gallo
  disegnati da noi (D-95). Asino resta quello fatto da zero.

## Interni (cucina, sala, cantina)

Muri, volte, pavimenti, focolare e forno sono modellati in Blender 5.3 da Claude (script
`app-sorgenti/nonna-ninetta-3d/interni.py`; la prima versione stava sul Mac di Davide).
Texture e mobili vengono da **Poly Haven** (https://polyhaven.com), licenza **CC0** (pubblico dominio, nessun obbligo
di attribuzione: li citiamo per correttezza).

- Texture: `white_plaster_rough_01` (schiarita come «calce chiara»), `monastery_stone_floor`, `white_sandstone_blocks_02`, `medieval_wood`.
- Mobili e oggetti: `WoodenTable_01`, `carved_wooden_plate`, `painted_wooden_cabinet`, `painted_wooden_shelves` (due volte),
  `painted_wooden_table`, `painted_wooden_chair_01`, `painted_wooden_chair_02`, `painted_wooden_bench`,
  `vintage_wooden_drawer_01`, `folding_wooden_stool`, `jug_01`, `ceramic_pot`, `pot_enamel_01`, `brass_pot_01`,
  `wicker_basket_01`, `wicker_basket_02`, `wine_barrel_01`, `wine_bottles_01`, `Lantern_01`, `antique_ceramic_vase_01`,
  `planter_pot_clay`.

Controllo del 16/12/2026 (D-108): ho letto i nomi dei nodi, dei materiali e delle immagini di `sorgenti/interni-arredi.glb`
(da lì `interni.py` prende i mobili: `tavolo_lavoro` = `WoodenTable_01`, `tavola_sala` = `painted_wooden_table`, `credenza` =
`painted_wooden_cabinet`, `mensole`, `mensola_ricordi` e `scaffale_cantina` = `painted_wooden_shelves`, `panca` =
`painted_wooden_bench`, `sgabello` = `folding_wooden_stool`, `tagliere` = `carved_wooden_plate`, `paiolo_rame` = `brass_pot_01`,
`pentola_fuoco` = `pot_enamel_01`, `pignata` = `ceramic_pot`, `vaso_antico` = `antique_ceramic_vase_01`, `vaso_coccio` =
`planter_pot_clay`, `lanterna` = `Lantern_01`, e così via): i 21 modelli di terzi che si vedono in casa sono tutti nell'elenco qui sopra,
nessuno manca. Il resto è nostro o Meshy di Davide (elenco in cima).
- La licenza CC0 è quella che Poly Haven dichiara per tutti i suoi modelli e le sue texture (https://polyhaven.com/license).
  [DA VERIFICARE] la rilettura della pagina di ognuno dei 21 modelli: il 16/12/2026 il sito non era raggiungibile da dove si lavorava.
- [DA VERIFICARE] le quattro texture (`white_plaster_rough_01`, `monastery_stone_floor`, `white_sandstone_blocks_02`, `medieval_wood`):
  i nomi vengono dall'elenco di prima; negli script e nei file di oggi non compaiono più (le pareti usano `interni-colore`, una
  tessitura cotta da noi), quindi non si può dire da qui quali sono ancora sotto la cotta. Se un modello o una texture nuova entra in
  casa va aggiunta qui con fonte, autore e licenza letta; se la licenza non è verificata si scrive [DA VERIFICARE].

## Strumenti

Blender 5.3 (anche come modulo Python `bpy`, con Cycles per le viste degli alberi lontani), numpy, scipy e Pillow;
glTF Transform 4.5 (MIT) e sharp 0.35 (Apache 2.0) per ridurre e comprimere i file, solo nella preparazione (non
finiscono nel gioco); gltfpack 1.3 di meshoptimizer (licenza MIT) per
gli interni e la nonna; `quantizza.py` (nostro) per tutto il resto. In entrambi i casi solo quantizzazione della
geometria (`KHR_mesh_quantization`): three.js r149 la legge senza decoder.
Dal 12/12/2026 le maglie sono compresse con meshoptimizer 1.3 (MIT, decodificatore `meshopt-decoder.js`) e le immagini
con `basisu` 1.60 di Basis Universal (Apache 2.0) in KTX2; il gioco le apre con il suo trascodificatore
(`apps/nonna-ninetta/ktx2/`, licenze in `ktx2/LICENZE.txt`).
