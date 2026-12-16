# 03 · Mondo 3D e ambienti

## La masseria

Il mondo è la masseria che Davide ha fatto con Meshy (`Mediterranean Vineyard Villa`), portata a scala reale
(×50, 70 × 95 m) con l'origine al pozzo. Intorno al plastico ci sono campagna e mare alla stessa quota, così i
bordi non si vedono. All'avvio la camera mostra tutta la masseria dall'alto e poi scende dalla nonna.

Il modello Meshy resta la pianta di tutto (dove stanno case, campi, muretti, sentieri), ma da vicino era spigoloso
e povero: tutto è rifatto con script Blender in `app-sorgenti/nonna-ninetta-3d/` (dicembre 2026):

- **case** rimodellate pulite con le misure prese dal modello Meshy (rilievo dall'alto ogni 10 cm e prospetti dei
  lati): tre ali a U con terrazzi, parapetti e doccioni, due torri, il contrafforte a scarpa, il portale del cortile
  con pilastri, arco e fastigio, comignoli, porte e finestre dove le aveva Meshy con cornici di pietra leccese,
  davanzali e persiane; calce calda con colature, ombra di contatto cotta in una tessitura sola (D-34);

- **terreno** liscio ogni 50 cm, colorato nello shader con quattro suoli dipinti (terra rossa con le pietre bianche,
  prato, chianche di pietra leccese, sterrato) dove Meshy aveva campi, aia e sentieri; fuori dal plastico i campi
  continuano a parcelle (arati, prato, uliveti) divise da muretti;
- **muretti a secco** a scarpa con pietre irregolari, zeppe nelle fughe, licheni e carsismi; in qualità piena le
  pietre hanno rilievo vero da vicino (parallasse) e sopra il muro corre una fila di pietre di copertura (D-35);
  la **scogliera** di calcarenite fino al mare;
- **piante** vere ripetute: ulivi contorti, fico, mandorlo, melograno, fichi d'India, agavi, viti in filari, orto di
  cicorie e fave, gerani in vaso, erba; in campagna altri uliveti e prati (600 ulivi in piena, 300 in leggera).
  Come nei giochi: gli alberi lontani sono **impostori ottaedrici** (64 viste cotte da Blender, illuminate dal sole
  dell'ora), con passaggio a puntini (LOD) a 40 m; le chiome sono **carte di foglie** con l'ombra interna dipinta;
  l'**erba** è a cartelli rivolti alla camera che si diradano con la distanza. Da 2,2 milioni di triangoli a circa 330 mila;
- il **pozzo** in pietra leccese con l'arco in ferro battuto, la carrucola, il secchio di rame battuto (metallo vero,
  stagnato dentro, con l'acqua) e la pila scavata in un blocco, con l'acqua e la fascia d'alghe (D-35);
- la **grana dell'intonaco** stesa sulle case da vicino, e i riflessi del cielo su mare, acqua e metalli.

Dentro casa ci sono gli interni, un secondo modello fatto in Blender perché le case Meshy sono gusci pieni:
**cucina** (tavolo da lavoro, focolare con la pignata, forno a cupola, credenza, mensole), **sala** (tavola
apparecchiata, sedie, cassettone, la mensola dei ricordi con i plastici dei viaggi) e **cantina** (botti, scaffale,
bottiglie, la porta con gli agrumi, il prosciutto appeso). Mobili e texture CC0 di Poly Haven; gli accessori sono i
modelli Meshy di Davide. File e licenze in `apps/nonna-ninetta/assets/models/`.

## Luoghi (postazioni della nonna in `mondo.js`)

| Fuori | Dentro |
|---|---|
| pozzo, orto (la vigna a ovest), uliveto (gli ulivi sulla costa), belvedere (in cima alla scala del molo) | tavola, focolare, forno, dispensa, sala, cantina |

Ogni luogo ha la posizione della nonna, la direzione in cui guarda e il punto della camera. Le postazioni di dentro
vengono dagli Empty `ST_*` e `CAM_*` di `interni.glb`: spostare un mobile in Blender sposta anche la postazione.
La nonna va da un luogo all'altro su un grafo di punti (percorso più corto): fuori segue i sentieri del plastico,
dentro gira intorno al tavolo. Fuori e dentro sono collegati dal **portale del cortile**: lì si passa con una
dissolvenza. Arrivata, la nonna fa il gesto del luogo (tira su il secchio, impasta, mescola, versa, si china a
raccogliere, tocca il tavolo o la credenza).

## Vita della masseria

- **Animali**: modelli con ossa e animazioni (`animali.py`): galline, un gallo e pulcini nella piazza del pozzo
  (camminano, beccano, si fermano), un gatto nero che dorme sul muretto e uno davanti al focolare, il cane davanti al
  portale (sdraiato, gira la testa verso la nonna e scodinzola quando lei passa), l'asino di Martina Franca, morello,
  tra gli ulivi (cammina e bruca). Senza i GLB restano quelli disegnati in codice.
- **Giorno e notte**: alba, giorno, tramonto, notte; il pulsante in alto fa passare alla fase dopo. Di notte si
  accende la lanterna sul portale; dentro, la luce della porta segue il cielo.
- **Stagioni**: colore della campagna intorno.
- **Tempo**: sereno, nuvoloso o pioggia (D-08). Con le nuvole la luce cala; la pioggia non entra in casa.
- **Feste**: dall'8 dicembre al 6 gennaio lucine sul portale e in sala (D-11).

## La nonna

`nonna-ninetta.glb` (Meshy, 66 ossa) con clip fatte in Blender sullo scheletro: Idle, Saluto, Tocca, Prendi,
Mescola, Impasta, Acqua, Versa, Parla, più la camminata di Meshy senza spostamento del bacino. Ogni clip ha le
chiavi su tutte le ossa e nessuna rotazione del bacino: così la nonna non si torce più quando si ferma.
La testa segue la camera quando parla. La nonna fatta di primitive resta solo come riserva se il GLB non arriva.

## Qualità e pesi

- **Piena**: case 1,8 MB, terreno, suoli, muri e intonaco 4,2 MB, poi pozzo, piante e animali 4 MB, interni 4,6 MB,
  nonna 3,5 MB, ape e bici; ombre del sole, normali dei suoli e dell'intonaco, uliveti in campagna. Circa 20 MB.
- **Leggera** (telefoni deboli, risparmio dati): case 0,95 MB e suoli a 256 px, stessi interni e nonna, niente ombre,
  niente normali di dettaglio, niente rilievo né pietre di copertura sui muretti, niente antialias, circa 30 fotogrammi al secondo (D-06). Circa 16 MB; con il
  risparmio dati niente animali.
- Prima che si veda la masseria si aspettano circa 6,1 MB (piena) o 3,6 MB (leggera); il resto arriva dopo.
- Il ciclo si ferma quando la scheda del browser è nascosta e quando il pannello delle ricette è a tutto schermo.
- Fuori e dentro non si disegnano mai insieme.

## Il pannello sul telefono

Tre stati con un tocco sulla maniglia: **ridotto** (circa metà schermo) → **linea** (resta solo la maniglia, si
guarda la nonna) → **pieno** (tutto schermo, il mondo si ferma) → ridotto. La vista 3D si sposta nella parte libera.
