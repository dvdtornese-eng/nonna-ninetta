class_name DisegnoPiatto
extends RefCounted
## Il piatto disegnato delle schede senza foto. Forma, tovaglia e contenuto cambiano con la categoria e gli ingredienti,
## i colori sono quelli della ricetta; il contorno a matita e la scritta «DISEGNO» dicono che non è una foto.
## Tutto finisce in una maglia sola: una chiamata di disegno per scheda, anche in un archivio pieno.

const INCHIOSTRO := Color("3a2a1c")
const CREMA := Color("f7f1e2")
const COCCIO := Color("a85a32")
const PESCI := ["pesce", "polpo", "seppia", "cozze", "triglie", "frutti di mare", "acciugh", "alici", "baccal", "sarde", "scapece", "gamber"]
const ZUPPE := ["zuppa", "minestra", "pignat", "brodo"]
## le lettere di «DISEGNO» a tratti, in una griglia 3×5
const LETTERE := {
	"D": [[0, 0, 0, 5, 2, 5, 3, 4, 3, 1, 2, 0, 0, 0]], "I": [[1.5, 0, 1.5, 5]],
	"S": [[3, 0, 0, 0, 0, 2.5, 3, 2.5, 3, 5, 0, 5]], "E": [[3, 0, 0, 0, 0, 5, 3, 5], [0, 2.5, 2, 2.5]],
	"G": [[3, 0, 0, 0, 0, 5, 3, 5, 3, 2.8, 1.6, 2.8]], "N": [[0, 5, 0, 0, 3, 5, 3, 0]], "O": [[0, 0, 3, 0, 3, 5, 0, 5, 0, 0]],
}

var punti := PackedVector2Array()
var tinte := PackedColorArray()
var facce := PackedInt32Array()

var _colori: Array = []
var _seme := 0


## Che cosa si disegna: zuppa, pasta, pesce, carne, verdura, dolce, pane, fritto, conserva
static func genere(r: Dictionary) -> StringName:
	var cat := str(r.get("categoria", ""))
	var nome := (str(r.get("slug", "")) + " " + str(r.get("titolo", ""))).to_lower()
	var cose := nome
	for i: Variant in r.get("ingredienti", []):
		cose += " " + str((i as Dictionary).get("nome", "")).to_lower()
	if cat == "dolci" or (cat == "feste" and ("dolc" in cose or "zucchero" in cose or "miele" in cose)):
		return &"dolce"
	if cat == "conserve":
		return &"conserva"
	if cat == "pane" or cat == "feste":
		return &"pane"
	if cat == "fritti":
		return &"fritto"
	if ZUPPE.any(func(z: String) -> bool: return z in nome) or cat in ["legumi", "minestre"]:
		return &"zuppa"
	if cat == "pasta":
		return &"pasta"
	if PESCI.any(func(p: String) -> bool: return p in cose):
		return &"pesce"
	return &"carne" if cat == "secondi" else &"verdura"


func _colore(i: int, altrimenti: String) -> Color:
	return Color.from_string(str(_colori[i]), Color(altrimenti)) if i < _colori.size() else Color(altrimenti)


## Riempie la maglia per un riquadro `misura` con il contorno `bordo`
func componi(misura: Vector2, bordo: PackedVector2Array, ricetta: Dictionary, colori: Array) -> void:
	_colori = colori
	_seme = absi(str(ricetta.get("slug", "")).hash())
	var g := genere(ricetta)
	var tovaglia: Color = {&"zuppa": Color("8d9a5b"), &"pasta": Color("2f6f96"), &"pesce": Color("2b8c96"),
		&"carne": Color("8c4a3a"), &"verdura": Color("d9c9a0"), &"dolce": Color("b5607a"), &"pane": Color("c59a5e"),
		&"fritto": Color("41688a"), &"conserva": Color("6d7f4a")}[g]
	_tovaglia(misura, bordo, tovaglia)
	var c := misura / 2.0 + Vector2(0, misura.y * 0.03)
	var r := minf(misura.x * 0.38, misura.y * 0.5)
	match g:
		&"zuppa": _ciotola(c, r)
		&"pasta": _pasta(c, r)
		&"pesce": _pesce(c, r)
		&"carne": _teglia(c, r)
		&"verdura": _verdura(c, r)
		&"dolce": _dolce(c, r)
		&"pane": _cesto(c, r, false)
		&"fritto": _cesto(c, r, true)
		&"conserva": _barattolo(c, r)
	if misura.x >= 100.0 and misura.y >= 80.0:
		_firma(misura)


## Il fondo: la tovaglia con le sue righe
func _tovaglia(misura: Vector2, bordo: PackedVector2Array, base: Color) -> void:
	var primo := punti.size()
	for v in bordo:
		punti.append(v)
		tinte.append(base.lightened(0.08).lerp(base.darkened(0.2), v.y / misura.y))
	for i in range(1, bordo.size() - 1):
		facce.append_array([primo, primo + i, primo + i + 1])
	var passo := maxf(14.0, misura.y / 6.0)
	var y := passo * (0.6 + (_seme % 5) * 0.1)
	while y < misura.y - 12.0:
		_linea([Vector2(3, y), Vector2(misura.x - 3, y)], 1.5, Color(1, 1, 1, 0.13))
		y += passo


## Un poligono convesso pieno, col contorno a matita
func _forma(p: PackedVector2Array, colore: Color, matita := 1.4) -> void:
	var primo := punti.size()
	for v in p:
		punti.append(v)
		tinte.append(colore)
	for i in range(1, p.size() - 1):
		facce.append_array([primo, primo + i, primo + i + 1])
	if matita > 0.0:
		var giro := Array(p)
		giro.append(p[0])
		_linea(giro, matita, Color(INCHIOSTRO, 0.75))


func _ovale(c: Vector2, rx: float, ry: float, colore: Color, matita := 1.4, angolo := 0.0, lati := 24) -> void:
	var p := PackedVector2Array()
	for i in lati:
		var t := TAU * i / lati
		p.append(c + Vector2(cos(t) * rx, sin(t) * ry).rotated(angolo))
	_forma(p, colore, matita)


func _linea(p: Array, spessore: float, colore: Color) -> void:
	for i in p.size() - 1:
		var a: Vector2 = p[i]
		var b: Vector2 = p[i + 1]
		var lungo := (b - a).normalized() * spessore * 0.5
		var n := lungo.orthogonal()
		var primo := punti.size()
		for v: Vector2 in [a - lungo + n, b + lungo + n, b + lungo - n, a - lungo - n]:
			punti.append(v)
			tinte.append(colore)
		facce.append_array([primo, primo + 1, primo + 2, primo, primo + 2, primo + 3])


## Punti sparsi sempre uguali per la stessa ricetta (spirale)
func _sparsi(c: Vector2, rx: float, ry: float, quanti: int) -> Array[Vector2]:
	var esito: Array[Vector2] = []
	for i in quanti:
		var a := i * 2.39996 + (_seme % 628) / 100.0
		var d := sqrt((i + 0.5) / quanti)
		esito.append(c + Vector2(cos(a) * rx, sin(a) * ry) * d)
	return esito


func _ombra(c: Vector2, rx: float, ry: float) -> void:
	_ovale(c, rx, ry, Color(0, 0, 0, 0.22), 0.0)


## Il coccio fondo con i manici, brodo, legumi, foglie e due crostini
func _ciotola(c: Vector2, r: float) -> void:
	# coccio rosso o smaltata (verde, crema): due zuppe vicine non sembrano la stessa
	var coccio: Color = [COCCIO, Color("5f7d5a"), Color("d8c49a")][(_seme / 7) % 3]
	_ombra(c + Vector2(0, r * 0.42), r * 1.12, r * 0.36)
	for x: float in [-1.0, 1.0]:
		_ovale(c + Vector2(x * r * 1.02, -r * 0.08), r * 0.2, r * 0.13, coccio.darkened(0.1))
	var fianco := PackedVector2Array()
	for i in 17:
		var t := PI * i / 16.0
		fianco.append(c + Vector2(cos(t) * r, -r * 0.1 + sin(t) * r * 0.66))
	_forma(fianco, coccio)
	_ovale(c + Vector2(0, -r * 0.1), r, r * 0.42, coccio.lightened(0.18))
	_ovale(c + Vector2(0, -r * 0.08), r * 0.86, r * 0.33, _colore(0, "#d8b36a"))
	var i := 0
	for p in _sparsi(c + Vector2(0, -r * 0.08), r * 0.7, r * 0.25, 16):
		i += 1
		if i % 4 == 0:
			_ovale(p, r * 0.11, r * 0.045, _colore(1, "#3f6b2f"), 1.0, i * 0.7, 10)
		else:
			_ovale(p, r * 0.065, r * 0.05, _colore(2, "#c9a64a").lightened(0.12), 1.0, 0.0, 10)
	for x: float in [-0.3, 0.34]:
		_forma(PackedVector2Array([c + Vector2(x * r, -r * 0.24), c + Vector2((x + 0.19) * r, -r * 0.2), c + Vector2((x + 0.14) * r, -r * 0.04), c + Vector2((x - 0.04) * r, -r * 0.09)]), Color("d79a4e"))
	for x: float in [-0.25, 0.2]:  # il vapore
		var s: Array = []
		for k in 7:
			s.append(c + Vector2(x * r + sin(k * 1.3) * r * 0.07, -r * 0.48 - k * r * 0.085))
		_linea(s, 2.0, Color(1, 1, 1, 0.55))


func _piatto_tondo(c: Vector2, r: float, bordino: Color) -> void:
	_ombra(c + Vector2(0, r * 0.1), r * 1.14, r * 0.66)
	_ovale(c, r * 1.1, r * 0.64, CREMA, 1.6, 0.0, 36)
	_ovale(c, r * 0.96, r * 0.54, bordino, 0.0, 0.0, 36)
	_ovale(c, r * 0.9, r * 0.5, CREMA.darkened(0.04), 0.0, 0.0, 36)


## Piatto largo con il nido di pasta (strisce o orecchiette), il sugo e una foglia
func _pasta(c: Vector2, r: float) -> void:
	_piatto_tondo(c, r, Color("2f6f96"))
	var pasta := Color("f1d27a")
	_ovale(c, r * 0.66, r * 0.34, pasta.darkened(0.12), 0.0)
	if _seme % 2 == 0:
		for p in _sparsi(c, r * 0.5, r * 0.26, 14):
			_ovale(p, r * 0.13, r * 0.085, pasta, 1.2, p.x, 10)
			_ovale(p, r * 0.05, r * 0.03, pasta.darkened(0.16), 0.0, p.x, 8)
	else:
		var i := 0
		for p in _sparsi(c, r * 0.4, r * 0.18, 11):
			i += 1
			var arco: Array = []
			for k in 9:
				var t := i * 1.7 + k * 0.45
				arco.append(p + Vector2(cos(t) * r * 0.24, sin(t) * r * 0.12))
			_linea(arco, maxf(3.0, r * 0.07) + 1.6, Color(INCHIOSTRO, 0.4))
			_linea(arco, maxf(3.0, r * 0.07), pasta)
	for p in _sparsi(c + Vector2(0, -r * 0.04), r * 0.4, r * 0.18, 7):
		_ovale(p, r * 0.08, r * 0.06, _colore(0, "#c8402f"), 1.0, 0.0, 10)
	_foglia(c + Vector2(r * 0.05, -r * 0.08), r * 0.2, -0.5, Color("4f8a3a"))


func _foglia(c: Vector2, lunga: float, angolo: float, colore: Color) -> void:
	var p := PackedVector2Array()
	for k in 7:
		var t := k / 6.0
		p.append(c + Vector2((t - 0.5) * 2.0 * lunga, -sin(t * PI) * lunga * 0.48).rotated(angolo))
	for k in range(5, 0, -1):
		var t := k / 6.0
		p.append(c + Vector2((t - 0.5) * 2.0 * lunga, sin(t * PI) * lunga * 0.48).rotated(angolo))
	_forma(p, colore, 1.0)
	_linea([c - Vector2(lunga, 0).rotated(angolo), c + Vector2(lunga * 0.7, 0).rotated(angolo)], 1.0, colore.darkened(0.3))


## Vassoio ovale col pesce e le fette di limone
func _pesce(c: Vector2, r: float) -> void:
	_ombra(c + Vector2(0, r * 0.1), r * 1.3, r * 0.62)
	_ovale(c, r * 1.26, r * 0.6, CREMA, 1.6, 0.0, 36)
	_ovale(c, r * 1.1, r * 0.48, Color("cfe0df"), 0.0, 0.0, 36)
	var verso := -1.0 if _seme % 2 == 0 else 1.0
	var pelle := _colore(0, "#c9785a")
	_forma(PackedVector2Array([c + Vector2(-verso * r * 0.5, 0), c + Vector2(-verso * r * 0.95, -r * 0.27), c + Vector2(-verso * r * 0.86, 0), c + Vector2(-verso * r * 0.95, r * 0.27)]), pelle.darkened(0.15))
	_ovale(c, r * 0.68, r * 0.27, pelle)
	_ovale(c + Vector2(verso * r * 0.44, -r * 0.06), r * 0.05, r * 0.05, INCHIOSTRO, 0.0, 0.0, 10)
	for k in 3:
		var x := -verso * r * (0.3 - k * 0.2)
		_linea([c + Vector2(x, -r * 0.16), c + Vector2(x + verso * r * 0.08, 0), c + Vector2(x, r * 0.16)], 1.5, pelle.darkened(0.3))
	for x: float in [-0.78, 0.72]:
		var q := c + Vector2(x * r, r * 0.26)
		_ovale(q, r * 0.19, r * 0.14, Color("f3d24a"))
		for k in 6:
			_linea([q, q + Vector2(cos(k * TAU / 6.0) * r * 0.14, sin(k * TAU / 6.0) * r * 0.1)], 1.0, Color("fff5c0"))


## Teglia di coccio con i pezzi arrostiti, le patate e il rosmarino
func _teglia(c: Vector2, r: float) -> void:
	_ombra(c + Vector2(0, r * 0.14), r * 1.24, r * 0.64)
	_ovale(c, r * 1.18, r * 0.62, COCCIO, 1.6, 0.0, 32)
	_ovale(c, r * 1.02, r * 0.5, COCCIO.darkened(0.3), 0.0, 0.0, 32)
	var i := 0
	for p in _sparsi(c, r * 0.78, r * 0.34, 9):
		i += 1
		if i % 2 == 0:
			_ovale(p, r * 0.17, r * 0.13, Color("e3b75e"), 1.3, i, 8)
		else:
			_ovale(p, r * 0.22, r * 0.15, _colore(0, "#8a5a3a"), 1.3, i * 0.8, 9)
			_linea([p + Vector2(-r * 0.1, 0), p + Vector2(r * 0.08, -r * 0.05)], 2.0, Color(1, 0.85, 0.6, 0.6))
	for k in 6:
		var p := c + Vector2(-r * 0.3 + k * r * 0.1, r * 0.12 - k * r * 0.05)
		_linea([p, p + Vector2(r * 0.02, -r * 0.14)], 2.0, Color("3f6b2f"))
		_linea([p, p + Vector2(r * 0.1, -r * 0.02)], 2.0, Color("4f7a3a"))


## Piatto con fette, foglie e ortaggi a pezzi
func _verdura(c: Vector2, r: float) -> void:
	_piatto_tondo(c, r, Color("6f8a4a"))
	var i := 0
	for p in _sparsi(c, r * 0.62, r * 0.3, 13):
		i += 1
		match (i + _seme) % 3:
			0: _foglia(p, r * 0.2, i * 1.1, _colore(0, "#6f8a4a"))
			1:
				_ovale(p, r * 0.15, r * 0.11, _colore(1, "#c8402f"), 1.2, 0.0, 14)
				_ovale(p, r * 0.07, r * 0.05, _colore(1, "#c8402f").lightened(0.35), 0.0, 0.0, 10)
			_: _ovale(p, r * 0.16, r * 0.06, _colore(2, "#d9a05b"), 1.2, i * 0.9, 10)


## L'alzata con i dolcetti lucidi
func _dolce(c: Vector2, r: float) -> void:
	_ombra(c + Vector2(0, r * 0.66), r * 0.62, r * 0.16)
	_forma(PackedVector2Array([c + Vector2(-r * 0.14, r * 0.2), c + Vector2(r * 0.14, r * 0.2), c + Vector2(r * 0.4, r * 0.66), c + Vector2(-r * 0.4, r * 0.66)]), CREMA.darkened(0.06))
	_ovale(c + Vector2(0, r * 0.2), r * 1.15, r * 0.34, CREMA, 1.6, 0.0, 36)
	var pasta := _colore(0, "#d89a3e")
	var dove := [Vector2(-0.5, 0.04), Vector2(0.02, -0.04), Vector2(0.54, 0.05), Vector2(-0.24, 0.2), Vector2(0.3, 0.2)]
	for d: Vector2 in dove:
		var q := c + d * r
		if _seme % 3 == 0:  # pallette col miele e i confettini
			for k in 6:
				var p := q + Vector2(cos(k * 1.05) * r * 0.12, sin(k * 1.05) * r * 0.07)
				_ovale(p, r * 0.08, r * 0.075, pasta, 1.0, 0.0, 10)
				_ovale(p + Vector2(-2, -2), 1.6, 1.6, [Color("fff5f0"), Color("d9486a"), Color("5a9ac0")][k % 3], 0.0, 0.0, 6)
		else:  # pasticciotti
			_ovale(q + Vector2(0, r * 0.04), r * 0.26, r * 0.15, pasta.darkened(0.2))
			_ovale(q - Vector2(0, r * 0.03), r * 0.25, r * 0.13, pasta)
			_ovale(q - Vector2(r * 0.07, r * 0.07), r * 0.09, r * 0.03, Color(1, 0.96, 0.8, 0.75), 0.0, -0.3, 10)


## Il cesto intrecciato con il tovagliolo: pagnotte, o frittelle dorate
func _cesto(c: Vector2, r: float, fritto: bool) -> void:
	_ombra(c + Vector2(0, r * 0.48), r * 1.14, r * 0.3)
	_ovale(c, r * 1.1, r * 0.34, Color("7d5326"))
	_ovale(c, r * 0.98, r * 0.28, CREMA)
	var pane := _colore(0, "#d9a05b")
	if fritto:
		var i := 0
		for p in _sparsi(c + Vector2(0, -r * 0.16), r * 0.72, r * 0.24, 11):
			i += 1
			_ovale(p, r * 0.2, r * 0.17, pane.darkened(0.04 * (i % 3)), 1.3, i, 9)
			_ovale(p - Vector2(r * 0.06, r * 0.06), r * 0.06, r * 0.03, Color(1, 0.93, 0.7, 0.7), 0.0, -0.4, 8)
	else:
		for d: Vector2 in [Vector2(-0.45, -0.14), Vector2(0.45, -0.12), Vector2(0.0, -0.22)]:
			var q := c + d * r
			_ovale(q, r * 0.42, r * 0.27, pane.darkened(0.1))
			_ovale(q - Vector2(0, r * 0.04), r * 0.35, r * 0.2, pane.lightened(0.1), 0.0)
			for k: float in [-0.14, 0.04, 0.2]:
				_linea([q + Vector2(k - 0.06, -0.13) * r, q + Vector2(k + 0.06, 0.02) * r], 2.5, pane.darkened(0.3))
	var sponda := PackedVector2Array()
	for i in 13:
		var t := PI * i / 12.0
		sponda.append(c + Vector2(cos(t) * r * 1.1, sin(t) * r * 0.34))
	for i in range(12, -1, -1):
		var t := PI * i / 12.0
		sponda.append(c + Vector2(cos(t) * r * 0.92, r * 0.34 + sin(t) * r * 0.24))
	for i in 12:  # la sponda non è convessa: si riempie a spicchi
		_forma(PackedVector2Array([sponda[i], sponda[i + 1], sponda[24 - i], sponda[25 - i]]), Color("b07c3c").darkened(0.14 * (i % 2)), 1.0)


## Il barattolo di vetro col tappo di stoffa e l'etichetta
func _barattolo(c: Vector2, r: float) -> void:
	_ombra(c + Vector2(0, r * 0.68), r * 0.78, r * 0.18)
	var vetro := PackedVector2Array()
	for v: Vector2 in [Vector2(-0.46, -0.56), Vector2(0.46, -0.56), Vector2(0.62, -0.38), Vector2(0.62, 0.56), Vector2(0.48, 0.68), Vector2(-0.48, 0.68), Vector2(-0.62, 0.56), Vector2(-0.62, -0.38)]:
		vetro.append(c + v * r)
	_forma(vetro, Color(0.85, 0.94, 0.9, 0.75), 1.6)
	var i := 0
	for p in _sparsi(c + Vector2(0, r * 0.14), r * 0.5, r * 0.46, 18):
		i += 1
		_ovale(p, r * 0.12, r * (0.09 if i % 3 else 0.17), _colore(i % 2, "#c8402f" if i % 2 else "#5b7a2a"), 1.0, i * 0.8, 10)
	_linea([c + Vector2(-0.48, -0.3) * r, c + Vector2(-0.48, 0.45) * r], 3.0, Color(1, 1, 1, 0.55))
	_forma(PackedVector2Array([c + Vector2(-0.3, 0.06) * r, c + Vector2(0.3, 0.06) * r, c + Vector2(0.3, 0.38) * r, c + Vector2(-0.3, 0.38) * r]), CREMA)
	_linea([c + Vector2(-0.18, 0.22) * r, c + Vector2(0.18, 0.22) * r], 2.0, Color(INCHIOSTRO, 0.6))
	_forma(PackedVector2Array([c + Vector2(-0.44, -0.8) * r, c + Vector2(0.44, -0.8) * r, c + Vector2(0.64, -0.5) * r, c + Vector2(-0.64, -0.5) * r]), Color("c8402f"))
	for x: float in [-0.3, 0.0, 0.3]:
		_linea([c + Vector2(x * 0.8, -0.78) * r, c + Vector2(x * 1.25, -0.52) * r], 2.0, Color(1, 1, 1, 0.6))


## La targhetta «DISEGNO» nell'angolo, a tratti dentro la stessa maglia
func _firma(misura: Vector2) -> void:
	var u := 1.5  # punti per quadretto
	var parola := "DISEGNO"
	var lunga := parola.length() * 4.6 * u
	var da := Vector2(misura.x - lunga - 10.0, misura.y - 5.0 * u - 9.0)
	_forma(PackedVector2Array([da + Vector2(-5, -4), da + Vector2(lunga + 2, -4), da + Vector2(lunga + 2, 5.0 * u + 4), da + Vector2(-5, 5.0 * u + 4)]), Color(CREMA, 0.93), 0.0)
	for n in parola.length():
		for tratto: Array in LETTERE[parola[n]]:
			var p: Array = []
			for k in range(0, tratto.size(), 2):
				p.append(da + Vector2(n * 4.6 + float(tratto[k]), float(tratto[k + 1])) * u)
			_linea(p, 1.2, INCHIOSTRO)
