class_name TavolozzaCielo
extends RefCounted
## I colori del cielo e della luce secondo l'altezza del sole (Ambiente.alto, −1…1), con una tabella per il mattino
## (alba rosa) e una per la sera (arancio e viola), più il tempo e la stagione. Il cielo la calcola e la scrive in `ora`;
## il mare legge la stessa, così all'orizzonte i due si fondono.

## Colonne: altezza, zenit, orizzonte, orizzonte dalla parte del sole, cintura opposta, luce (sole o luna), energia della luce,
## energia dell'ambiente, esposizione, nube in luce, nube in ombra
const NOTTE := [-1.0, "070d1f", "1c2740", "1c2740", "1c2740", "a6badf", 0.72, 1.15, 1.0, "3a4560", "10172a"]
## Il buio si legge su `-Ambiente.alto`: a −0,3 (le 19) c'è ancora il crepuscolo, a −0,6 (prima notte) resta un filo
## di chiaro dov'è sceso il sole, a −1 è notte fonda.
const MATTINO := [
	NOTTE,
	[-0.6, "0a132c", "1f2c4a", "2c2f50", "1f2c4a", "a2b4e0", 0.66, 1.15, 1.02, "3c4766", "131b32"],
	[-0.3, "18264c", "464474", "c06880", "333f66", "a0aede", 0.5, 1.25, 1.05, "5a5078", "1c2342"],
	[-0.12, "2e4478", "8a6e98", "ff8c96", "5c6090", "b4bcea", 0.2, 1.55, 1.15, "b87890", "333862"],
	[-0.02, "5474b0", "d0a8bc", "ff9c98", "a890bc", "ff9a88", 0, 2.09, 1.2, "ffacac", "6e668e"],
	[0.1, "6490c8", "e4c6c8", "ffb8a8", "bcb0d0", "ffb89c", 0.87, 1.7, 1.1, "ffd0c4", "8e88aa"],
	[0.3, "4a88cc", "c8dcea", "ecdcca", "bcd4ea", "ffe4c4", 1.33, 1.49, 1.0, "fff0e2", "9aaac4"],
	[0.6, "2a68be", "b4d4ee", "c8e0f0", "b4d4ee", "fff2de", 1.43, 1.49, 1.0, "ffffff", "a8b8d0"],
	[1.0, "2462b8", "aed0ec", "c2dcf0", "aed0ec", "fff4e4", 1.43, 1.49, 1.0, "ffffff", "a8b8d0"],
]
const SERA := [
	NOTTE,
	[-0.6, "0b122e", "222a4c", "4a3456", "222a4c", "a2b4e0", 0.66, 1.15, 1.02, "3e4266", "141a32"],
	[-0.3, "1e2858", "54467a", "e0683a", "4a3c6c", "a0aede", 0.5, 1.3, 1.08, "8a5280", "241f46"],
	[-0.12, "283470", "7c548c", "ff6c2c", "6a4e82", "b4b4e4", 0.2, 1.55, 1.15, "c4607a", "34285a"],
	[-0.02, "33427e", "96649a", "ff6a30", "76588e", "ff7a40", 0, 2.09, 1.2, "ff7e5a", "553a70"],
	[0.1, "4670b0", "c8a0a4", "ff9a48", "9c8cb8", "ffa052", 1.15, 1.61, 1.1, "ffb470", "765c88"],
	[0.3, "4484ca", "c4d6e6", "f4cf9e", "b8cce4", "ffd9a8", 1.43, 1.49, 1.0, "ffeacc", "96a0bc"],
	[0.6, "2a68be", "b4d4ee", "cce0ee", "b4d4ee", "fff0da", 1.43, 1.49, 1.0, "ffffff", "a8b8d0"],
	[1.0, "2462b8", "aed0ec", "c2dcf0", "aed0ec", "fff4e4", 1.43, 1.49, 1.0, "ffffff", "a8b8d0"],
]
const NOMI := ["zenit", "orizzonte", "orizzonte_sole", "antisole", "luce", "energia", "ambiente", "esposizione", "nube_luce", "nube_ombra"]
const COPERTURA := {&"sereno": 0.3, &"nuvoloso": 0.62, &"pioggia": 0.92}
const VELATURA := {&"sereno": 0.0, &"nuvoloso": 0.3, &"pioggia": 0.85}  ## quanto il grigio prende il posto del colore

## La tavolozza di adesso: le voci di NOMI più sole_dir, luna_dir, sole_vis, notte, copertura, velatura
static var ora: Dictionary = {}


static func calcola() -> Dictionary:
	var tabella: Array = MATTINO if Ambiente.ora < 0.5 else SERA
	var h := Ambiente.alto
	var i := 0
	while i < tabella.size() - 2 and h > float(tabella[i + 1][0]):
		i += 1
	var a: Array = tabella[i]
	var b: Array = tabella[i + 1]
	var t := clampf(inverse_lerp(a[0], b[0], h), 0.0, 1.0)
	var d := {}
	for k in NOMI.size():
		if a[k + 1] is String:
			d[NOMI[k]] = Color(a[k + 1]).lerp(Color(b[k + 1]), t)
		else:
			d[NOMI[k]] = lerpf(a[k + 1], b[k + 1], t)
	_tempo_e_stagione(d)
	d.sole_dir = Ambiente.sole_dir
	d.luna_dir = Ambiente.luna_dir
	d.sole_vis = smoothstep(-0.07, 0.03, h)
	d.notte = Ambiente.notte_k
	ora = d
	return d


static func _tempo_e_stagione(d: Dictionary) -> void:
	var velo: float = VELATURA.get(Ambiente.tempo, 0.0)
	d.velatura = velo
	# quanto la coltre si apre: solo col cielo coperto, di più d'inverno
	d.squarcio = 0.0 if velo <= 0.0 else (0.9 if Ambiente.stagione == &"inverno" else 0.4)
	d.copertura = COPERTURA.get(Ambiente.tempo, 0.3)
	# inverno più limpido e freddo, estate un filo di foschia calda all'orizzonte
	var tinta: Color = {&"inverno": Color(0.88, 0.95, 1.08), &"estate": Color(1.08, 1.01, 0.88), &"autunno": Color(1.1, 0.97, 0.84), &"primavera": Color(0.97, 1.02, 1.0)}.get(Ambiente.stagione, Color.WHITE)
	d.orizzonte = d.orizzonte * tinta
	d.luce = d.luce * tinta
	# il cielo alto: slavato d'estate, cobalto d'inverno e in primavera
	var cielo: Color = {&"inverno": Color(0.85, 0.92, 1.04), &"estate": Color(1.12, 1.05, 0.98), &"autunno": Color(1.05, 0.98, 0.95), &"primavera": Color(0.92, 1.0, 1.05)}.get(Ambiente.stagione, Color.WHITE)
	d.zenit = d.zenit * cielo
	if velo <= 0.0:
		return
	var sole_alto := smoothstep(-0.05, 0.35, Ambiente.alto)
	for nome: String in ["zenit", "orizzonte", "orizzonte_sole", "antisole", "nube_luce", "nube_ombra", "luce"]:
		var c: Color = d[nome]
		var l := c.get_luminance()
		var grigio := Color(l * 0.95, l, l * 1.06)
		if nome == "zenit":
			grigio = grigio.lerp(d.orizzonte, 0.3 * sole_alto)
		d[nome] = c.lerp(grigio * (1.0 - 0.07 * velo), velo)
	# d'inverno il maltempo lascia passare squarci: più luce e un orizzonte chiaro e caldo, non una coperta grigia
	var inverno := Ambiente.stagione == &"inverno"
	d.energia *= 1.0 - (0.5 if inverno else 0.68) * velo
	if inverno:
		var lama := velo * sole_alto
		d.orizzonte_sole = (d.orizzonte_sole as Color).lerp(Color("f2dcb8"), 0.5 * lama)
		d.luce = (d.luce as Color).lerp(Color("ffe6c0"), 0.6 * lama)
	d.ambiente *= 1.0 + 0.4 * velo
	# piove, ma è giorno: si apre un poco il diaframma, sennò l'arrivo sembra sera
	d.esposizione *= 1.0 + 0.16 * velo * sole_alto
