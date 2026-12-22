class_name Grandezza
extends RefCounted
## La grandezza del testo scelta in Impostazioni (`ninetta-pref`, voce «testo»): vale per il pannello e il fumetto.
## Si fa un tema con le sole misure dei caratteri, ingrandite: colori e forme restano quelli di tema.tres.

const SCELTE := [["normale", "Normale"], ["grande", "Grande"], ["molto", "Molto grande"]]
const FATTORI := {"normale": 1.0, "grande": 1.18, "molto": 1.35}
const SCHEDE_AL_PIU := 1.15  ## le quattro schede stanno in 320 punti: oltre così non ci starebbero


static func fattore() -> float:
	return FATTORI.get(str(Preferenze.scelte.get("testo", "normale")), 1.0)


## null con la grandezza normale
static func tema(base: Theme, k: float) -> Theme:
	if is_equal_approx(k, 1.0):
		return null
	var t := Theme.new()
	t.default_font_size = roundi(base.default_font_size * k)
	for tipo in base.get_font_size_type_list():
		var q := minf(k, SCHEDE_AL_PIU) if tipo == "Scheda" else k
		for nome in base.get_font_size_list(tipo):
			t.set_font_size(nome, tipo, roundi(base.get_font_size(nome, tipo) * q))
	for tipo: StringName in [&"Label", &"Button"]:
		t.set_font_size(&"font_size", tipo, roundi(base.default_font_size * k if tipo == &"Label" else 15.0 * k))
	return t
