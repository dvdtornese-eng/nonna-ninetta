# Modelli 3D di Nonna Ninetta

Tutto è già in metri e nelle coordinate del gioco (origine al pozzo): `mondo.js` non scala e non sposta niente.
Come si rifanno: `app-sorgenti/nonna-ninetta-3d/LEGGIMI.md`.

## Fuori: la masseria

| File | Che cos'è | Peso | Quando si carica |
|---|---|---|---|
| `masseria-edifici.glb` | Le case della masseria di Davide, rimodellate pulite sulla pianta del suo modello Meshy (`case.py`), con porte, finestre e altezze a misura della nonna (D-48): muri dritti, cornici, persiane, terrazzi; colore e ombra di contatto cotti in una tessitura di 4096 px | 1,8 MB | qualità piena |
| `masseria-edifici-leggera.glb` | Le stesse, tessitura 2048 px | 0,95 MB | qualità leggera o risparmio dati |
| `terreno.glb`, `terreno-leggera.glb` | Il terreno nuovo, liscio ogni 50 cm, che continua fuori dal plastico; semplificato da `leggere.mjs` (22 mila triangoli, 14 mila in leggera) | 0,3 MB (leggera 0,2 MB) | sempre |
| `suolo-*.webp` | Terra rossa, prato, chianche, sterrato (`suolo-0…3`, a 256 px `suolo-l0…l3`), normali (`suolo-n01`, `suolo-n23`), dove va ciascuno (`suolo-miscela`) e il colore visto dall'alto (`suolo-colore`) | 1,7 MB (0,3 in leggera) | sempre |
| `muri.glb`, `muri-leggera.glb` | Muretti a secco (con l'altezza delle pietre per il rilievo da vicino) e le loro pietre di copertura ripetute, scogliera; semplificati da `leggere.mjs` (24 mila triangoli; in leggera 15 mila, senza le pietre di copertura) | 1,4 MB (leggera 1,0 MB) | sempre |
| `intonaco.webp`, `intonaco-n.webp` | La grana della calce stesa sulle case da vicino | 0,2 MB (0,1 in leggera) | sempre |
| `masseria-altezze.json` | Dove cammina la nonna: altezza del terreno e della base del pozzo ogni 50 cm | 90 KB | sempre |
| `pozzo.glb` | Il pozzo: vera in pietra leccese, basamento a lastre, arco in ferro, carrucola, pila scavata con l'acqua (il secchio e la corda sono oggetti di scena della nonna) | 0,6 MB | sempre |
| `vegetazione.glb` | Ulivi, fico, mandorlo, melograno, fichi d'India, agavi, viti, orto, gerani, erba a cartelli: ogni pianta una volta sola, ripetuta (`EXT_mesh_gpu_instancing`) | 1,6 MB | dopo la masseria |
| `ulivo0…2-imp*.webp`, `ficoindia0…1-imp*.webp` | Gli impostori: ogni albero visto da 64 direzioni (colore, normali; `-imp-l` a metà misura) | 1,3 MB (0,3 in leggera) | dopo la vegetazione |
| `gallina.glb`, `gallo.glb`, `pulcino.glb`, `gatto.glb`, `cane.glb`, `asino.glb` | Gli animali, con ossa e clip (cammina, becca, bruca, dorme, scodinzola…) | 1,9 MB in tutto | dopo la masseria, non in risparmio dati |

In campagna, fuori dal plastico, gli uliveti e i ciuffi d'erba dei prati li semina il gioco con le piante di
`vegetazione.glb` (600 ulivi in qualità piena, 300 in leggera). Ogni ulivo e fico d'India è la maglia vera fino a
40 m dalla camera (25 in leggera) e oltre diventa il suo impostore; nella fascia di passaggio i due si scambiano a
puntini. L'erba è un cartello che guarda sempre la camera e si dirada con la distanza.

## Dentro e la nonna

| File | Che cos'è | Peso | Quando si carica |
|---|---|---|---|
| `interni.glb`, `interni-leggera.glb` | Cucina, sala e cantina con volte, chianche, focolare, forno e piattaia rifatti in Blender e cotti in una tessitura, gli arredi di prima, le postazioni della nonna (Empty `ST_*`), le camere (`CAM_*`) e le luci (`L_*`) | 7,5 MB (leggera 4,7 MB: tessitura a metà, mobili più grandi dimezzati) | sempre, dopo la masseria; la leggera in qualità leggera e in risparmio dati |
| `nonna-ninetta.glb` | La nonna (Meshy, 66 ossa) con le clip scritte a mano in `app-sorgenti/nonna-ninetta-3d/animazioni/` (camminata, ferma, parla, tre saluti, cenno, e un gesto vero per pozzo, orto, focolare, tavola e belvedere) e i loro oggetti di scena nei gruppi `og_<luogo>`; quantizzata anche nelle clip (`quantizza.py`, sempre dopo `fai.py`) | 3,6 MB | sempre |
| `nonna-ninetta-hd.glb` | Solo le immagini grandi della nonna (colore 2048 in KTX2, normali 1024 in WebP) appese a un triangolo: il gioco le mette al posto di quelle di `nonna-ninetta.glb` (1024 e 512) dopo aver aperto la casa (`nonnaHD()` in `mondo.js`, D-80). Si rifà con `nonna_hd.mjs` (passo 22) | 0,8 MB | solo piena |
| `ape-camper-arancione.glb`, `bici-vintage.glb` | In piazza davanti alla casa | 0,2 MB l'uno | solo qualità piena |

Gli interni stanno nello stesso mondo 200 m più in basso (`INT_Y`): non si vedono mai insieme alla masseria, il
passaggio dal portale del cortile è una dissolvenza. Dal 9/12 gli interni si rifanno nel cloud con
`app-sorgenti/nonna-ninetta-3d/interni.py` (vedi il LEGGIMI lì). La nonna, l'ape e la bici si rifanno ancora con gli
script sul Mac di Davide (`NONNA NINETTA/MODELLI 3D NINETTA LOW POLY/pipeline/`: `dimezza.py`, `esterni.py`).

## Pesi

Prima che si veda la masseria (misura del 10/12): 5,6 MB in qualità piena, 1,4 MB in leggera. Tutto il mondo:
22,7 MB in piena, 15,5 MB in leggera (tetti: 6,1 / 3,6 MB e 25 / 16 MB, non si alzano). Dal 12/12 la geometria è
compressa con meshoptimizer (`EXT_meshopt_compression`, passo 20, decodificatore `meshopt-decoder.js`) e le immagini
di colore, ruvidità e occlusione sono KTX2 (Basis Universal ETC1S, passo 21, trascodificatore in `ktx2/`, D-78): sulla
scheda video restano compresse (in piena ~85 MB di immagini invece di ~317). Le mappe delle normali restano WebP.

Il modello Meshy intero, da cui vengono la pianta e le misure delle case, non si scarica più: sta in
`app-sorgenti/nonna-ninetta-3d/sorgenti/`.
