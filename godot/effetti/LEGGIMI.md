# Effetti

`effetti.tscn` ascolta `Eventi.gesto(nome, posizione)` e `Eventi.passo_nonna`.

- A colpi (una sola riserva, `particelle.gd`; ricette in `famiglie.gd`): `farina taglio secchio_giu secchio_su versa_acqua
  legna mescola vapore zappa semina soffia passo_ghiaia`, più piume e polvere quando reagiscono gli animali.
- Continui, un disegno ciascuno: fumo dei camini col vento, vapore della pentola e del forno, pioggia, schizzi a terra,
  gocce dai cornicioni, polvere al sole, foglie d'autunno.
- `leggera`: quantità ridotte. `calmo`: tutto fermo e spento.
- `tessiture/atlante.png` si rifà con `strumenti/tessiture.py`.
- Punti scritti a mano in `effetti.gd`: comignoli, bordi dei cornicioni, chiome, pentola, brace, forno: se le case o
  l'arredo cambiano vanno aggiornati.

Prova: `SCENA=res://effetti/prova_effetti.tscn animali/prova.sh 640x400 '[…]'`.
