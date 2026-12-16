# Il mondo 3D di Nonna Ninetta: come si rifà

Gli script di questa cartella rifanno da zero il mondo fuori della masseria: case, terreno, muretti a secco,
scogliera, piante, animali, pozzo e le tessiture. Il modello Meshy di Davide (`sorgenti/masseria.glb`) resta la
pianta di tutto: da lui vengono il terreno, il tracciato dei muretti e le misure delle case, che `case.py` rimodella
pulite con le stesse forme. Il risultato va in `apps/nonna-ninetta/assets/models/`.

Nessuna immagine o modello di terzi: le tessiture sono generate con rumore e celle di Voronoi (`rumore.py`), le
forme con Blender. Niente licenze da rispettare oltre a quelle dei modelli Meshy di Davide.

## Che cosa serve

- Python 3.13 con il modulo `bpy` 5.3 (Blender come libreria, `pip install bpy==5.3.*`), più `numpy`, `scipy`, `Pillow`.
  Nel cloud: `/home/claude/bvenv`. Sul Mac va bene anche Blender 5.3 vero (`blender -b -P script.py -- argomenti`).
- `run.sh`: lancia uno script come farebbe Blender (`sys.argv` con `--`, che aggiunge da sé: gli argomenti si
  scrivono subito dopo il nome dello script):

  ```sh
  #!/bin/sh
  s=$1; shift
  python -c "import sys,runpy; sys.argv=['blender','--']+sys.argv[1:]; runpy.run_path('$s', run_name='__main__')" "$@"
  ```

- Una cartella di lavoro (qui `LAV`) per i file intermedi, che non vanno nel repository.

`M` qui sotto è `apps/nonna-ninetta/assets/models`. Coordinate e misure sono spiegate in testa a `comune.py`.

## L'ordine

| # | Script | Legge | Scrive |
|---|---|---|---|
| 1 | `masseria_separa.py sorgenti/masseria.glb sorgenti/masseria-altezze-meshy.json LAV` | il plastico Meshy | `masseria-edifici.blend`, `masseria-suolo.blend`, `suolo.npz`, `classi.png` |
| 2 | `suolo_colore.py LAV/masseria-suolo.blend LAV/suolo-colore.png 12` | il terreno Meshy | il colore del suolo visto dall'alto |
| 3 | `terreno.py LAV M` (riempie anche le strisce ai bordi del plastico, dove Meshy non aveva suolo) | `suolo.npz`, `suolo-colore.png` | `terreno.glb`, `suolo-colore.webp`, `suolo-miscela.webp`; in LAV `costa.npz`, `suolo-miscela.png`. Dal 16/12 (D-107) la riva non è più dritta: `riva(x)` dà cale e promontori (±2 m, ferma ai fianchi) e nella miscela corre una fascia di sterrato chiaro lungo l'acqua; dopo questo passo vanno rifatti l'8, il 13 e l'18 |
| 4 | `python3 tessiture.py M` | | `suolo-0…3.webp`, `suolo-l0…l3.webp`, `suolo-n01.webp`, `suolo-n23.webp` |
| 6 | `muri_traccia.py LAV` | `masseria-edifici.blend`, `suolo.npz` | `masseria-edifici-pulita.blend` (solo case), `muri.json`, `muri.png` |
| 7 | `python3 tessiture_pietra.py LAV` | | `muro.webp` (colore), `muro-n.webp` (normali con l'altezza nell'alfa, per il rilievo), `sasso.webp`, `sasso-n.webp`, `roccia.webp`, `roccia-n.webp` |
| 8 | `muri.py LAV M` | `disegno.json`, `suolo.npz`, `costa.npz`, tessiture di pietra | `muri.glb` (muretti, pietre di copertura ripetute, scogliera; la scogliera segue `costa.npz` con onde lente, non più a caso ogni 50 cm: dall'alto faceva i denti di sega) |
| 9a | `case_rilievo.py LAV` (solo per riprendere le misure) | `masseria-edifici-pulita.blend` | `rilievo.npz`, `rilievo-*.png`, `rilievo.json` |
| 9 | `case.py LAV M [px]` (cottura Cycles, ~5 min a 4096) | | `masseria-edifici.glb` (4096 px), `masseria-edifici-leggera.glb` (2048 px); in LAV `case.blend` |
| 9b | `piante_tessiture.py LAV/piante` | | atlante delle foglie, cortecce, pala del fico d'India |
| 10 | `piante.py LAV LAV/piante M` | `disegno.json`, `suolo.npz`, `suolo-miscela.png`, `costa.npz` | `vegetazione.glb`; con `impostori.py` le viste degli alberi `ulivo0…2-imp*.webp`, `ficoindia0…1-imp*.webp` |
| 11 | `animali.py <specie> M` per gallina, gallo, pulcino, gatto, cane, asino | | `<specie>.glb` con ossa e clip |
| 11b | `GLTFT=… node animali_modelli.mjs M` (il cane da `sorgenti/animali/shiba.glb`, D-91): dopo il passo 11, al posto di `animali.py cane M`; poi `comprimi.mjs` (non `quantizza.py`: gli attributi vengono interleaved) | glTF Transform | `cane.glb` |
| 11c | `blender -b -P animali_meshy_cuoci.py -- <cartella MODELILI 3D NINETTA> LAV pulcino`, poi `GLTFT=… node animali_meshy.mjs M <cartella MODELILI 3D NINETTA> LAV` e `node comprimi.mjs M gallina` / `pulcino` (D-94): dopo il passo 11, al posto di `animali.py gallina M` e `animali.py pulcino M` | i GLB Meshy di Davide (gallina «animate» con ossa, pulcino «Golden Chick» statico da 4,2 milioni di triangoli: 11c-a lo cuoce a 2.500 su UV nuove, Blender; 11c-b dà ossa e clip `cammina`, `becca`, `ferma` a entrambi, scala e nomi del gioco, tessitura 512 px WebP) | `gallina.glb` (3.016 triangoli, 57 ossa) e `pulcino.glb` (2.500, 7 ossa) |
| 11d | `GLTFT=… node animali_modelli.mjs M gatto` (il gatto da `sorgenti/animali/gatto.glb`, Quaternius CC0, D-95): al posto di `animali.py gatto M`; poi `comprimi.mjs gatto` | glTF Transform | `gatto.glb` con il clip `gatto_dorme` (posa distesa) |
| 11e | `GLTFT=<librerie con sharp> node animali_modelli.mjs M gallo` (il gallo da `sorgenti/animali/gallo.glb`, CDmir CC0, D-95): al posto di `animali.py gallo M`; poi `comprimi.mjs gallo` (non il passo 21: `basisu` non c'era, la tessitura da 512 px resta WebP) | glTF Transform, sharp | `gallo.glb` con `gallo_cammina`, `gallo_becca`, `gallo_ferma` |
| 12 | `pozzo.py LAV M` (misure in `misure_pozzo.py`, condivise con le animazioni) | | `pozzo.glb` (vera, basamento, arco, carrucola, pila); in LAV `pozzo-base.glb`, le tessiture e `oggetti-pozzo.glb` (il secchio di rame, che ora è un oggetto di scena) |
| 13 | `altezze.py M terreno.glb LAV/pozzo-base.glb` | | `masseria-altezze.json` (dove cammina la nonna) |
| 14 | `python3 intonaco.py M` | | `intonaco.webp`, `intonaco-n.webp` |
| 15 | `oggetti_scena.py LAV` | `oggetti-pozzo.glb` | `oggetti-scena.glb`: conca, cesto, cicoria, mestolo, coperchio, spianatoia, pasta, farina |
| 16 | `python animazioni/fai.py --oggetti LAV/oggetti-scena.glb` (Python normale, non `run.sh`) | `nonna-ninetta.glb`, `oggetti-scena.glb` | `nonna-ninetta.glb` con le clip nuove e gli oggetti di scena: vedi `animazioni/LEGGIMI.md` |
| 17a | `interni_arredi.py <interni.glb del 6/12> sorgenti/interni-arredi.glb` (fatto una volta, il risultato è nel repository) | il vecchio `interni.glb` | `sorgenti/interni-arredi.glb`: mobili, accessori, postazioni `ST_*`, camere `CAM_*`, luci `L_*` |
| 17b | `python3 tocchi_arredi.py` (Python normale) | `sorgenti/interni-arredi.glb` | gli Empty `TOCCO_<luogo>_<punto>` nello stesso file: dove la nonna tocca botte, forno, tavolo; li leggono le scene delle animazioni (`animazioni/tocchi.py`) |
| 17c | `GLTFT=<librerie> node arredi_meshy.mjs <cartella LP del Mac> LAV` (Node: meshoptimizer e `sharp`) | i GLB Meshy buoni di Davide (`MODELLI 3D NINETTA LOW POLY`, copiati nel cloud) | in `LAV/arredi/` dodici accessori (botte con gli agrumi, ciotola, panini, prosciutto, formaggio, vaso, ramo, tre piatti, piazza di Vizinada) saldati, con i triangoli girati al contrario raddrizzati e semplificati senza aprire i tagli delle UV (budget per accessorio in testa allo script); tessiture 512-1024 px |
| 17d | `arredi_cuoci.py <cartella LP del Mac> LAV` (Blender, Cycles) | quattro ricordi piccoli e compatti (cittadella, costa sarda, mappa, basco) | in `LAV/arredi/` una maglia nuova di 2000-2500 triangoli con UV pulite e colore, ruvidità e normali cotti dall'originale. Sulla botte e sulla piazza la cottura rompeva le parti sottili: per loro c'è il 17c |
| 17e | `GLTFT=<librerie> node arredi_rifai.mjs LAV` | `LAV/arredi/*.glb`, `sorgenti/interni-arredi.glb` | **sul posto** in `sorgenti/interni-arredi.glb`: sotto ogni nodo dell'accessorio la maglia vecchia (3.500 triangoli e tessiture da 256, le «seghettature») lascia il posto a quella nuova, alla stessa posizione e grandezza, con il nome del materiale di prima (mondo.js cerca `Baked`, `Baked.001`); segno `extras.rifatto`, che `interni.py` legge per non dimezzarle nella leggera. Si rilancia sulla versione di prima del file, che resta nella storia di git (commit «cartapesta spenta», blocco 0) |
| 17 | `interni.py LAV M [px]` (cottura Cycles, ~8 min a 4096) | `sorgenti/interni-arredi.glb` | `interni.glb` (4096 px), `interni-leggera.glb` (2048 px, mobili sopra 1200 facce dimezzati); in LAV `interni.blend`, `interni-colore.png` |
| 18 | `GLTFT=<librerie> node leggere.mjs M` (Node, non Blender: meshoptimizer; come installare le librerie è scritto in cima allo script), poi `quantizza.py` sui cinque file | `terreno.glb`, `muri.glb`, `vegetazione.glb` | `terreno-leggera.glb` e `muri-leggera.glb` per la qualità leggera; terreno, muretti e tronchi delle viti semplificati **sul posto** per la piena (errore di 1-4 cm), con il segno `asset.extras.alleggerito_piena` che impedisce di rifarlo due volte. Va rilanciato dopo i passi 3, 8 e 10 |
| 19 | `GLTFT=<librerie> node tessiture_leggere.mjs M` (come il 18, più `sharp`) | i GLB che il gioco carica con lo stile cartapesta | **sul posto**: colore al massimo 1024 px, normali 512, ruvidità 256; nei file solo leggeri (case, interni, muretti) via la ruvidità, e negli interni anche le normali dei mobili. Le tessiture già nei limiti non si toccano, quindi si può rilanciare. Va rilanciato dopo i passi 9, 10, 12, 16, 17 e 18 |
| 20 | `GLTFT=<librerie> node comprimi.mjs M` (ultimo passo, sempre) | tutti i GLB di M | **sul posto**: maglie e clip compresse con `EXT_meshopt_compression` senza perdita (QUANTIZE); il gioco le apre con `meshopt-decoder.js` (WebAssembly, `'wasm-unsafe-eval'` nella CSP del gioco in `apps/apps.json`). I file compressi non si riaprono con Blender, `quantizza.py`, `fai.py`, `fluidita.py` e `fermezza.py`: prima di rifare uno di questi passi, `node comprimi.mjs M --apri [nome]`, poi ricomprimere (i passi 18 e 19 invece li leggono e li riscrivono compressi). Rilanciato su file già compressi non li tocca |
| 21 | `GLTFT=<librerie> BASISU=<basisu 1.60> node ktx2.mjs M` (dopo il 20, sempre) | tutti i GLB di M | **sul posto**: immagini di colore ed emissione (sRGB, qualità 128), ruvidità/metallo e occlusione (lineari, 96; 64 fino a 256 px) in KTX2 ETC1S con le mipmap (`KHR_texture_basisu`); le normali restano WebP (in ETC1S «a quadretti»); un'immagine che in KTX2 pesa più di 2,5 volte la WebP resta WebP. Nei file senza animazioni anche le normali delle maglie col filtro di meshoptimizer (segno `asset.extras.ktx2_filtro`). Il gioco apre le KTX2 con `ktx2/` (vedi `app-sorgenti/nonna-ninetta-ktx2/LEGGIMI.md`, D-78). Prima di rifare un passo precedente: `node ktx2.mjs M [nome] --indietro` (le KTX2 tornano WebP), poi `comprimi.mjs --apri`. `--prova` scrive un `-prova.glb` accanto. Rilanciato non ricomprime le KTX2 |
| 22 | `GLTFT=<librerie> node nonna_hd.mjs <nonna con immagini intere>.glb M`, poi il passo 21 con `nonna-ninetta-hd` | `nonna-ninetta-hd.glb` | la nonna più nitida in piena (B2.4, D-80): colore 2048 e normali 1024 del materiale `Material_0` in un file a parte, che il gioco scarica solo in piena e dopo la casa. Le immagini intere vengono dalla storia di git (`git show b3f2f01^:apps/nonna-ninetta/assets/models/nonna-ninetta.glb`, prima del passo 19) o dal GLB di Meshy sul Mac. Da rifare solo se cambia la tessitura della nonna, non dopo `fai.py` |

Il numero 5 non c'è più (era una prova sul colore). `disegno.json` è la pianta ridisegnata: muretti, campi, vigne,
orto. Le posizioni scelte a occhio sono segnate `[DA VERIFICARE]` dentro gli script.

**Dopo ogni esportazione di un GLB** si passa `quantizza.py` (normali e pesi delle ossa a byte, UV a 16 bit quando si
può, rotazioni delle clip a 16 bit), che toglie dal 15 al 35% del peso. Alla fine di tutto si comprime (passo 20, circa un altro 30%). Vale anche per
`nonna-ninetta.glb` dopo `animazioni/fai.py`:

```sh
python quantizza.py M/terreno.glb M/muri.glb M/vegetazione.glb M/pozzo.glb M/gallina.glb …
```

**Impostori degli alberi.** `piante.py` chiama `impostori.cuoci()` per ogni ulivo e fico d'India: Cycles fotografa
l'albero da 8×8 direzioni della mezza sfera (griglia emi-ottaedrica) e scrive tre atlanti per tipo: colore con
trasparenza (`-imp.webp`, 128 px a vista), lo stesso a metà (`-imp-l.webp`, per la qualità leggera) e le normali nelle
coordinate del gioco (`-imp-n.webp`). Il gioco ricalcola centro e raggio dalla maglia: se si cambia un albero si
rifanno insieme GLB e atlanti. `NN_IMPOSTORI=0` salta la cottura (prove veloci, ~50 s in meno).
Gli ulivi (D-83) hanno viste da 256 px in `-imp.ktx2` (la piena li usa), da 128 nel WebP di riserva, normali da 128 e
una tinta delle foglie misurata nel gioco (`tinta=` in `piante.py`): per il KTX2 serve `BASISU` come al passo 21
(`BASISU=…/basisu NN_IMPOSTORI=1 python piante.py …`), se manca il KTX2 non si rifà e lo dice. Se si cambia la chioma
o la luce delle foglie, la tinta va rimisurata: colore medio della chioma vera e dell'impostore a 41 m, stessa
pagina, solo il colore di base (rapporto in lineare).

Le foglie (`carte`) portano un colore per vertice «Col» con l'ombra interna della chioma (più scuro al centro e in
basso): esce nel GLB come `COLOR_0` e il gioco lo moltiplica al colore.

`anteprima.py` fa una foto di controllo con Cycles di un `.blend` o `.glb`, senza aprire il gioco.

## Gli interni

Dal 16/12 (D-90) il blocco «B9» di `interni.py` aggiunge arredi fatti qui (erbe appese, vasi, zerbino e scopa, legna, fiaschi, cassette di bottiglie, tappeto con cornice). Sono pezzi dell'oggetto «casa»: cotti nella stessa tessitura, senza chiamate di disegno in più. Il passo 21 per gli interni usa `basisu` 1.15 dal pacchetto npm (versione provata, **[DA VERIFICARE]** rispetto al 1.60 dello script).


`interni.py` rifà intorno agli arredi di prima la cucina (volta a stella, chianche, focolare con la cappa annerita,
forno a cupola, pila, piattaia, rami e peperoni appesi), la sala (volta a crociera, cementine) e la cantina (volta a
botte in tufo a vista). Le misure sono quelle vecchie: postazioni, camere e oggetti delle animazioni restano dove
sono, e il piano del focolare resta a 45 cm. Muri, volte e oggetti nuovi sono un oggetto solo cotto da Cycles con
l'ombra di contatto; a parte restano rame, piatti, brace e i pannelli di luce di porta e finestre (base quasi nera,
li accende `mondo.js` con l'emissione secondo l'ora). Il disegno delle cementine e dei piatti è inventato e segnato
`[DA VERIFICARE]`. Dopo l'esportazione: `quantizza.py`; poi nel GLB la brace va tenuta con `emissiveFactor` sotto 1
(senza `KHR_materials_emissive_strength`), altrimenti nel gioco è un disco giallo.

**La scala dei mobili** (D-51). Tre mobili Poly Haven della sala erano 1,25-1,4 volte il vero; `interni.py` li
riporta a misura subito dopo l'apertura degli arredi (`_riscala`): il tavolo della sala ×0,8 intorno al suo centro
(piano a 77 cm) con piatti, vaso, ramo e sedie che seguono il bordo senza cambiare misura, le due sedie alte ×0,78
(sedile a 45 cm) e la panca ×0,74 (sedile a 48 cm). Le due sedie dei capi escono dai capi del tavolo (prima stavano
sotto il piano e lo schienale lo bucava) e la pizza di Meshy, che stava in piedi, si stende sul piano. La cucina non si tocca: il tavolo da 82,4 cm, il piano del
focolare, `pentola_fuoco`, `Baked` e `carved_wooden_plate` li usano le animazioni. Per controllare: piani
orizzontali dei mobili misurati in bpy e una fila ortografica dei mobili accanto alla nonna in posa di riposo.

## Le case

`case.py` rifà le case con le misure del modello Meshy (rilevate con `case_rilievo.py`): tre ali a U con terrazzi e
parapetti, due torri, il contrafforte a scarpa, il portale del cortile, i comignoli, porte e finestre dove le aveva
Meshy. I dettagli che Meshy non mostrava (persiane, fastigio del portale, doccioni, pigne sui pilastri) sono scelti
a occhio e segnati `[DA VERIFICARE]`. Colore, grana e ombra di contatto sono cotti da Cycles in una tessitura sola.

**La scala.** Il plastico Meshy a ×50 dà pianta, alberi e distanze giuste, ma porte, finestre e muri alti quasi il
doppio: una porta del cortile verrebbe di 5 m, accanto a una nonna di 1,62 m. Dal 10/12 `case.py` tiene la pianta di
Meshy e le proporzioni fra i corpi, ma le altezze sono ×0,78 e porte, finestre, portale e muri del cortile hanno
misure da casa vera (D-48). Per controllare la scala: prospetti ortografici con la nonna e un metro a fasce di 1 m
accanto alle porte (una nonna `nonna-ninetta.glb` a ×0,95 in posa di riposo). Soglie a quota 0: non spostarle, la
camminata della nonna si appoggia lì. `case.py` non legge niente da
LAV: ci scrive solo `case.blend` e `case-colore.png`.
`edifici_esporta.py` (la vecchia maglia Meshy alleggerita) resta solo per confronto.

## I muretti da vicino

Il muro porta l'altezza delle pietre nell'alfa delle normali: in qualità piena `mondo.js` la usa per il rilievo
(parallasse con affinamento, solo entro 16 m dalla camera). Sopra il muro stanno le pietre di copertura, sei sassi
ripetuti (`EXT_mesh_gpu_instancing`), nascosti in qualità leggera.
