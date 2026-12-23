extends RefCounted
## Le piante basse fatte in codice: i vasi di terracotta lungo il muro di casa, con gerani pieni (rossi, rosa,
## bianchi, salmone) e qualche basilico, e le agavi. Ogni foglia di geranio è una foglia sua, a coppa; ogni ombrella
## è fatta di fiorellini a cinque petali veri.

const C := preload("res://mondo/verde/costruttore.gd")
const Verdure := preload("res://mondo/verde/verdure.gd")

const FOGLIA := Vector2i(1, 3) ## la foglia tonda smerlata di orto.webp
## colori in lineare (moltiplicano la tessitura): rosso, rosso, rosa, bianco, salmone
const COLORI: Array[Color] = [Color(0.55, 0.012, 0.012), Color(0.62, 0.02, 0.01), Color(0.78, 0.16, 0.32), Color(0.9, 0.86, 0.8), Color(0.82, 0.22, 0.1)]
## dove stanno i vasi di basilico (accanto ai gerani), in x e z
const BASILICO: Array[Vector2] = [Vector2(-2.05, -3.15), Vector2(4.2, -3.1), Vector2(-8.55, -3.1)]
const TERRA := 0.215 ## m: il pelo della terra nel vaso
## il profilo del vaso dal basso: [raggio, quota] di ogni gradino (i punti doppi fanno lo spigolo), e il suo colore
const COCCIO := Color(0.66, 0.46, 0.34) ## spento: quello carico, al sole caldo, veniva arancione di plastica
const PROFILO: Array[Array] = [
	[Vector2(0.108, 0.0), Vector2(0.155, 0.198), Color(0.55, 0.37, 0.27), COCCIO], # il fianco
	[Vector2(0.155, 0.198), Vector2(0.181, 0.204), COCCIO, COCCIO], # sotto l'orlo
	[Vector2(0.181, 0.204), Vector2(0.180, 0.240), Color(0.70, 0.50, 0.37), Color(0.73, 0.54, 0.40)], # l'orlo
	[Vector2(0.180, 0.240), Vector2(0.160, 0.248), Color(0.76, 0.58, 0.44), Color(0.70, 0.51, 0.38)],
	[Vector2(0.160, 0.248), Vector2(0.148, TERRA), Color(0.44, 0.29, 0.20), Color(0.32, 0.21, 0.15)], # dentro
]


static func aggiungi(maglie: Dictionary, leggera: bool) -> void:
	var caso := RandomNumberGenerator.new()
	caso.seed = 41
	var vasi: Array[Transform3D] = []
	vasi.assign(maglie["geranio_vaso"][1])
	# ogni pianta per conto suo, nel posto del suo vaso: cinque colori in giro
	var verde := C.new()
	for i in vasi.size():
		_geranio(verde, caso, vasi[i], COLORI[i % COLORI.size()], leggera)
	var basilico: Array[Transform3D] = []
	for q in BASILICO:
		var y: float = vasi[0].origin.y
		var vicino := 1e9
		for x in vasi: # la quota è quella del vaso più vicino: il lastricato non è piano
			var d := Vector2(x.origin.x, x.origin.z).distance_to(q)
			if d < vicino:
				vicino = d
				y = x.origin.y
		var posto := Transform3D(Basis(Vector3.UP, caso.randf() * TAU), Vector3(q.x, y, q.y))
		basilico.append(posto)
		Verdure.pianta("basilico", posto.origin + Vector3(0, TERRA - 0.02, 0), caso, verde, C.new(), false)
	var uno: Array[Transform3D] = [Transform3D.IDENTITY]
	maglie["geranio_pianta"] = [verde.maglia(), uno]
	maglie["geranio_vaso"] = [_vaso(10 if leggera else 16), vasi + basilico]


## Il vaso di coccio col bordo grosso e la terra dentro (colore nel vertice, per il materiale `frutti`)
static func _vaso(lati: int) -> ArrayMesh:
	var st := C.new()
	for g: Array in PROFILO:
		var da: Vector2 = g[0]
		var a: Vector2 = g[1]
		var passo := a - da
		var dentro := a.y < da.y
		var base := st.v.size()
		for i in lati + 1:
			var fuori := Vector3(cos(i * TAU / lati), 0, sin(i * TAU / lati))
			var normale := fuori * passo.y - Vector3.UP * passo.x
			if dentro:
				normale = -fuori + Vector3.UP * 0.6
			for k in 2:
				var p: Vector2 = da if k == 0 else a
				var c: Color = g[2 + k]
				c.a = 0.95
				st.vertice(fuori * p.x + Vector3.UP * p.y, normale, C.BIANCO, c)
		for i in lati:
			var q := base + i * 2
			st.idx.append_array(PackedInt32Array([q, q + 2, q + 3, q, q + 3, q + 1]))
	var terra := Color(0.24, 0.16, 0.10, 1.0) # alfa 1: lo shader ci mette le zolle
	var centro := st.vertice(Vector3(0, TERRA + 0.012, 0), Vector3.UP, C.BIANCO, terra)
	for i in lati:
		st.vertice(Vector3(cos(i * TAU / lati) * 0.15, TERRA, sin(i * TAU / lati) * 0.15), Vector3.UP, C.BIANCO, terra)
	for i in lati:
		st.triangolo(centro, centro + 1 + i, centro + 1 + (i + 1) % lati)
	return st.maglia()


static func _geranio(st: C, caso: RandomNumberGenerator, vaso: Transform3D, colore: Color, leggera: bool) -> void:
	var p := vaso.origin + Vector3(0, TERRA, 0)
	var scala := vaso.basis.get_scale().x
	var foglia := Verdure.cella(FOGLIA)
	var quante := 22 if leggera else 34
	for i in quante: # la cupola di foglie tonde, che trabocca dal vaso
		var a := i * 2.39996 + caso.randf_range(-0.3, 0.3)
		var d := sqrt((i + 0.5) / quante) # 0 al centro, 1 all'orlo
		var fuori := Vector3(cos(a), 0, sin(a))
		var su := 0.15 * (1.0 - d * d) + caso.randf_range(0.005, 0.06)
		var da := p + (fuori * d * 0.135 + Vector3(0, su, 0)) * scala
		var verso := fuori + Vector3.UP * caso.randf_range(-0.15, 0.75)
		var lungo := caso.randf_range(0.095, 0.135) * scala * (1.25 if leggera else 1.0)
		var luce := caso.randf_range(0.62, 1.0) * (0.8 + 0.2 * (1.0 - d))
		st.foglia_curva(da, verso, lungo, lungo * 1.05, foglia, Color(luce * 0.68, luce * 0.8, luce * 0.5), 0.22, 0.24, 2)
	var bianco := Rect2(Vector2(Verdure.BIANCO_FOGLIE) * 0.25 + Vector2(0.12, 0.12), Vector2(0.004, 0.004))
	var ombrelle := caso.randi_range(5, 6)
	for i in ombrelle:
		var a := i * TAU / ombrelle + caso.randf()
		var d := 0.0 if i == 0 else caso.randf_range(0.08, 0.17)
		var fuori := Vector3(cos(a), 0, sin(a))
		var cima := p + (fuori * d + Vector3(0, caso.randf_range(0.21, 0.30) - d * 0.45, 0)) * scala
		var base := p + (fuori * d * 0.3 + Vector3(0, 0.05, 0)) * scala
		for lato: Vector3 in [Vector3(0.0045, 0, 0), Vector3(0, 0, 0.0045)]:
			st.carta((base + cima) * 0.5, lato, (cima - base) * 0.5, fuori + Vector3.UP, bianco, Color(0.12, 0.2, 0.035))
		var asse := (Vector3.UP + fuori * d * 3.0).normalized()
		_ombrella(st, caso, cima, asse, 0.058 * scala, colore, 9 if leggera else 13, bianco)


## Una palla schiacciata di fiorellini intorno a `asse`: ognuno ha cinque petali, il cuore più scuro
static func _ombrella(st: C, caso: RandomNumberGenerator, c: Vector3, asse: Vector3, raggio: float, colore: Color, quanti: int, bianco: Rect2) -> void:
	var lato := asse.cross(Vector3.RIGHT if absf(asse.x) < 0.9 else Vector3.BACK).normalized()
	var altro := asse.cross(lato)
	var uv := bianco.position
	for i in quanti:
		var a := i * 2.39996 + caso.randf() * 0.5
		var d := sqrt((i + 0.5) / quanti)
		var verso := (asse * (1.0 - d * d * 0.8) + (lato * cos(a) + altro * sin(a)) * d).normalized()
		var centro := c + verso * raggio * Vector3(1.0, 0.72, 1.0)
		var x := verso.cross(altro if absf(verso.dot(altro)) < 0.9 else lato).normalized()
		var y := verso.cross(x)
		var r := raggio * (0.46 if quanti > 10 else 0.56)
		var luce := caso.randf_range(0.72, 1.18)
		var tinta := Color(minf(colore.r * luce, 1.0), minf(colore.g * luce, 1.0), minf(colore.b * luce, 1.0))
		var cuore := st.vertice(centro, verso, uv, tinta.darkened(0.45))
		var giro := caso.randf() * TAU
		for k in 5:
			var g := giro + k * TAU / 5.0
			var sx := x * cos(g - 0.52) + y * sin(g - 0.52)
			var dx := x * cos(g + 0.52) + y * sin(g + 0.52)
			var q := st.vertice(centro + sx * r + verso * r * 0.25, verso, uv, tinta)
			st.vertice(centro + dx * r + verso * r * 0.25, verso, uv, tinta.lightened(0.08))
			st.triangolo(cuore, q, q + 1)


## Un'agave di raggio 0,7 m: foglie carnose a doccia, verde azzurro col filo chiaro, in punta la spina bruna.
## Colore nel vertice (materiale `frutti`)
static func agave(leggera: bool) -> ArrayMesh:
	var caso := RandomNumberGenerator.new()
	caso.seed = 53
	var st := C.new()
	var quante := 16 if leggera else 27
	var tratti := 3 if leggera else 5
	for i in quante: # dal cuore dritto alle foglie vecchie, quasi sdraiate
		var f := (i + 0.5) / quante
		var a := i * 2.39996 + caso.randf_range(-0.2, 0.2)
		var fuori := Vector3(cos(a), 0, sin(a))
		var alzata := lerpf(1.45, 0.16, sqrt(f)) + caso.randf_range(-0.08, 0.08)
		var asse := fuori * cos(alzata) + Vector3.UP * sin(alzata)
		var lato := fuori.cross(Vector3.UP).normalized()
		var sopra := lato.cross(asse).normalized()
		if sopra.y < 0.0:
			sopra = -sopra
		var lunga := lerpf(0.42, 0.74, sqrt(f)) * caso.randf_range(0.85, 1.15)
		var larga := lunga * caso.randf_range(0.20, 0.25)
		var verde := Color(0.38, 0.50, 0.45).lerp(Color(0.52, 0.62, 0.50), 1.0 - f)
		var base := st.v.size()
		for k in tratti + 1:
			var t := float(k) / tratti
			# larga a un terzo, poi si affila; in punta ripiega un poco all'insù
			var w := larga * (0.62 + 1.5 * t - 2.1 * t * t) * (1.0 if k < tratti else 0.0)
			var q := fuori * 0.04 + asse * lunga * t + Vector3.UP * lunga * t * t * 0.16
			var bordo := Color(0.68, 0.70, 0.50, 0.7)
			var mezzo := verde.darkened(0.22 * (1.0 - t))
			mezzo.a = 0.62
			st.vertice(q - lato * w + sopra * w * 0.55, sopra + lato * 0.8, C.BIANCO, bordo)
			st.vertice(q, sopra, C.BIANCO, mezzo)
			st.vertice(q + lato * w + sopra * w * 0.55, sopra - lato * 0.8, C.BIANCO, bordo)
		for k in tratti:
			for c in 2:
				var q := base + k * 3 + c
				st.idx.append_array(PackedInt32Array([q, q + 1, q + 4]))
				if k < tratti - 1:  # in punta i tre vertici coincidono
					st.idx.append_array(PackedInt32Array([q, q + 4, q + 3]))
		var punta := fuori * 0.04 + asse * lunga + Vector3.UP * lunga * 0.16
		var verso := (asse + Vector3.UP * 0.3).normalized()
		var spina := Color(0.26, 0.13, 0.06, 0.5)
		var s := st.vertice(punta - verso * 0.025 - lato * 0.008, sopra, C.BIANCO, spina)
		st.vertice(punta - verso * 0.025 + lato * 0.008, sopra, C.BIANCO, spina)
		st.vertice(punta + verso * 0.04, sopra, C.BIANCO, spina)
		st.triangolo(s, s + 1, s + 2)
	return st.maglia()
