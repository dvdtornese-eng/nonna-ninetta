# Terra: suolo, campagna, case, muretti, pozzo, Ape e bici

`terra.tscn` → `terra.gd`: carica a pacco aperto i modelli della qualità scelta (`-leggera` o pieni) e racconta agli shader
stagione, pioggia (`bagnato`) e lampade. `finestre.gd`: i 16 riquadri accesi di sera (posizioni di `case.py`).

| Che cosa | Dove |
|---|---|
| Suolo (4 strati, stagioni, sentieri, riva, foglie, pozze, campagna a campi) | `materiali/terreno/suolo.gdshaderinc` |
| Intonaco (zoccolo, umido, crepe, colature, pioggia, luce delle finestre) | `materiali/masseria-edifici/intonaco.gdshaderinc` |
| Muretti, pietre di copertura, scogliera | `materiali/muri/` |
| Pozzo e acqua | `materiali/pozzo/` |
| Funzioni e mappe comuni, arredi, panni, rete, ombre di contatto | `materiali/comune-terra/` |
| Arredi della masseria (posti, zone, stagioni) | `arredi.gd` (dove), `oggetti.gd` e `vasellame.gd` (come), `forme.gd` (mattoni), `panni.gd` |
| Parete spezzata, costa ai lati, massi | `costa.gd` |

`cuoci_pietre.py` cuoce `materiali/muri/pietre.webp` e `pietre-n.webp` (colore, normali, in A l'altezza);
`cuoci_suoli.py` cuoce i quattro suoli `modelli/tex/suolo-*.webp` (terra, prato, chianche, sterrato: numpy e Pillow).

`materiali/terreno/{mappa,altezza,rumore}.png` sono cotte da `python3 mondo/terra/cuoci_mappe.py` (rifarle se cambiano
terreno, edifici, muri, pozzo, alberi o percorsi). R = piede scuro, G = foglie sotto gli alberi, B = sentieri.

## Numeri scelti
- Nodi del pozzo (`pozzo_*`): quelli del modello, non rinominati né uniti. Secchio e corda stanno nel GLB della nonna (`og_*`).
- Ape a `(19,9 · −6,35)`, giro 0, lunga 2,6 m: contro il muro del cortile, a est del portale, alle spalle di chi guarda il pozzo.
  Bici a `(−8,4 · −9,3)`, contro l'ala ovest. Solo in qualità piena, come prima. Si coricano sul pendio, ombra compresa.
- Ape e bici: originali Meshy (20.000 triangoli), **non** da `converti.mjs` (che li rifarebbe dai modelli a 4.000, rotti: si
  rifanno con `app-sorgenti/nonna-ninetta-3d/godot_meshy.py`). `banco_importa.gd` aggiunge la copia da lontano (Ape oltre
  22 m, bici oltre 14 m) e l'ombra leggera dell'Ape; i LOD di Godot su queste maglie non riducono niente.
- Pietre di copertura: un pezzo ogni 16 m, visibile entro 26 m, senza ombra.
- **Chiamate**: ogni pezzo è una chiamata, i riquadri piccoli costavano più di quel che risparmiavano. Terreno intero (semplificato
  all'importazione da `banco_importa.gd`, scritto in `terreno*.glb.import`; idem il pozzo), edifici e muretti a riquadri di 48 m,
  un'ombra sola per il pozzo, arredi e macchie di contatto uniti. Parete di scogliera, costa lontana e massi al piede si disegnano
  solo se la camera li può vedere (`_dal_mare`); la striscia di ciglio lontano sta nella maglia «Campagna».
- **Notte**: terra e muri si smorzano più del resto (`suolo.gdshaderinc`, `pietra_secca`, `sasso`, `roccia`); sotto le finestre
  basse il suolo ha un chiarore caldo dipinto (`finestre.gd` → `rischiara`), senza luci vere in più.
- Muretti di campagna: entro 90 m (62 in leggera) li fa in pietra `mondo/verde/`, e la riga dipinta sparisce; oltre resta,
  diritta sulla stessa linea. Se cambiano le distanze in `campagna.gd`, cambiarle in `suolo.gdshaderinc`.
- Stagioni nel suolo (da `terra.gd`): `polvere` estate, `terra_umida` inverno e autunno, `fiori` primavera, foglie, erba.
- `materiali/terreno/colore.png` è `modelli/tex/suolo-colore.webp` ridotta a 215×288; `mappa.png` è importata a 404 px.
- La formula del tipo di campo (arato < 0,38, prato < 0,72, uliveto) è quella di `mondo.js`: chi pianta la campagna usi la stessa.

## Prova
`mondo/terra/prova.sh 1024x640 scatti.json --msaa=0` (formato in testa a `prova_terra.gd`, con sole e cielo di prova).
Una foto costa 20-45 s senza scheda grafica.

## Misure (solo terra, ombre comprese; numeri di prima dei tetti)
Piena 1024×640: 46-131 mila triangoli, 15-37 chiamate. Leggera 390×844: 43-64 mila, 10-21.

## Manca
Prova nel browser (WebGL2), su Safari e su telefono vero `[DA VERIFICARE]`.

## Quinto giro (arredi, pietre, scogliera)
- Gli arredi hanno la macchia di contatto; in piena le zone `est` e `ovest` (`CON_OMBRA`) fanno anche l'ombra vera
  del sole (13 mila triangoli nella passata delle ombre). Le pozze rispecchiano il cielo di adesso (`terra.gd` →
  `_specchia`, `suolo.gdshaderinc` in fondo). Gli arredi stanno fuori dalle strade della nonna e a terra
  (`prove/unita/test_terra_arredi.gd`); chi rifà la griglia degli animali legga `arredi.gd` → `impronte()`.
- Stagioni: rete e cassette delle olive in autunno e inverno, graticci sui terrazzi d'estate, bucato ritirato con la pioggia.
- Massi al piede: sempre sotto il cavo dell'onda e più larghi in basso, con un filo di schiuma (`roccia.gdshader`).
- Gioco intero senza casa, cucina, interfaccia, animali; al pozzo, inverno sereno: piena 1280×800 316 mila triangoli e
  110 chiamate, leggera 390×844 196 mila e 71.

## Sesto giro (livello AAA)
- Muretti: pietre grandi e piccole a spigoli smussati; `muretti.gd` dà al fianco pance di qualche centimetro al
  montaggio (normali rifatte: spostarlo nello shader faceva righe d'ombra).
- Chianche: un giro di tessitura = 4 m (`uv2` in `suolo.gdshaderinc`). L'aia non ha l'orlo sfrangiato, gli altri sì.
- Campagna: i confini restano quelli del verde entro 95 m; oltre serpeggiano e sfumano in chiazze larghe.
- Intonaco: filari di tufo sotto la calce, zoccolo a conci, ombre sotto cornici e davanzali. `CORPI` e
  `SOTTO_CORNICE` nello shader ripetono le misure di `case.py`: se cambiano le case vanno cambiati.

## Terzo giro
Calce senza scrostature sopra 1,5 m (sembravano adesivi), terrazzi puliti e caldi; lastre calde e campi d'inverno
rosso-bruni con un velo di seminato verde (prima tutto virava al grigio-blu).

## Quarto giro
- Aia: ogni zona di chianche ha il suo tono, fughe piene di terra e terra portata (`suolo.gdshaderinc`); d'estate chianche,
  calce e terrazzi stanno un tono sotto (`polvere`), d'inverno la calce resta com'era.
- Chiamate (senza verde e animali, arrivo 1280×800 piena): terra ≈ 26, di cui pozzo 6, muretti 7, coperture 3, Ape e bici 3.
  Riquadri più grandi (32 m / 68 m) provati e scartati: il gioco intero restava a 150 chiamate con 69 mila triangoli in più.
- Strade fuori (pozzo, orto, sentiero, uliveto, belvedere, porta): nessun urto con muretti, case e pozzo (segmenti fra gli
  snodi di `nonna/luoghi.gd`, a ±25 cm, alti 0,25, 0,7 e 1,2 m). I vasi del verde non sono compresi.

