# Effetti

`effetti.tscn` ascolta `Eventi.gesto(nome, posizione)` e `Eventi.passo_nonna`.

- A colpi (una sola riserva, `particelle.gd`; ricette in `famiglie.gd`): `farina taglio 
  legna mescola vapore zappa semina soffia passo_ghiaia`; in `gesti_casa.gd`: `impasta forno_apre forno_chiude olive versa_vino versa_fine`
  (il forno fuma solo a sportello aperto: un getto di particelle, non più un disegno continuo); più piume e polvere quando reagiscono gli animali.
- Continui, un disegno ciascuno (montati in `continui.gd`): fumo dei camini col vento, vapore della pentola,
  pioggia (strisce, anelli a terra e gocce dai cornicioni insieme), polvere al sole, foglie d'autunno, petali dei
  mandorli in primavera, lucciole nelle sere di primavera (quelle d'estate le fa `animali/volanti.gd`, che ha anche
  le farfalle: lo shader delle lucciole è il suo).
- `lampi.gd`: nei giorni di pioggia un bagliore raro (luminosità dell'ambiente, nessun disegno) e poi
  `Suoni.ambiente.tuono`; in casa solo il tuono.
- `leggera`: quantità ridotte, niente polvere al sole (non si vedeva), petali e lucciole. `calmo`: tutto fermo e spento.
- `acqua_pozzo.gd`: al pozzo, fra `versa_acqua` e `versa_fine`, nastro d'acqua, cerchi, chiazza che si asciuga e gocce dal secchio.
- `foglie_secche.gd`: foglie ferme sotto gli ulivi (posizioni scritte a mano in `ULIVI`).
- `lanterne.gd`: lanterna a olio al pozzo (con l'unica luce vera, senza ombre, raggio 6 m) e accanto alla porta
  (solo vetro e fiamma: la luce lì è quella di `mondo/cielo/luci_festa.gd`). Si accendono con `Ambiente.lampade_k`;
  tremolio lieve, fermo con `calmo`. Due disegni in tutto (ferro; vetro e fiamma insieme).
- `tessiture/atlante.png` si rifà con `strumenti/tessiture.py`.
- Brace, pentola e forno si leggono dalla casa (`Casa.attiva.punto`). Scritti a mano in `continui.gd`: comignoli, bordi
  dei cornicioni, chiome, mandorli, zone delle lucciole: se le case o gli alberi cambiano vanno aggiornati.

Prova: `SCENA=res://effetti/prova_effetti.tscn animali/prova.sh 640x400 '[…]'`.

## Per chi cucina (`Effetti.attivo`, controllare che non sia null)
`farina(pos, forza)`, `vapore(pos, forza)`, `schizzo(pos, colore, forza)`, `briciole(pos, colore, quante)`: posizioni globali,
forza 1 = gesto normale (0,3 un pizzico, 2 manata), ultimo argomento facoltativo `terra` (quota del piano). Senza allocazioni.

Chiamate del reparto (animali+effetti, con ombre, sereno, aia, 22/12): piena 20 su 25, leggera 14 su 18 (misura per differenza con `--senza=animali,effetti`); la pioggia aggiunge 3 disegni.
