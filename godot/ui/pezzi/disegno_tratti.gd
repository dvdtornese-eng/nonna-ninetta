class_name DisegnoTratti
extends RefCounted
## La base del disegno del piatto: la maglia (una chiamata di disegno per scheda), le forme piene col contorno a
## matita, la tovaglia e la scritta «DISEGNO». La usano disegno_forno.gd, disegno_piatto.gd e disegno_cose.gd.

const INCHIOSTRO := Color("3a2a1c")
const CREMA := Color("f7f1e2")
const COCCIO := Color("a85a32")
## le lettere di «DISEGNO» a tratti, in una griglia 3×5
const LETTERE := {
	"D": [[0, 0, 0, 5, 2, 5, 3, 4, 3, 1, 2, 0, 0, 0]], "I": [[0, 0, 0, 5]],
	"S": [[3, 0, 0, 0, 0, 2.5, 3, 2.5, 3, 5, 0, 5]], "E": [[3, 0, 0, 0, 0, 5, 3, 5], [0, 2.5, 2, 2.5]],
	"G": [[3, 0, 0, 0, 0, 5, 3, 5, 3, 2.8, 1.6, 2.8]], "N": [[0, 5, 0, 0, 3, 5, 3, 0]], "O": [[0, 0, 3, 0, 3, 5, 0, 5, 0, 0]],
}

var punti := PackedVector2Array()
var tinte := PackedColorArray()
var facce := PackedInt32Array()

var _colori: Array = []
var _cose: Array[StringName] = []
var _nome: PackedStringArray = []
var _seme := 0


func _colore(i: int, altrimenti: String) -> Color:
	return Color.from_string(str(_colori[i]), Color(altrimenti)) if i < _colori.size() else Color(altrimenti)


## La n-esima cosa della ricetta fra quelle non escluse, girando; `altrimenti` se non ce n'è
func _cosa(n: int, altrimenti: StringName, escluse: Array = []) -> StringName:
	var buone := _cose.filter(func(x: StringName) -> bool: return not escluse.has(x))
	return buone[n % buone.size()] if not buone.is_empty() else altrimenti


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
		linea([Vector2(3, y), Vector2(misura.x - 3, y)], 1.5, Color(1, 1, 1, 0.13))
		y += passo


## Un poligono convesso pieno, col contorno a matita
func forma(p: PackedVector2Array, colore: Color, matita := 1.4) -> void:
	var primo := punti.size()
	for v in p:
		punti.append(v)
		tinte.append(colore)
	for i in range(1, p.size() - 1):
		facce.append_array([primo, primo + i, primo + i + 1])
	if matita > 0.0:
		var giro := Array(p)
		giro.append(p[0])
		linea(giro, matita, Color(INCHIOSTRO, 0.75))


func ovale(c: Vector2, rx: float, ry: float, colore: Color, matita := 1.4, angolo := 0.0, lati := 24) -> void:
	var p := PackedVector2Array()
	for i in lati:
		var t := TAU * i / lati
		p.append(c + Vector2(cos(t) * rx, sin(t) * ry).rotated(angolo))
	forma(p, colore, matita)


func linea(p: Array, spessore: float, colore: Color) -> void:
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
func sparsi(c: Vector2, rx: float, ry: float, quanti: int) -> Array[Vector2]:
	var esito: Array[Vector2] = []
	for i in quanti:
		var a := i * 2.39996 + (_seme % 628) / 100.0
		var d := sqrt((i + 0.5) / quanti)
		esito.append(c + Vector2(cos(a) * rx, sin(a) * ry) * d)
	return esito


func _ombra(c: Vector2, rx: float, ry: float) -> void:
	ovale(c, rx, ry, Color(0, 0, 0, 0.22), 0.0)


func _piatto_tondo(c: Vector2, r: float, bordino: Color) -> void:
	_ombra(c + Vector2(0, r * 0.1), r * 1.14, r * 0.66)
	ovale(c, r * 1.1, r * 0.64, CREMA, 1.6, 0.0, 36)
	ovale(c, r * 0.96, r * 0.54, bordino, 0.0, 0.0, 36)
	ovale(c, r * 0.9, r * 0.5, CREMA.darkened(0.04), 0.0, 0.0, 36)


func foglia(c: Vector2, lunga: float, angolo: float, colore: Color) -> void:
	var p := PackedVector2Array()
	for k in 7:
		var t := k / 6.0
		p.append(c + Vector2((t - 0.5) * 2.0 * lunga, -sin(t * PI) * lunga * 0.48).rotated(angolo))
	for k in range(5, 0, -1):
		var t := k / 6.0
		p.append(c + Vector2((t - 0.5) * 2.0 * lunga, sin(t * PI) * lunga * 0.48).rotated(angolo))
	forma(p, colore, 1.0)
	linea([c - Vector2(lunga, 0).rotated(angolo), c + Vector2(lunga * 0.7, 0).rotated(angolo)], 1.0, colore.darkened(0.3))


## La targhetta «DISEGNO» nell'angolo, a tratti dentro la stessa maglia
## Quanti quadretti occupa una lettera, spazio compreso: la I è un'asta sola, col passo delle altre si leggeva «DI SEGNO»
static func avanzo(lettera: String) -> float:
	var larga := 0.0
	for tratto: Array in LETTERE.get(lettera, []):
		for k in range(0, tratto.size(), 2):
			larga = maxf(larga, float(tratto[k]))
	return larga + 1.6


func _firma(misura: Vector2) -> void:
	var u := 1.5  # punti per quadretto
	var parola := "DISEGNO"
	var lunga := 0.0
	for c in parola:
		lunga += avanzo(c) * u
	var da := Vector2(misura.x - lunga - 10.0, misura.y - 5.0 * u - 9.0)
	forma(PackedVector2Array([da + Vector2(-5, -4), da + Vector2(lunga + 2, -4), da + Vector2(lunga + 2, 5.0 * u + 4), da + Vector2(-5, 5.0 * u + 4)]), Color(CREMA, 0.93), 0.0)
	var x := 0.0
	for n in parola.length():
		for tratto: Array in LETTERE[parola[n]]:
			var p: Array = []
			for k in range(0, tratto.size(), 2):
				p.append(da + Vector2(x + float(tratto[k]), float(tratto[k + 1])) * u)
			linea(p, 1.2, INCHIOSTRO)
		x += avanzo(parola[n])
