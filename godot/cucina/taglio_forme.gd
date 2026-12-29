extends RefCounted
## Come sono fatte, dentro e fuori, le cose che si tagliano. Ogni cosa sta sdraiata sul tagliere lungo x ed è
## divisa in FETTE: corpi tondi (ortaggi, frutta, carne, pesce, sfoglia arrotolata), lastre e dolci a strati,
## funghi e carciofi (la fetta ne mostra la sagoma), mucchi di cose piccole che diventano trito.
## I colori stanno nei vertici: tutto il tagliere è un disegno solo. Fuori, il colore di ogni vertice viene da
## funzioni continue (rumore, onde): un colore per spicchio o per quadro, da vicino, erano fasce e quadretti.

const Cibo := preload("res://cucina/cibo.gd")

const FETTE := 18
const SPICCHI := 30
const FINI := 3  ## passi di buccia per spicchio: la pelle è tre volte più fitta delle facce tagliate
const FILE := 4  ## e passi per il lungo dentro ogni fetta
const ANELLI := [0.0, 0.28, 0.47, 0.56, 0.73, 0.82, 0.91, 1.0]  ## le corone della faccia, dal cuore alla buccia
const SEME := Color("f6dc92")

## gli occhi della patata: [quanto lungo la cosa (-0,5…0,5), angolo]
const OCCHI := [[-0.34, 1.25], [-0.16, 2.35], [0.02, 0.85], [0.21, 1.95], [0.34, 1.35], [-0.27, 0.45], [0.11, 2.85], [0.39, 0.55]]

enum {TONDA, LUNGA, FOGLIE, PEZZO, ROTOLO, STRATI, SAGOMA, MUCCHIO, RICCI}

## nome: [forma, lunghezza, raggio, buccia, polpa, cuore, largo, alto]
## `largo` e `alto` moltiplicano il raggio (per gli STRATI `alto` è lo spessore in metri)
const COSE := {
	&"cipolla": [TONDA, 0.14, 0.062, "b06a3a", "f2e9dc", "c9a8c8"],
	&"pomodoro": [TONDA, 0.13, 0.058, "b3261a", "e0553a", "f2a04a"],
	&"aglio": [TONDA, 0.1, 0.038, "e9e0d2", "f7f1df", "e8dfb8"],
	&"patata": [TONDA, 0.15, 0.05, "a9824f", "ecd998", "e6cf85"],
	&"peperone": [TONDA, 0.16, 0.055, "b8281c", "d9552e", "f0d79a"],
	&"peperone_giallo": [TONDA, 0.16, 0.055, "e3ac12", "f2c83a", "f7e6a8"],
	&"mela": [TONDA, 0.11, 0.056, "a92a1c", "f3e9c4", "e9dcab"],
	&"cotogna": [TONDA, 0.12, 0.054, "d4ab24", "efdfa2", "e2cd84"],
	&"arancia": [TONDA, 0.11, 0.054, "e47a12", "f49c1c", "f8e3b4"],
	&"limone": [TONDA, 0.13, 0.043, "e6c81c", "efdf6a", "f7f1cc"],
	&"fico": [TONDA, 0.09, 0.04, "58344f", "eee0c8", "b0414c"],
	&"noce_verde": [TONDA, 0.09, 0.04, "55742a", "efe6c4", "a98450"],
	&"zucca": [TONDA, 0.16, 0.074, "c97a22", "f29620", "f7bd52"],
	&"ortaggio": [LUNGA, 0.18, 0.045, "7c8f36", "e9e3b4", "d5cd90"],
	&"zucchina": [LUNGA, 0.23, 0.034, "3f6b28", "e8e6b8", "cfd68f"],
	&"carota": [LUNGA, 0.2, 0.026, "d8711f", "ee9436", "f4b660"],
	&"melanzana": [LUNGA, 0.21, 0.048, "3b1c43", "ece3c0", "d6c795"],
	&"cetriolo": [LUNGA, 0.17, 0.028, "2c521e", "dbe8b2", "b9d283"],
	&"cardo": [LUNGA, 0.24, 0.036, "a4b784", "e2e8c6", "c3d09e"],
	&"polpo": [LUNGA, 0.22, 0.036, "8c3c50", "f2e8e0", "e8d5d0"],
	&"cicoria": [FOGLIE, 0.24, 0.042, "3e6b2a", "8fb155", "d8e2ae"],
	&"insalata": [FOGLIE, 0.23, 0.046, "6f9f30", "b9d873", "ecf2cc"],
	&"spinaci": [FOGLIE, 0.22, 0.042, "1f3f19", "3c6a27", "7ca455"],
	&"cavolo": [FOGLIE, 0.22, 0.05, "35553c", "6f9466", "c7dab6"],
	&"verza": [TONDA, 0.15, 0.066, "5f8c46", "d3e4a8", "eef2d0"],  # il cespo tondo: a mazzo di foglie pareva un cilindro
	&"baccala": [PEZZO, 0.23, 0.042, "8a9491", "ede4cc", "dccfae", 1.65, 0.45],
	&"pesce": [PEZZO, 0.22, 0.038, "6f8592", "f1e2d5", "e3c8b6", 1.25, 0.72],
	&"carne": [PEZZO, 0.2, 0.048, "8c322b", "ab403a", "94302e", 1.25, 0.72],
	&"carne_cotta": [PEZZO, 0.2, 0.048, "7a4c30", "c79f86", "b98c74", 1.15, 0.8],
	&"seppia": [PEZZO, 0.18, 0.05, "d9d2cc", "f4efe8", "e7ddd2", 1.15, 0.36],
	&"salume": [PEZZO, 0.2, 0.038, "8e3428", "b24a3c", "f1e3d2", 1.25, 0.62],
	&"pollo": [PEZZO, 0.18, 0.047, "e6a988", "ecb9a6", "d98f7c", 1.15, 0.78],  # una coscia, con l'osso in cima
	&"rigaglie": [PEZZO, 0.15, 0.033, "5e241f", "8c3830", "70261f", 1.3, 0.62],
	&"sfoglia": [ROTOLO, 0.2, 0.038, "f0d996", "efd385", "c99f48", 1.4, 0.62],
	&"sfoglia_verde": [ROTOLO, 0.2, 0.038, "9dba62", "86a846", "486c22", 1.4, 0.62],
	&"pasta_cruda": [STRATI, 0.22, 0.055, "e8cd8c", "f2dfaa", "f5e6bc", 1.25, 0.013],
	&"cotognata": [STRATI, 0.2, 0.05, "8a2f12", "a9431a", "bb561f", 1.2, 0.022],
	&"cialda": [STRATI, 0.2, 0.048, "e6d6b0", "f5ecd4", "f9f3e0", 1.2, 0.009],
	&"biscotto": [STRATI, 0.22, 0.042, "ac6c2a", "efd596", "c98c3c", 1.2, 0.046],
	&"torta": [STRATI, 0.2, 0.1, "b9772c", "f2e2b6", "cb8b38", 1.0, 0.044],
	&"fungo": [SAGOMA, 0.2, 0.049, "84522a", "efe4c6", "c4a272"],
	&"carciofo": [SAGOMA, 0.2, 0.048, "55722f", "cdd08c", "efe8bd"],
	&"mandorle": [MUCCHIO, 0.19, 0.05, "a06a34", "dfbc80", "c2934f"],
	&"noci": [MUCCHIO, 0.19, 0.05, "8d5c28", "c79a5c", "a8763a"],
	&"capperi": [MUCCHIO, 0.16, 0.042, "56632a", "7d8c3e", "a3ae62"],
	&"acciughe": [MUCCHIO, 0.19, 0.055, "6f6a64", "b0796a", "c9b9a6"],
	&"prezzemolo": [MUCCHIO, 0.18, 0.048, "2f6417", "4f8c25", "8cbf52"],
	&"biscotti_secchi": [MUCCHIO, 0.2, 0.052, "b87a30", "dfae5a", "ecca84"],
	&"ricci": [RICCI, 0.23, 0.045, "24121f", "ee8a1e", "59324f"],
}

static var _fatte: Dictionary = {}  ## le fette già fatte, per cosa: rifarle costa un decimo di secondo
static var _pezzetti: Dictionary = {}
static var _chiazze := Cibo._rumore(5, 38.0)  ## chiazze larghe un paio di centimetri (dorature, maturazione)
# per le bucce: poche ottave, quelle più fitte della maglia farebbero di nuovo i quadretti
static var _macchie := _rumore_fine(7, 22.0, 2)
static var _grana := _rumore_fine(9, 40.0)  ## screziature di un centimetro: più fitte di così la maglia le fa a gradini


static func _rumore_fine(seme: int, frequenza: float, ottave: int = 1) -> FastNoiseLite:
	var r := Cibo._rumore(seme, frequenza)
	r.fractal_octaves = ottave
	return r


## Un numero fisso fra 0 e 1 per quel posto
static func _caso(i: int, sale: int) -> float:
	return Cibo.caso(i, sale) * 0.5 + 0.5


## Il materiale giusto: impasti e dolci opachi con la grana, agrumi e cotogne coi pori, melanzana e cotognata lucide
static func veste(nome: StringName) -> StandardMaterial3D:
	if nome in [&"torta", &"biscotto", &"cialda", &"pasta_cruda"]:
		return Cibo.granoso()
	if nome in [&"arancia", &"limone", &"cotogna"]:
		return Cibo.bucciato()
	return Cibo.materiale(0.22 if nome in [&"melanzana", &"cotognata"] else 0.42)


static func forma(nome: StringName) -> int:
	return COSE[nome][0]


static func lungo(nome: StringName) -> float:
	return COSE[nome][1]


## Quanto è alta sul tagliere
static func alto(nome: StringName) -> float:
	var d: Array = COSE[nome]
	match d[0]:
		STRATI:
			return d[7]
		PEZZO, ROTOLO:
			return d[2] * d[7] * 2.0
		FOGLIE:
			return d[2] * 1.2
		MUCCHIO:
			return 0.026
		RICCI:
			return d[2] * 0.95
	return d[2] * 2.0


## Mezza misura da davanti a dietro
static func fondo(nome: StringName) -> float:
	var d: Array = COSE[nome]
	match d[0]:
		PEZZO, ROTOLO, STRATI:
			return d[2] * d[6]
		SAGOMA:
			return 0.078
	return d[2]


## La fetta `i` (fatta una volta, poi tenuta). I mucchi: le cose di quella striscia; `trito`: le stesse, tritate
static func fetta(nome: StringName, i: int, trito: bool = false) -> ArrayMesh:
	var chiave := String(nome) + ("#t" if trito else "")
	if not _fatte.has(chiave):
		var vuote: Array[ArrayMesh] = []
		vuote.resize(FETTE)
		_fatte[chiave] = vuote
	var fette: Array[ArrayMesh] = _fatte[chiave]
	if fette[i] == null:
		var passo := lungo(nome) / FETTE
		var x := -lungo(nome) / 2.0 + passo * i
		match forma(nome):
			STRATI:
				fette[i] = _strati(x, x + passo, i, nome)
			SAGOMA:
				fette[i] = _sagoma(x, x + passo, nome)
			MUCCHIO:
				fette[i] = _mucchietto(nome, i, trito)
			RICCI:
				fette[i] = riccio(i % 2 == 1)
			_:
				fette[i] = _corpo(x, x + passo, nome)
				if nome == &"pollo" and i == FETTE - 1:
					fette[i] = _con_osso(fette[i], passo)
	return fette[i]


## Una fetta alla volta, in anticipo (vedi scalda.gd): rende vero quando ci sono tutte
static func scalda(nome: StringName) -> bool:
	var quante := 2 if forma(nome) == RICCI else FETTE
	for i in quante:
		if not _fatte.has(String(nome)) or (_fatte[String(nome)] as Array)[i] == null:
			fetta(nome, i)
			return i == quante - 1
	return true


static func _inizia() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	return st


static func _tri(st: SurfaceTool, c: Color, a: Vector3, b: Vector3, e: Vector3) -> void:
	for v: Vector3 in [a, b, e]:
		st.set_color(c)
		st.add_vertex(v)


static func _quadro(st: SurfaceTool, c: Color, a: Vector3, b: Vector3, e: Vector3, f: Vector3) -> void:
	_tri(st, c, a, b, e)
	_tri(st, c, a, e, f)


## Sempre con gli indici: unendo maglie con e senza, quelle senza sparirebbero
static func _chiudi(st: SurfaceTool) -> ArrayMesh:
	st.generate_normals()
	st.index()
	return st.commit()


# ------------------------------------------------------------------ corpi sdraiati lungo x


## Raggio di un ortaggio alla posizione t (0 punta, 1 coda)
static func _profilo(t: float, tondo: bool, r_max: float) -> float:
	var k := clampf(t, 0.0, 1.0) * 2.0 - 1.0
	if tondo:
		return r_max * sqrt(maxf(0.06, 1.0 - k * k * 0.93))
	return r_max * (0.45 + 0.55 * pow(maxf(0.0, 1.0 - pow(absf(k), 4.0)), 0.5)) * (1.0 - 0.14 * maxf(0.0, k))


## Il punto della buccia (`dentro` = 1) o più vicino al cuore, alla quota x e all'angolo a
static func _orlo(nome: StringName, x: float, meta: float, a: float, dentro: float) -> Vector3:
	var d: Array = COSE[nome]
	var tutta: float = d[1]
	var r_max: float = d[2]
	var f: int = d[0]
	var t := x / tutta + 0.5
	var z := 0.0
	var y := 0.0
	var mezza := 0.0
	if f == PEZZO or f == ROTOLO:
		mezza = r_max * d[7]
		var punta := 1.0 - 0.28 * pow(absf(t * 2.0 - 1.0), 3.0)
		if nome == &"baccala":
			# il filetto aperto: spalla larga, coda stretta, piatto, col solco della spina e l'orlo un po' sfrangiato
			var largo := lerpf(1.06, 0.3, smoothstep(0.25, 1.0, t)) * (0.6 + 0.4 * smoothstep(0.0, 0.18, t))
			var spesso := lerpf(1.0, 0.45, smoothstep(0.4, 1.0, t)) * (0.55 + 0.45 * smoothstep(0.0, 0.14, t))
			z = signf(cos(a)) * pow(absf(cos(a)), 0.8) * r_max * d[6] * largo * (1.0 + 0.045 * sin(x * 140.0 + 1.7 * signf(cos(a))))
			y = sin(a) * mezza * spesso * (1.0 - 0.18 * exp(-pow(cos(a) / 0.16, 2.0)) * float(sin(a) > 0.0))
		elif f == PEZZO:
			# un taglio di carne o di pesce: largo, basso, coi fianchi irregolari
			var irregolare := 1.0 + 0.07 * sin(a * 3.0 + x * 55.0) + 0.045 * sin(a * 5.0 - x * 90.0)
			z = signf(cos(a)) * pow(absf(cos(a)), 0.7) * r_max * d[6] * punta * irregolare
			y = signf(sin(a)) * pow(absf(sin(a)), 0.7) * mezza * lerpf(1.0, punta, 0.6) * irregolare
			if nome == &"pollo":  # la coscia: polposa da una parte, stretta verso l'osso
				var grosso := 1.0 - 0.68 * smoothstep(0.45, 0.95, t)
				z *= grosso
				y *= grosso
		else:
			z = cos(a) * r_max * d[6]
			y = sin(a) * mezza
	else:
		var r := _profilo(t, f == TONDA, r_max)
		var schiaccia := 1.0
		if f == FOGLIE:
			# un mazzo di foglie: basso, col bordo mosso a onde tonde (a spigoli faceva righe a zigzag)
			r *= 0.9 + 0.13 * sin(a * 5.0 + x * 44.0) * sin(x * 70.0 - a * 2.0) + 0.06 * sin(a * 9.0 - x * 30.0)
			schiaccia = 0.6
		elif nome == &"peperone" or nome == &"peperone_giallo":
			r *= 1.0 + 0.09 * cos(a * 4.0)
		elif nome == &"zucca":
			r *= 1.0 + 0.07 * absf(cos(a * 5.0))
		elif nome == &"aglio":  # la testa: gli spicchi in rilievo e il collo secco che si stringe in punta
			r *= (0.93 + 0.14 * absf(cos(a * 3.0))) * (1.0 - 0.7 * smoothstep(0.68, 0.9, t))
		elif nome == &"verza":  # le foglie increspate
			r *= 1.0 + 0.03 * sin(a * 6.0 + x * 80.0) + 0.018 * sin(a * 11.0 - x * 140.0)
		elif nome == &"polpo":
			r *= lerpf(0.34, 1.08, clampf(t, 0.0, 1.0))
		elif nome == &"cardo":
			# la costa: piatta, con le righe per il lungo
			r *= 1.0 + 0.11 * absf(cos(a * 7.0))
			schiaccia = 0.55
		mezza = r_max * schiaccia
		z = cos(a) * r
		y = sin(a) * r * schiaccia
	var piega := 0.02 * sin(t * 5.2) if nome == &"polpo" else 0.0
	return Vector3(x - meta, mezza + y * dentro, piega + z * dentro)


static func _corpo(x0: float, x1: float, nome: StringName) -> ArrayMesh:
	var d: Array = COSE[nome]
	var f: int = d[0]
	var buccia := Color(str(d[3]))
	var polpa := Color(str(d[4]))
	var cuore := Color(str(d[5]))
	var st := _inizia()
	var meta := (x0 + x1) / 2.0
	var marmo := f == FOGLIE or nome in [&"carne", &"carne_cotta", &"rigaglie"]  # facce a venature, non a tasselli
	var tinta := _colore_dentro.bind(nome, meta)
	for j in SPICCHI:
		var a0 := TAU * j / SPICCHI
		var a1 := TAU * (j + 1) / SPICCHI
		for x: float in [x0, x1]:
			for n in ANELLI.size() - 1:
				var c := colore_faccia(nome, n, j, polpa, cuore, buccia)
				if f == ROTOLO:
					c = polpa.darkened(0.1) if n == ANELLI.size() - 2 else polpa
				var k0: float = ANELLI[n]
				var k1: float = ANELLI[n + 1]
				var giro: Array[Vector3] = [_orlo(nome, x, meta, a0, k0), _orlo(nome, x, meta, a0, k1), _orlo(nome, x, meta, a1, k1),
					_orlo(nome, x, meta, a0, k0), _orlo(nome, x, meta, a1, k1), _orlo(nome, x, meta, a1, k0)]
				if n == ANELLI.size() - 2:  # l'orlo segue la buccia, che ha più punti dentro lo spicchio
					var dentro_a := giro[0]
					var dentro_b := giro[5]
					var prima := giro[1]
					giro.clear()
					for h in FINI:
						var ora := _orlo(nome, x, meta, lerpf(a0, a1, (h + 1.0) / FINI), k1)
						giro.append_array([dentro_a if h * 2 < FINI else dentro_b, prima, ora])
						prima = ora
					giro.append_array([dentro_a, _orlo(nome, x, meta, lerpf(a0, a1, ceilf(FINI / 2.0) / FINI), k1), dentro_b])
				for k in giro.size():
					st.set_color(tinta.call(giro[k]) if marmo and n < ANELLI.size() - 2 else c)
					st.add_vertex(giro[k])
	if f == ROTOLO:
		_spirale(st, nome, x0, x1, meta, cuore)
	# la buccia porta le sue normali (continue da una fetta all'altra), il taglio le ha piatte: poi si uniscono
	var pelle := SurfaceTool.new()
	pelle.begin(Mesh.PRIMITIVE_TRIANGLES)
	var passi := SPICCHI * FINI
	for s in FILE + 1:
		var x := lerpf(x0, x1, float(s) / FILE)
		for j in passi:
			var a := TAU * j / passi
			var v := _orlo(nome, x, meta, a, 1.0)
			pelle.set_color(_colore_fuori(nome, v + Vector3(meta, 0, 0), a))
			pelle.set_normal(_normale(nome, x, meta, a))
			pelle.add_vertex(v)
	for s in FILE:
		for j in passi:
			var qui := s * passi + j
			var dopo := s * passi + (j + 1) % passi
			for k: int in [qui, dopo, qui + passi, qui + passi, dopo, dopo + passi]:
				pelle.add_index(k)
	var tutta := SurfaceTool.new()
	tutta.append_from(pelle.commit(), 0, Transform3D.IDENTITY)
	tutta.append_from(_chiudi(st), 0, Transform3D.IDENTITY)
	return tutta.commit()


## L'osso che sporge dalla coscia, con le sue due nocche: sta sull'ultima fetta e cade con lei
static func _con_osso(carne: ArrayMesh, passo: float) -> ArrayMesh:
	var d: Array = COSE[&"pollo"]
	var y: float = d[2] * d[7]
	var avorio := Color("e9dcc0")
	var st := SurfaceTool.new()
	st.append_from(carne, 0, Transform3D.IDENTITY)
	st.append_from(Cibo._palla(Vector3(0.028, 0.0085, 0.0085), avorio, avorio.lightened(0.4), 0.03, 71, 10), 0, Transform3D(Basis.IDENTITY, Vector3(passo / 2.0 + 0.016, y, 0)))
	var nocca := Cibo._palla(Vector3(0.0115, 0.011, 0.0115), avorio, avorio.lightened(0.45), 0.05, 77, 10)
	for lato: float in [-1.0, 1.0]:
		st.append_from(nocca, 0, Transform3D(Basis.IDENTITY, Vector3(passo / 2.0 + 0.043, y, lato * 0.0085)))
	return st.commit()


## La normale della buccia nel punto (x, a), dalle due pendenze
static func _normale(nome: StringName, x: float, meta: float, a: float) -> Vector3:
	var lungo_x := _orlo(nome, x + 0.002, meta, a, 1.0) - _orlo(nome, x - 0.002, meta, a, 1.0)
	var tondo := _orlo(nome, x, meta, a + 0.04, 1.0) - _orlo(nome, x, meta, a - 0.04, 1.0)
	var n := lungo_x.cross(tondo).normalized()
	return n if n.dot(_orlo(nome, x, meta, a, 1.0) - _orlo(nome, x, meta, a, 0.0)) >= 0.0 else -n


## La sfoglia arrotolata: sulle due facce il filo scuro che gira dal cuore all'orlo
static func _spirale(st: SurfaceTool, nome: StringName, x0: float, x1: float, meta: float, c: Color) -> void:
	const PASSI := 84
	const GIRI := 3.2
	for faccia: Array in [[x0, -0.00035], [x1, 0.00035]]:
		var x: float = faccia[0]
		var sposta := Vector3(faccia[1], 0, 0)
		for s in PASSI:
			var p: Array[Vector3] = []
			for q: int in [s, s + 1]:
				var t := q / float(PASSI)
				var a := t * TAU * GIRI
				var k := 0.08 + 0.86 * t
				p.append(_orlo(nome, x, meta, a, k - 0.028) + sposta)
				p.append(_orlo(nome, x, meta, a, k + 0.028) + sposta)
			_quadro(st, c, p[0], p[1], p[3], p[2])


## Il colore della buccia nel punto `p` (x lungo la cosa), all'angolo `a` (PI/2 è il dorso). Tutto continuo
static func _colore_fuori(nome: StringName, p: Vector3, a: float) -> Color:
	var d: Array = COSE[nome]
	var buccia := Color(str(d[3]))
	var polpa := Color(str(d[4]))
	var x := p.x
	var sopra := sin(a)
	var n := clampf(_macchie.get_noise_3dv(p) * 2.0, -1.0, 1.0)
	var g := clampf(_grana.get_noise_3dv(p) * 2.0, -1.0, 1.0)
	var base := _muovi(buccia, n, 0.08)
	var punti := smoothstep(0.05, 1.0, g)
	if d[0] == FOGLIE:  # i gambi chiari da un capo, poi il verde a chiazze con le nervature
		var chiaro := Color(str(d[5]))
		var verde := buccia.lerp(polpa, smoothstep(-0.3, 0.7, n) * 0.65)
		var vena := pow(1.0 - absf(sin(a * 3.0 + x * 38.0 + n * 1.5)), 5.0)
		verde = verde.lerp(chiaro, vena * 0.55)
		return chiaro.lerp(verde, smoothstep(0.02, 0.34, x / float(d[1]) + 0.5 + n * 0.08))
	match nome:
		&"cipolla":  # le vene sottili da punta a coda sulla buccia ramata
			return _muovi(base, sin(a * 13.0 + n * 0.8), 0.07)
		&"pomodoro":  # la buccia liscia, unita: solo verso il picciolo vira all'arancio
			return buccia.lerp(Color("d9661c"), clampf(-x / 0.13 * 1.5 - 0.25, 0.0, 0.55))
		&"mela", &"fico":  # strisce sottili dal picciolo al fondo, ora più ora meno marcate
			var striscia := pow(maxf(0.0, sin(a * 15.0 + n * 1.2)), 3.0) * (0.75 + 0.25 * n)
			return buccia.lerp(Color("d9a92e") if nome == &"mela" else Color("7f8a48"), striscia * 0.34)
		&"patata":  # pochi occhi piccoli sulla buccia unita
			var occhio := 0.0
			for o: Array in OCCHI:
				var lontano := Vector2((x - float(o[0]) * float(d[1])) * 1.5, angle_difference(a, float(o[1])) * float(d[2])).length()
				occhio = maxf(occhio, smoothstep(0.0085, 0.002, lontano))
			return _muovi(buccia, n, 0.025).darkened(occhio * 0.3)
		&"arancia", &"limone", &"cotogna":  # quasi unita: i pori li mette il materiale (vedi veste)
			return _muovi(buccia, n, 0.022)
		&"noce_verde":
			return base.lerp(Color("9ab054"), punti * 0.3)
		&"peperone", &"peperone_giallo":  # unito, appena più cupo attorno al picciolo
			return buccia.darkened(0.12 * smoothstep(-0.025, -0.075, x))
		&"zucca":  # scura nei solchi fra una costa e l'altra
			return base.darkened(0.22 * (1.0 - absf(cos(a * 5.0)))).lightened(punti * 0.08)
		&"zucchina", &"cetriolo", &"ortaggio":  # righe chiare sottili per il lungo (l'ortaggio più tenue)
			var riga := pow(maxf(0.0, cos(a * 11.0)), 5.0)
			var chiara := Color("b5cc74") if nome != &"cetriolo" else Color("8fb058")
			return _muovi(buccia, n, 0.025).lerp(chiara, riga * (0.22 if nome == &"ortaggio" else 0.36))
		&"carota":  # anellini sottili di traverso
			return buccia.darkened(pow(maxf(0.0, sin(x * 420.0)), 6.0) * 0.1)
		&"cardo":  # le coste
			return _muovi(base, cos(a * 10.0), 0.14)
		&"aglio":  # bianco, venato di viola fra uno spicchio e l'altro; il collo è paglia
			var vena := buccia.lerp(Color("a8708f"), (0.6 + 0.2 * n) * pow(1.0 - absf(cos(a * 3.0)), 3.0))
			return vena.lerp(Color("c6a96e"), smoothstep(0.02, 0.045, x))
		&"verza":  # le nervature chiare sul verde
			var costa := 1.0 - smoothstep(0.15, 0.65, absf(sin(a * 2.0 + x * 22.0 + sin(a * 3.0) * 0.6)))  # poche coste lunghe, di traverso
			return base.darkened(clampf(sin(a * 3.0 - x * 35.0) * 0.2, 0.0, 0.2)).lerp(Color("cfe0a0"), costa * 0.8)
		&"seppia":  # bianca, con un rosa appena accennato sul dorso
			return polpa.darkened(0.04).lerp(Color("e2bcb6"), smoothstep(-0.1, 0.9, sopra) * 0.6)
		&"baccala":  # ammollato, la polpa in su: scaglie a V color avorio, la pelle grigia solo sull'orlo e sotto
			var c := cos(a)
			var scaglia := smoothstep(0.35, 0.95, sin(x * 250.0 + absf(c) * 4.5))
			var carne := polpa.darkened(0.01 + 0.13 * scaglia + 0.12 * (1.0 - smoothstep(0.04, 0.16, absf(c))))
			carne = carne.lightened(punti * 0.3)  # il sale rimasto
			var orlo := maxf(smoothstep(0.86, 0.95, absf(c)), smoothstep(0.0, -0.25, sopra))
			return carne.lerp(_muovi(buccia, n, 0.14), orlo)
		&"pesce":  # dorso scuro a onde, fianco d'argento
			var pelle := buccia.darkened(0.3 * smoothstep(0.3, 0.95, sopra)).lerp(Color("c9d4d8"), smoothstep(0.55, 0.0, absf(sopra - 0.1)) * 0.6)
			pelle = pelle.darkened(smoothstep(0.2, 1.0, sin(x * 190.0 + sin(a * 5.0) * 1.6)) * smoothstep(0.1, 0.8, sopra) * 0.12)
			return polpa.darkened(0.05).lerp(_muovi(pelle, n, 0.1), smoothstep(-0.3, 0.05, sopra))
		&"carne":  # il rosso marezzato, il velo di grasso di dietro e una vena per il lungo
			var muscolo := _muovi(buccia, n, 0.12).lerp(Color("e0bca8"), punti * 0.3)
			var velo := smoothstep(-0.35, -0.65, cos(a)) * smoothstep(0.0, 0.3, sopra)
			var vena := 1.0 - smoothstep(0.05, 0.22, absf(angle_difference(a, 0.94 + n * 0.25)))
			return muscolo.lerp(Color("ecdcc4"), maxf(velo, vena))
		&"carne_cotta":  # rosolata a chiazze
			return buccia.lerp(Color("4e2814"), smoothstep(-0.1, 0.7, n) * 0.65).lerp(Color("a8704a"), smoothstep(0.1, 0.8, -n) * 0.5).darkened(punti * 0.12)
		&"salume":  # magro e grasso a venature per il lungo, coi lardelli
			var riga := smoothstep(0.45, 0.85, sin(a * 8.0 + n * 1.8)) * smoothstep(-0.15, 0.2, sopra)
			return base.lerp(Color("f1e3d2"), maxf(riga, punti * 0.55))
		&"pollo":  # rosa pallido, unito
			return polpa.lerp(_muovi(buccia.lerp(Color("eec1a6"), 0.4), n, 0.03), smoothstep(-0.45, -0.15, sopra))
		&"rigaglie":  # scure, con le pellicine chiare
			return buccia.lerp(Color("8c3830"), smoothstep(-0.1, 0.6, n) * 0.85).lerp(Color("b4877a"), punti * 0.3)
		&"polpo":  # la pelle a macchie, e sotto le ventose chiare
			var ventosa := smoothstep(0.2, 0.8, sin(x * 520.0)) * smoothstep(-0.55, -0.8, sopra)
			return _muovi(buccia, n, 0.18).lerp(Color("e3bfc0"), ventosa)
		&"melanzana":  # unita: il lucido lo dà il materiale
			return buccia
		&"sfoglia", &"sfoglia_verde":  # quasi unita, con un velo di farina
			return buccia.lightened(smoothstep(0.0, 0.9, n) * 0.09)
	return base


## Un colore schiarito o scurito secondo `v` (-1…1), al più di `quanto`
static func _muovi(c: Color, v: float, quanto: float) -> Color:
	return c.lightened(v * quanto) if v > 0.0 else c.darkened(-v * quanto)


## Il dentro delle foglie e della carne: venature sfumate (a tasselli sorteggiati pareva un mosaico)
static func _colore_dentro(p: Vector3, nome: StringName, meta: float) -> Color:
	var d: Array = COSE[nome]
	var q := p + Vector3(meta, 0, 0)
	var n := clampf(_macchie.get_noise_3dv(q * 1.6) * 2.0, -1.0, 1.0)
	var g := clampf(_grana.get_noise_3dv(q) * 2.0, -1.0, 1.0)
	var polpa := Color(str(d[4]))
	var cuore := Color(str(d[5]))
	if d[0] == FOGLIE:
		var verde := polpa.lerp(Color(str(d[3])), smoothstep(0.0, 0.7, -n))
		return verde.lerp(cuore, smoothstep(0.1, 0.6, g))
	var fibra := polpa.lerp(cuore, smoothstep(-0.4, 0.4, n))
	if nome == &"rigaglie":
		return _muovi(fibra, g, 0.1)
	return fibra.lerp(Color("ecd5c2"), smoothstep(0.45, 0.8, g) * 0.85)


## Il colore della corona `n` (0 il cuore, 6 la buccia) allo spicchio `j` di 30
static func colore_faccia(nome: StringName, n: int, j: int, polpa: Color, cuore: Color, buccia: Color) -> Color:
	var sopra := j < SPICCHI / 2
	match nome:
		&"verza":  # foglia su foglia
			if n == 6:
				return buccia
			return polpa.darkened(0.2) if posmod(n + floori(j / 4.0), 2) == 0 else polpa.lightened(0.05 * (5 - n))
		&"pomodoro":
			return colore_pomodoro(n, j, polpa, cuore, buccia)
		&"mela", &"cotogna":  # la stella del torsolo coi semi scuri
			if n == 6:
				return buccia
			if n == 1 and j % 6 == 0:
				return Color("4a2712")
			return cuore.darkened(0.08) if n <= 1 and j % 6 != 3 else polpa
		&"arancia", &"limone":  # la scorza, il bianco, gli spicchi con le loro pelli
			if n == 6:
				return buccia
			if n == 0 or n == 5:
				return cuore
			return cuore.lerp(polpa, 0.25) if j % 4 == 0 else polpa.darkened(0.06 * float((j + n) % 2))
		&"fico":
			if n == 6:
				return buccia
			if n >= 4:
				return polpa
			return Color("e8c172") if (j + n) % 3 == 0 and n >= 1 else cuore
		&"noce_verde":  # il mallo verde, il guscio tenero e il gheriglio
			if n >= 5:
				return buccia.lightened(0.1 * float(n == 5))
			if n == 4:
				return Color("e2d3a4")
			return cuore if n == 0 or j % 8 == 0 else polpa
		&"zucca":  # dentro, la cavità coi semi
			if n == 6:
				return buccia
			if n <= 2:
				return Color("f6e8c4") if (j * 3 + n * 5) % 7 == 0 else cuore
			return polpa
		&"baccala", &"pesce":  # le lamelle della polpa; il baccalà ha la pelle sotto, il pesce intero sopra
			if n == 6:
				return Color(buccia) if sopra == (nome == &"pesce") else polpa
			return polpa if (n + int(j / 5.0)) % 2 == 0 else cuore
		&"carne", &"carne_cotta", &"rigaglie":  # le fibre e le vene di grasso
			if n == 6:
				return Color("ecdcc4") if sopra and nome == &"carne" else buccia
			if (j * 7 + n * 11) % 17 == 0 and nome != &"rigaglie":
				return Color("ecd5c2")
			return polpa if (j + n * 3) % 7 < 4 else cuore
		&"salume":  # a strisce: magro e grasso
			return buccia if n == 6 else (cuore if n == 1 or n == 4 else polpa)
		&"pollo":
			if n == 6:
				return buccia if sopra else polpa
			if n == 0:
				return Color("efe7d4")  # l'osso, tagliato nella giuntura
			return cuore if n == 1 or (j + n) % 8 == 0 else polpa
		&"polpo":
			return buccia if n == 6 else (Color("dcb4b8") if n == 5 or (n == 2 and j % 5 == 0) else polpa)
		&"cardo":
			return buccia if n == 6 else (cuore if j % 3 == 0 and n >= 3 else polpa)
		&"cetriolo":
			if n == 6:
				return buccia
			return (Color("eef0c8") if (j + n) % 4 == 0 else cuore) if n <= 2 else polpa
	if COSE[nome][0] == FOGLIE:
		return [polpa, cuore, buccia.lightened(0.2), buccia][(j * 3 + n * 5) % 4]
	var anelli := [cuore, polpa, cuore if nome in [&"cipolla"] else polpa, polpa, cuore, polpa, buccia]
	return anelli[n]


## Il pomodoro non è fatto ad anelli (così sembrava una cipolla rossa): tre logge col gelatinoso e i semi, la parete
## di polpa tutto intorno e fra una loggia e l'altra. `n` è la corona dal centro, `j` lo spicchio (su 30)
static func colore_pomodoro(n: int, j: int, polpa: Color, cuore: Color, buccia: Color) -> Color:
	if n >= 6:
		return buccia
	if n == 0:
		return polpa.lightened(0.25)
	if n >= 4 or j % 10 >= 7:
		return polpa
	return SEME if n == 2 and j % 10 in [2, 4] else cuore


# ------------------------------------------------------------------ lastre e dolci a strati


## Mezza larghezza e altezza di una lastra o di un dolce alla quota x, al punto `q` (-1…1) della larghezza
static func _misure_strati(nome: StringName, x: float) -> float:
	var d: Array = COSE[nome]
	var mezzo: float = d[1] / 2.0
	if nome == &"torta":  # tonda, vista dall'alto
		return sqrt(maxf(0.0004, mezzo * mezzo - x * x))
	var k := x / mezzo
	var w: float = d[2] * d[6]
	if nome == &"biscotto":  # il filone si stringe in punta
		return w * (0.7 + 0.3 * sqrt(maxf(0.0, 1.0 - pow(k, 6.0))))
	return w * (1.0 + 0.025 * sin(x * 70.0))


static func _colmo(nome: StringName, q: float) -> float:
	var h: float = COSE[nome][7]
	if nome == &"biscotto":  # la gobba del filone cotto
		return h * (0.45 + 0.55 * sqrt(maxf(0.0, 1.0 - q * q)))
	return h


static func _strati(x0: float, x1: float, i: int, nome: StringName) -> ArrayMesh:
	const COLONNE := 12
	var d: Array = COSE[nome]
	var crosta := Color(str(d[3]))
	var polpa := Color(str(d[4]))
	var sopra := Color(str(d[5]))
	var fasce := [[0.0, 0.14, crosta], [0.14, 0.82, polpa], [0.82, 1.0, sopra]]
	if nome == &"torta":  # la pasta sotto, il ripieno, la crosta dorata
		fasce = [[0.0, 0.24, Color("dcae62")], [0.24, 0.84, polpa], [0.84, 1.0, crosta]]
	var st := _inizia()
	var meta := (x0 + x1) / 2.0
	var torta := nome == &"torta"
	var punto := func(x: float, q: float, u: float) -> Vector3:
		var y := _colmo(nome, q) * u
		var z := _misure_strati(nome, x) * q
		if torta:  # fatta in casa: il bordo va e viene, il sopra è un poco gonfio e gibboso
			z *= 1.0 + 0.02 * sin(x * 230.0 + (1.9 if q > 0.0 else 0.0)) + 0.014 * sin(x * 95.0 + q)
			if u > 0.9:
				var r2 := minf(1.0, (x * x + z * z) / (d[1] * d[1] / 4.0))
				y *= 1.0 + 0.09 * (1.0 - r2) + 0.045 * sin(x * 150.0 + q * 9.0) * cos(q * 5.0)
		return Vector3(x - meta, y, z)
	for c in COLONNE:
		var q0 := -1.0 + 2.0 * c / COLONNE
		var q1 := -1.0 + 2.0 * (c + 1) / COLONNE
		# il sopra
		if torta:
			_sopra_sfumato(st, punto, Vector2(x0, x1), Vector2(q0, q1), _colore_sopra.bind(meta, d[1] / 2.0))
		else:
			_sopra_sfumato(st, punto, Vector2(x0, x1), Vector2(q0, q1), _colore_lastra.bind(nome, meta, sopra))
		# le due facce del taglio (ai due capi c'è la crosta, non il dentro)
		for faccia: Array in [[x0, i == 0], [x1, i == FETTE - 1]]:
			var x: float = faccia[0]
			for f: Array in fasce:
				var col: Color = crosta if faccia[1] and nome in [&"biscotto", &"torta"] else f[2]
				if nome in [&"biscotto", &"torta"] and (c == 0 or c == COLONNE - 1):
					col = crosta
				_quadro(st, col, punto.call(x, q0, f[0]), punto.call(x, q0, f[1]), punto.call(x, q1, f[1]), punto.call(x, q1, f[0]))
	for q: float in [-1.0, 1.0]:
		if torta:  # il fianco cotto, più scuro in basso, seguendo il bordo
			var fianco := _colore_fianco.bind(meta, float(d[7]))
			st.set_smooth_group(0)
			for a in 3:
				var xa := lerpf(x0, x1, a / 3.0)
				var xb := lerpf(x0, x1, (a + 1) / 3.0)
				for fascia in 3:
					_quadro_sfumato(st, fianco, punto.call(xa, q, fascia / 3.0), punto.call(xb, q, fascia / 3.0),
						punto.call(xb, q, (fascia + 1) / 3.0), punto.call(xa, q, (fascia + 1) / 3.0))
			st.set_smooth_group(-1)
		else:
			_quadro(st, crosta, punto.call(x0, q, 0.0), punto.call(x1, q, 0.0), punto.call(x1, q, 1.0), punto.call(x0, q, 1.0))
	if nome == &"biscotto":
		for faccia: Array in [[x0, i, -1.0], [x1, i + 1, 1.0]]:
			_mandorle_dentro(st, nome, faccia[0] - meta + 0.0004 * faccia[2], faccia[0], faccia[1])
	return _chiudi(st)


## Il sopra di una lastra o di un dolce. Il colore sta nei vertici, sullo stesso rumore continuo per tutto il
## pezzo: un colore per quadro pareva un'immagine ingrandita
static func _sopra_sfumato(st: SurfaceTool, punto: Callable, x: Vector2, q: Vector2, colore: Callable) -> void:
	st.set_smooth_group(0)
	for a in 3:
		for b in 2:
			var xa := lerpf(x.x, x.y, a / 3.0)
			var xb := lerpf(x.x, x.y, (a + 1) / 3.0)
			var qa := lerpf(q.x, q.y, b / 2.0)
			var qb := lerpf(q.x, q.y, (b + 1) / 2.0)
			_quadro_sfumato(st, colore, punto.call(xa, qa, 1.0), punto.call(xb, qa, 1.0), punto.call(xb, qb, 1.0), punto.call(xa, qb, 1.0))
	st.set_smooth_group(-1)


## Cialda, biscotti e pasta appena mossi a chiazze
static func _colore_lastra(p: Vector3, nome: StringName, meta: float, sopra: Color) -> Color:
	var q := Vector3(p.x + meta, p.y, p.z)
	if nome == &"cotognata":  # soda e lucida: unita, coi bordi un filo più scuri
		var d: Array = COSE[nome]
		var bordo := maxf(smoothstep(0.7, 1.0, absf(q.x) / (float(d[1]) / 2.0)), smoothstep(0.65, 1.0, absf(q.z) / (float(d[2]) * float(d[6]))))
		return sopra.darkened(bordo * 0.14)
	var c := _muovi(sopra, clampf(_macchie.get_noise_3dv(q) * 2.0, -1.0, 1.0), 0.09)
	var g := clampf(_grana.get_noise_3dv(q) * 2.0, -1.0, 1.0)
	return _muovi(c, g, 0.03)


static func _colore_sopra(p: Vector3, meta: float, mezzo: float) -> Color:
	var x := p.x + meta
	var n := clampf(_chiazze.get_noise_2d(x, p.z) * 2.2, -1.0, 1.0)
	var colore := Color("c4822e").lerp(Color("8a4a16"), maxf(0.0, n) * 0.75).lerp(Color("dca048"), maxf(0.0, -n) * 0.6)
	return colore.lerp(Color("763810"), smoothstep(0.66, 0.99, Vector2(x, p.z).length() / mezzo))


static func _colore_fianco(p: Vector3, meta: float, alta: float) -> Color:
	var n := _chiazze.get_noise_2d(p.x + meta + p.z, p.y * 2.0)
	var colore := Color("743c12").lerp(Color("aa6822"), clampf(p.y / alta, 0.0, 1.0))
	return colore.darkened(clampf(n * 0.5, 0.0, 0.2)).lightened(clampf(-n * 0.3, 0.0, 0.12))


## Come _quadro, ma ogni vertice ha il suo colore
static func _quadro_sfumato(st: SurfaceTool, colore: Callable, a: Vector3, b: Vector3, e: Vector3, f: Vector3) -> void:
	for v: Vector3 in [a, b, e, a, e, f]:
		st.set_color(colore.call(v))
		st.add_vertex(v)


## Nel filone, mandorle, candito e conserva: le stesse dalle due parti di ogni taglio
static func _mandorle_dentro(st: SurfaceTool, nome: StringName, dx: float, x: float, taglio: int) -> void:
	const COLORI := ["c59a5e", "c59a5e", "b8311e", "5d8a2c", "e0851a"]
	for k in 6:
		var q := _caso(taglio * 7 + k, 3) * 1.6 - 0.8
		var u := 0.24 + _caso(taglio * 7 + k, 5) * 0.48
		var centro := Vector3(dx, _colmo(nome, q) * u, _misure_strati(nome, x) * q)
		var c := Color(str(COLORI[(taglio + k) % COLORI.size()]))
		var r := Vector2(0.0034, 0.0058) * (0.7 + _caso(taglio + k, 9) * 0.6)
		for s in 6:
			var a := TAU * s / 6.0
			var b := TAU * (s + 1) / 6.0
			_tri(st, c, centro, centro + Vector3(0, sin(a) * r.x, cos(a) * r.y), centro + Vector3(0, sin(b) * r.x, cos(b) * r.y))


# ------------------------------------------------------------------ funghi e carciofi: la fetta ha la loro sagoma


## Raggio del fungo (o del carciofo) a `s`: 0 il piede del gambo, 1 la punta
static func _raggio_sagoma(nome: StringName, s: float, r: float) -> float:
	if nome == &"fungo":
		if s < 0.54:  # il gambo, un poco panciuto al piede
			return r * (0.4 + 0.14 * maxf(0.0, 1.0 - s * 4.0))
		var u := (s - 0.54) / 0.46
		return r * sqrt(maxf(0.0, 1.0 - u * u))  # la cappella, larga al bordo
	if s < 0.2:
		return r * 0.24
	var v := (s - 0.2) / 0.8
	if v < 0.34:
		return r * lerpf(0.6, 1.0, sin(v / 0.34 * PI / 2.0))
	return r * (1.0 - 0.94 * pow((v - 0.34) / 0.66, 1.7))


## Due corpi affiancati, col gambo verso chi guarda: ogni fetta ne mostra il profilo intero
static func _sagoma(x0: float, x1: float, nome: StringName) -> ArrayMesh:
	const PASSI := 26
	var d: Array = COSE[nome]
	var tutta: float = d[1]
	var r: float = d[2]
	var pelle := Color(str(d[3]))
	var polpa := Color(str(d[4]))
	var cuore := Color(str(d[5]))
	var meta := (x0 + x1) / 2.0
	var mezzo := signf(meta) * tutta / 4.0  # il centro del corpo di questa fetta
	var lungo_z := 0.15 if nome == &"fungo" else 0.14
	var st := _inizia()
	var dorso := SurfaceTool.new()
	dorso.begin(Mesh.PRIMITIVE_TRIANGLES)
	var punto := func(x: float, s: float, u: float) -> Vector3:
		var rr := _raggio_sagoma(nome, s, r)
		var lx := x - mezzo
		var h := sqrt(maxf(0.0, rr * rr - lx * lx))
		return Vector3(x - meta, rr + h * (u * 2.0 - 1.0), lungo_z * (0.5 - s) + (0.006 if mezzo > 0.0 else -0.006))
	var vuoto := func(x: float, s: float) -> bool: return _raggio_sagoma(nome, s, r) <= absf(x - mezzo) + 0.0004
	for k in PASSI:
		var s0 := float(k) / PASSI
		var s1 := float(k + 1) / PASSI
		var testa := (s0 + s1) / 2.0
		for x: float in [x0, x1]:
			if vuoto.call(x, s0) and vuoto.call(x, s1):
				continue
			for fascia in 8:
				var u0 := fascia / 8.0
				var u1 := (fascia + 1) / 8.0
				var bordo := fascia == 0 or fascia == 7
				var c := polpa
				if nome == &"fungo":
					if testa >= 0.54:
						c = pelle if bordo else (cuore if testa < 0.62 and (fascia < 3 or fascia > 4) else polpa)
					elif bordo:
						c = polpa.darkened(0.14)
				else:
					# le foglie una dentro l'altra, e al centro il cuore chiaro
					var dentro := mini(fascia, 7 - fascia)
					c = [pelle, polpa.darkened(0.12), polpa, cuore][dentro]
					if testa > 0.78 and dentro >= 1:
						c = Color("7a4a6e").lerp(polpa, 0.35 * dentro)
					elif testa < 0.2:
						c = polpa if bordo else cuore
				_quadro(st, c, punto.call(x, s0, u0), punto.call(x, s0, u1), punto.call(x, s1, u1), punto.call(x, s1, u0))
		# la buccia sopra e sotto, fra le due facce
		var fuori := pelle if testa >= (0.54 if nome == &"fungo" else 0.2) else polpa.darkened(0.08)
		if not (vuoto.call(meta, s0) and vuoto.call(meta, s1)):
			for su: float in [-1.0, 1.0]:
				for t in 3:
					var xa := lerpf(x0, x1, t / 3.0)
					var xb := lerpf(x0, x1, (t + 1) / 3.0)
					# sopra e sotto girano in versi opposti: sennò il dorso si illumina dal di dentro e pare di vetro
					var giro := [[xa, s0], [xb, s1], [xb, s0], [xa, s0], [xa, s1], [xb, s1]] if su > 0.0 else [[xa, s0], [xb, s0], [xb, s1], [xa, s0], [xb, s1], [xa, s1]]
					for v: Array in giro:
						_vertice_sagoma(dorso, nome, fuori, v[0], v[1], su, meta, mezzo, lungo_z)
	if nome == &"carciofo":
		_squame(st, punto, x0, x1, mezzo, r, pelle)
	else:  # il piede del gambo è chiuso: aperto, ci si guardava dentro
		var rr := _raggio_sagoma(nome, 0.0, r)
		for t in 3:
			var xa := clampf(lerpf(x0, x1, t / 3.0), mezzo - rr, mezzo + rr)
			var xb := clampf(lerpf(x0, x1, (t + 1) / 3.0), mezzo - rr, mezzo + rr)
			if xb > xa:
				_quadro(st, polpa.darkened(0.06), punto.call(xa, 0.0, 0.0), punto.call(xb, 0.0, 0.0), punto.call(xb, 0.0, 1.0), punto.call(xa, 0.0, 1.0))
	dorso.index()
	var tutto := SurfaceTool.new()
	tutto.append_from(dorso.commit(), 0, Transform3D.IDENTITY)
	tutto.append_from(_chiudi(st), 0, Transform3D.IDENTITY)
	return tutto.commit()


## Un punto del dorso di un fungo o carciofo: tondo di traverso (senza uscire dal raggio), colore e normale suoi
static func _vertice_sagoma(st: SurfaceTool, nome: StringName, colore: Color, x: float, s: float, su: float, meta: float, mezzo: float, lungo_z: float) -> void:
	var r: float = COSE[nome][2]
	var rr := _raggio_sagoma(nome, s, r)
	var lx := clampf(x - mezzo, -rr, rr)
	var h := sqrt(maxf(0.0, rr * rr - lx * lx))
	var p := Vector3(mezzo + lx - meta, rr + h * su, lungo_z * (0.5 - s) + (0.006 if mezzo > 0.0 else -0.006))
	var pende := (_raggio_sagoma(nome, minf(s + 0.01, 0.999), r) - _raggio_sagoma(nome, maxf(s - 0.01, 0.0), r)) / 0.02
	var normale := Vector3(lx, h * su, pende / lungo_z * (rr + h * su))
	var q := p + Vector3(meta, 0, 0)
	var n := clampf(_macchie.get_noise_3dv(q) * 2.0, -1.0, 1.0)
	var g := clampf(_grana.get_noise_3dv(q) * 2.0, -1.0, 1.0)
	st.set_color(_muovi(colore, n, 0.14).lightened(smoothstep(0.45, 0.85, g) * 0.1))
	st.set_normal(normale.normalized() if normale.length() > 0.00001 else Vector3(0, su, 0))
	st.add_vertex(p)


## Le foglie del carciofo, a punta e una sopra l'altra, sul dorso della parte che sta fra x0 e x1; e il fondo del gambo
static func _squame(st: SurfaceTool, punto: Callable, x0: float, x1: float, mezzo: float, r: float, pelle: Color) -> void:
	const PASSO := 0.017
	for riga in 6:
		var s := 0.22 + riga * 0.115
		var meta_larga := _raggio_sagoma(&"carciofo", s, r)
		for i in range(-3, 4):
			var x := mezzo + (i + 0.5 * (riga % 2)) * PASSO
			if x < x0 or x >= x1 or absf(x - mezzo) > meta_larga - 0.003:
				continue
			# una foglia tonda in punta: cinque punti di bordo scuro attorno a un cuore chiaro, e la punta alzata
			var orlo: Array[Vector3] = []
			for q: Array in [[-0.6, 0.0, 0.001], [0.6, 0.0, 0.001], [0.56, 0.11, 0.0035], [0.0, 0.18, 0.0062], [-0.56, 0.11, 0.0035]]:
				orlo.append(punto.call(x + float(q[0]) * PASSO, minf(0.99, s + float(q[1])), 1.0) + Vector3(0, float(q[2]), 0))
			var cuore_foglia: Vector3 = punto.call(x, minf(0.99, s + 0.07), 1.0) + Vector3(0, 0.0048, 0)
			var viola := clampf((riga - 1) * 0.22, 0.0, 0.8)
			var chiaro := pelle.lightened(0.2 + 0.05 * sin(i * 2.1 + riga))
			var scuro := pelle.darkened(0.3).lerp(Color("6a3a62"), viola)
			for k in orlo.size():
				var u: Vector3 = orlo[k]
				var v: Vector3 = orlo[(k + 1) % orlo.size()]
				for giro: Array in [[cuore_foglia, u, v], [cuore_foglia, v, u]]:  # da due versi: si vede comunque la si guardi
					for h in 3:
						st.set_color(chiaro if h == 0 else scuro)
						st.add_vertex(giro[h])
	if _raggio_sagoma(&"carciofo", 0.0, r) > absf(mezzo - (x0 + x1) / 2.0):
		var c := pelle.lightened(0.45)
		_quadro(st, c, punto.call(x0, 0.0, 0.0), punto.call(x1, 0.0, 0.0), punto.call(x1, 0.0, 1.0), punto.call(x0, 0.0, 1.0))
		_quadro(st, c, punto.call(x0, 0.0, 1.0), punto.call(x1, 0.0, 1.0), punto.call(x1, 0.0, 0.0), punto.call(x0, 0.0, 0.0))


# ------------------------------------------------------------------ mucchi di cose piccole


## Un pezzo intero (o una briciola del trito) di quella cosa
static func _pezzetto(nome: StringName, briciola: bool, variante: int) -> ArrayMesh:
	var chiave := "%s%d%s" % [nome, variante, "t" if briciola else ""]
	if _pezzetti.has(chiave):
		return _pezzetti[chiave]
	var d: Array = COSE[nome]
	var scuro := Color(str(d[3]))
	var chiaro := Color(str(d[4]))
	var m: ArrayMesh
	if briciola:
		var taglia := 0.0042
		if nome in [&"capperi", &"prezzemolo"]:
			taglia = 0.0028
		elif nome == &"biscotti_secchi":
			taglia = 0.0085
		m = Cibo._palla(Vector3(1.1, 0.7, 0.9) * taglia, scuro if variante == 0 else chiaro, chiaro if variante != 2 else Color(str(d[5])), 0.7, 61 + variante, 6)
	else:
		match nome:
			&"mandorle":  # a goccia, appuntita a un capo
				var punto := func(i: int, a: float) -> Vector3:
					var t := -PI / 2.0 + PI * i / 8.0
					var r := cos(t) * 0.0078 * (1.0 - 0.42 * maxf(0.0, sin(t)))
					return Vector3(sin(t) * 0.0125, sin(a) * r * 0.62, cos(a) * r)
				var tinta := func(p: Vector3) -> Color: return chiaro.lerp(scuro, clampf(0.4 + 60.0 * p.y * signf(variante - 0.5) + p.x * 20.0, 0.0, 0.8))
				m = Cibo._solido(9, 12, punto, tinta)
			&"noci":
				m = Cibo._palla(Vector3(0.013, 0.0085, 0.0105), scuro, chiaro, 0.65, 67 + variante, 14)
			&"capperi":
				m = Cibo._palla(Vector3(0.0058, 0.0052, 0.0055), scuro, chiaro, 0.3, 71 + variante, 8)
			&"acciughe":  # un filetto sottile, argento sul bordo
				var asse := func(t: float) -> Vector3: return Vector3((t - 0.5) * 0.006, 0.0022 + sin(t * 5.0) * 0.0012, (t - 0.5) * 0.074)
				var traverso := func(t: float) -> Vector3: return Vector3(0.0062 * (0.25 + 0.75 * sin(PI * t)), 0, 0)
				m = Cibo.nastro(10, asse, traverso, chiaro, scuro.lightened(0.12 * variante), 0.4)
			&"prezzemolo":
				m = Cibo.foglia(0.036, 0.024, scuro, Color(str(d[5])), 0.3, variante)
			_:  # il biscotto secco
				var st := SurfaceTool.new()
				st.append_from(Cibo._palla(Vector3(0.024, 0.0062, 0.024), scuro, chiaro, 0.1, 73 + variante, 18, 0.12), 0, Transform3D.IDENTITY)
				m = st.commit()
	_pezzetti[chiave] = m
	return m


static func _quanti_per_striscia(nome: StringName) -> int:
	return {&"mandorle": 3, &"noci": 2, &"capperi": 5, &"acciughe": 1, &"prezzemolo": 4, &"biscotti_secchi": 1}[nome]


## Le cose di una striscia del mucchio (le coordinate sono della striscia: il suo centro è l'origine)
static func _mucchietto(nome: StringName, i: int, trito: bool) -> ArrayMesh:
	var d: Array = COSE[nome]
	var passo: float = d[1] / FETTE
	var mezzo_z: float = d[2]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# di biscotti ce n'è uno ogni due strisce, a turno davanti e dietro
	var quanti := _quanti_per_striscia(nome)
	for k in quanti:
		var seme := i * 11 + k
		var z := (_caso(seme, 2) - 0.5) * 2.0 * mezzo_z
		if quanti > 1:
			z = lerpf(-mezzo_z, mezzo_z, (k + _caso(seme, 2)) / quanti)
		if nome == &"acciughe":
			z = (_caso(seme, 2) - 0.5) * 0.02
		var y := {&"acciughe": 0.0, &"prezzemolo": 0.001 + 0.0035 * k, &"biscotti_secchi": 0.0062 + 0.004 * (i % 2),
			&"noci": 0.0075, &"capperi": 0.005}.get(nome, 0.0055) as float
		var base := Basis(Vector3.UP, _caso(seme, 4) * TAU)
		if nome == &"acciughe":
			base = Basis(Vector3.UP, (_caso(seme, 4) - 0.5) * 0.24)
		var x := (_caso(seme, 6) - 0.5) * passo
		var dove := Vector3(x, y, z)
		if not trito:
			st.append_from(_pezzetto(nome, false, seme % 3), 0, Transform3D(base, dove))
			continue
		var briciole: int = {&"capperi": 3, &"biscotti_secchi": 6}.get(nome, 7)
		for b in briciole:
			var s := seme * 13 + b
			var sparso := Vector3((_caso(s, 7) - 0.5) * 0.017, 0.0, (_caso(s, 8) - 0.5) * 0.022)
			var giu := Basis(Vector3.UP, _caso(s, 9) * TAU) * Basis(Vector3.RIGHT, _caso(s, 10) * 0.9)
			st.append_from(_pezzetto(nome, true, b % 3), 0, Transform3D(giu, Vector3(x, 0.003 + _caso(s, 11) * 0.004, z) + sparso))
	st.index()
	return st.commit()


# ------------------------------------------------------------------ ricci di mare


## Un riccio chiuso, o aperto a metà con le lingue arancioni
static func riccio(aperto: bool) -> ArrayMesh:
	var chiave := "riccio%d" % int(aperto)
	if _pezzetti.has(chiave):
		return _pezzetti[chiave]
	var d: Array = COSE[&"ricci"]
	var r: float = d[2] * 0.72
	var guscio := Color(str(d[3]))
	var viola := Color(str(d[5]))
	var st := _inizia()
	var su := 0.35 if aperto else 1.0  # quanto resta della cupola
	var punto := func(t: float, a: float, k: float) -> Vector3:
		return Vector3(cos(t) * cos(a) * r * k, r * 0.55 + sin(t) * r * 0.62, cos(t) * sin(a) * r * k)
	for i in 8:
		var t0 := lerpf(-PI / 2.2, PI / 2.0 * su, i / 8.0)
		var t1 := lerpf(-PI / 2.2, PI / 2.0 * su, (i + 1) / 8.0)
		for j in 20:
			var a0 := TAU * j / 20.0
			var a1 := TAU * (j + 1) / 20.0
			_quadro(st, guscio.lightened(0.06 * float((i + j) % 3 == 0)), punto.call(t0, a0, 1.0), punto.call(t0, a1, 1.0), punto.call(t1, a1, 1.0), punto.call(t1, a0, 1.0))
	# le spine: aghi sottili tutt'intorno
	for k in 120:
		var t := lerpf(-0.45, PI / 2.0 * su, sqrt(_caso(k, 21)))
		var a := TAU * fmod(k * 0.618, 1.0)
		var verso := Vector3(cos(t) * cos(a), sin(t) * 0.8, cos(t) * sin(a)).normalized()
		var da: Vector3 = punto.call(t, a, 1.0)
		var punta := da + verso * r * (0.55 + _caso(k, 22) * 0.5)
		punta.y = maxf(0.001, punta.y)
		var lato := verso.cross(Vector3.UP if absf(verso.y) < 0.9 else Vector3.RIGHT).normalized() * 0.0014
		var c := viola.lerp(guscio, _caso(k, 23))
		_tri(st, c, da - lato, da + lato, punta)
		_tri(st, c.darkened(0.2), da - lato.cross(verso), da + lato.cross(verso), punta)
	if aperto:
		var orlo: float = PI / 2.0 * su
		var y0: float = r * 0.55 + sin(orlo) * r * 0.62
		for j in 20:
			var a0 := TAU * j / 20.0
			var a1 := TAU * (j + 1) / 20.0
			_tri(st, Color("6e4a3a"), Vector3(0, y0 - 0.006, 0), punto.call(orlo, a1, 1.0), punto.call(orlo, a0, 1.0))
		# le cinque lingue, a stella
		st.index()
		var lingua := Cibo._palla(Vector3(0.0045, 0.0032, 0.0115), Color(str(d[4])), Color("f7b23a"), 0.55, 83, 10)
		for k in 5:
			var a := TAU * k / 5.0 + 0.3
			st.append_from(lingua, 0, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * r * 0.42, y0 - 0.001, cos(a) * r * 0.42)))
	_pezzetti[chiave] = _chiudi(st)
	return _pezzetti[chiave]
