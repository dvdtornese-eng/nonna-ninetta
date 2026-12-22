# Terra: suolo, campagna, case, muretti, pozzo, Ape e bici

`terra.tscn` → `terra.gd`: carica a pacco aperto i modelli della qualità scelta (`-leggera` o pieni) e racconta agli shader
stagione, pioggia (`bagnato`) e lampade. `finestre.gd`: i 16 riquadri accesi di sera (posizioni di `case.py`).

| Che cosa | Dove |
|---|---|
| Suolo (4 strati, stagioni, sentieri, riva, foglie, pozze, campagna a campi) | `materiali/terreno/suolo.gdshaderinc` |
| Intonaco (zoccolo, umido, crepe, colature, pioggia, luce delle finestre) | `materiali/masseria-edifici/intonaco.gdshaderinc` |
| Muretti, pietre di copertura, scogliera | `materiali/muri/` |
| Pozzo e acqua | `materiali/pozzo/` |
| Funzioni e mappe comuni | `materiali/comune-terra/` |

`materiali/terreno/{mappa,altezza,rumore}.png` sono cotte da `python3 mondo/terra/cuoci_mappe.py` (rifarle se cambiano
terreno, edifici, muri, pozzo, alberi o percorsi). R = piede scuro, G = foglie sotto gli alberi, B = sentieri.

## Numeri scelti
- Nodi del pozzo (`pozzo_*`): quelli del modello, non rinominati né uniti. Secchio e corda stanno nel GLB della nonna (`og_*`).
- Ape a `(19,9 · −6,35)`, giro 0, lunga 2,6 m: contro il muro del cortile, a est del portale, alle spalle di chi guarda il pozzo.
  Bici a `(−8,4 · −9,3)`, contro l'ala ovest. Solo in qualità piena, come prima.
- Pietre di copertura: un pezzo ogni 16 m, visibile entro 34 m, senza ombra. Muretti tagliati a riquadri di 34 m.
- Muretti di campagna: entro 90 m (62 in leggera) li fa in pietra `mondo/verde/`, e la riga dipinta sparisce; oltre resta,
  diritta sulla stessa linea. Se cambiano le distanze in `campagna.gd`, cambiarle in `suolo.gdshaderinc`.
- Stagioni nel suolo (da `terra.gd`): `polvere` estate, `terra_umida` inverno e autunno, `fiori` primavera, foglie, erba.
- `materiali/terreno/colore.png` è `modelli/tex/suolo-colore.webp` ridotta a 215×288; `mappa.png` è importata a 404 px.
- La formula del tipo di campo (arato < 0,38, prato < 0,72, uliveto) è quella di `mondo.js`: chi pianta la campagna usi la stessa.

## Prova
`mondo/terra/prova.sh 1024x640 scatti.json --msaa=0` (formato in testa a `prova_terra.gd`, con sole e cielo di prova).
Una foto costa 20-45 s senza scheda grafica.

## Misure (solo terra, ombre comprese)
Piena 1024×640: 46-131 mila triangoli, 15-37 chiamate. Leggera 390×844: 43-64 mila, 10-21.

## Manca
Prova nel browser (WebGL2) e su telefono vero.

## Terzo giro
Calce senza scrostature sopra 1,5 m (sembravano adesivi), terrazzi puliti e caldi; lastre calde e campi d'inverno
rosso-bruni con un velo di seminato verde (prima tutto virava al grigio-blu).
