extends RefCounted
## Il cibo vero della cucina: riconosce dalle parole di una ricetta che cosa si sta cucinando e ne fa le forme.
## Le parole si cercano dall'inizio di parola («aglio» non si trova dentro «taglio»); i colori stanno nei vertici,
## così ogni mucchio è un disegno solo (MultiMesh).

## chiave: che cosa cercare (espressione regolare, sempre da inizio parola)
const PAROLE := {
	&"fave": "fav[ae]\\b", &"ceci": "cec[ei]\\b", &"cicoria": "(cicori|bietol|rape\\b|verdur)",
	&"pomodoro": "pomodor", &"cipolla": "cipoll", &"aglio": "(aglio\\b|spicchi d'aglio)", &"peperone": "peperon[ei]\\b",
	&"carne": "(agnello|coniglio|carne\\b|pollo\\b)", &"patata": "patat", &"carciofo": "carciof", &"melanzana": "melanzan",
	&"zucchina": "zucchin", &"sedano": "sedano", &"alloro": "alloro", &"basilico": "basilico", &"frisa": "fris(a|e|ell)",
	&"pasticciotto": "pasticciott", &"pittula": "pittul", &"sagne": "sagn[ae]\\b", &"gnocchi": "gnocch", &"tria": "tria\\b",
	&"orecchietta": "orecchiett", &"lievito": "lievito", &"pane": "(pane\\b|puccia|pucce)", &"grano": "grano\\b",
}

static var _regole: Dictionary = {}
static var _maglie: Dictionary = {}
static var _materiali: Dictionary = {}


static func _trova(testo: String, regola: String) -> int:
	if not _regole.has(regola):
		_regole[regola] = RegEx.create_from_string("\\b" + regola)
	var m: RegExMatch = (_regole[regola] as RegEx).search(testo)
	return m.get_start() if m else -1


## C'è questa parola (espressione regolare) nel testo?
static func dice(testo: String, regola: String) -> bool:
	return _trova(testo.to_lower(), regola) >= 0


## I cibi nominati, nell'ordine in cui compaiono; `ammessi` vuoto = tutti
static func quali(testo: String, ammessi: Array = []) -> Array[StringName]:
	var t := testo.to_lower()
	var trovati: Array = []
	for nome: StringName in PAROLE:
		if ammessi.is_empty() or nome in ammessi:
			var i := _trova(t, PAROLE[nome])
			if i >= 0:
				trovati.append([i, nome])
	trovati.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var nomi: Array[StringName] = []
	for c: Array in trovati:
		nomi.append(c[1])
	return nomi


## Il primo cibo ammesso nel primo testo che ne nomina uno (prima il passo, poi il titolo, poi gli ingredienti)
static func primo(testi: Array, ammessi: Array, altrimenti: StringName = &"") -> StringName:
	for t: String in testi:
		var q := quali(t, ammessi)
		if not q.is_empty():
			return q[0]
	return altrimenti


## Il nome e gli ingredienti della ricetta a cui appartiene il passo (per i passi che non nominano il cibo)
static func contesto(passo: Dictionary, ricette: Array) -> Array[String]:
	if passo.has("ricetta"):
		return [str(passo.ricetta).to_lower(), str(passo.get("ingredienti", "")).to_lower()]
	var testo := str(passo.get("testo", ""))
	for r: Dictionary in ricette:
		for p: Dictionary in r.get("passi", []):
			if testo != "" and str(p.get("testo", "")) == testo:
				var nomi := PackedStringArray()
				for i: Dictionary in r.get("ingredienti", []):
					nomi.append(str(i.get("nome", "")))
				return [str(r.get("titolo", "")).to_lower(), ", ".join(nomi).to_lower()]
	return ["", ""]


# ---------------------------------------------------------------- le forme


## La maglia di un cibo (grandezza vera, appoggiata con il centro all'origine). `variante` 1, 2… dà un altro
## esemplare dello stesso cibo (foglie diverse fra loro, non lo stesso stampo ripetuto)
static func maglia(nome: StringName, variante: int = 0) -> ArrayMesh:
	var chiave := StringName("%s#%d" % [nome, variante])
	if not _maglie.has(chiave):
		_maglie[chiave] = _fai(nome, variante)
	return _maglie[chiave]


## Un numero fra -1 e 1 sempre uguale per lo stesso pezzo (le prove e le foto non cambiano da una volta all'altra)
static func caso(i: int, sale: int = 0) -> float:
	return fposmod(sin(i * 12.9898 + sale * 78.233) * 43758.5453, 1.0) * 2.0 - 1.0


## La misura di un pezzo: un poco più lungo, più largo o più basso del vicino
static func misura(i: int, quanto: float = 1.0) -> Vector3:
	return Vector3(1.0 + 0.2 * quanto * caso(i, 1), 1.0 + 0.14 * quanto * caso(i, 2), 1.0 + 0.2 * quanto * caso(i, 3))


## La cottura o la maturazione di un pezzo: scurisce e scalda un poco il colore dei vertici
static func tinta(i: int, quanto: float = 1.0) -> Color:
	var k := (0.5 + 0.5 * caso(i, 4)) * quanto
	return Color(1.0 - 0.14 * k, 1.0 - 0.19 * k, 1.0 - 0.26 * k)


## Il materiale dei cibi: il colore sta nei vertici. `lucido` per olio, sughi, ortaggi crudi
static func materiale(ruvido: float = 0.6) -> StandardMaterial3D:
	if not _materiali.has(ruvido):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = ruvido
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materiali[ruvido] = m
	return _materiali[ruvido]


static func ruvido(nome: StringName) -> float:
	if nome in [&"pomodoro", &"peperone", &"melanzana", &"alloro", &"pittula", &"carne"]:
		return 0.32
	return 0.72 if nome in [&"tria", &"sagne", &"gnocchi", &"orecchietta", &"frisa", &"pane", &"lievito"] else 0.5


## Un mucchio di `quanti` pezzi dello stesso cibo in un disegno solo; i posti li mette chi chiama
static func mucchio(padre: Node3D, nome: StringName, quanti: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true  # senza, il renderer Compatibility passa il colore nero
	mm.mesh = maglia(nome)
	mm.instance_count = quanti
	for i in quanti:
		mm.set_instance_color(i, tinta(i))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = materiale(ruvido(nome))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-0.4, -0.05, -0.4), Vector3(0.8, 0.3, 0.8))
	n.name = String(nome)
	padre.add_child(n)
	return n


## Sparge i pezzi in un tondo (a spirale, sempre uguale): raggio del mucchio, quota, colmo al centro
static func spargi(n: MultiMeshInstance3D, raggio: float, y: float, colmo: float = 0.0, grandezza: float = 1.0, centro: Vector3 = Vector3.ZERO) -> void:
	var mm := n.multimesh
	for i in mm.instance_count:
		var k := sqrt((i + 0.5) / mm.instance_count)
		var a := i * 2.39996 + 0.3 * sin(i * 7.1)
		var su := y + colmo * (1.0 - k) + 0.0022 * (i % 3)
		var base := Basis(Vector3.UP, i * 4.1 + caso(i)) * Basis(Vector3.RIGHT, sin(i * 5.3) * 0.3)
		mm.set_instance_transform(i, Transform3D(base.scaled_local(misura(i) * grandezza), centro + Vector3(cos(a) * raggio * k, su, sin(a) * raggio * k)))


## Solido di rotazione con forma e colore punto per punto: `punto(i, a)` e `tinta(p)`
static func _solido(righe: int, spicchi: int, punto: Callable, tinta: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in righe:
		for j in spicchi:
			var p: Vector3 = punto.call(i, TAU * j / spicchi)
			st.set_color(tinta.call(p))
			st.add_vertex(p)
	for i in righe - 1:
		for j in spicchi:
			var a := i * spicchi + j
			var b := i * spicchi + (j + 1) % spicchi
			for k: int in [a, b, a + spicchi, b, b + spicchi, a + spicchi]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()


static func _rumore(seme: int, frequenza: float) -> FastNoiseLite:
	var r := FastNoiseLite.new()
	r.seed = seme
	r.frequency = frequenza
	r.fractal_octaves = 3
	return r


## Un pallino (schiacciato, bitorzoluto, chiazzato): ceci, fave, carne, pittule…
static func _palla(mezzi: Vector3, scuro: Color, chiaro: Color, bozzi: float, seme: int, spicchi: int = 14) -> ArrayMesh:
	var r := _rumore(seme, 0.6 / maxf(mezzi.x, mezzi.z))
	var righe := maxi(6, spicchi * 2 / 3)
	var punto := func(i: int, a: float) -> Vector3:
		var t := -PI / 2.0 + PI * i / (righe - 1)
		var q := Vector3(cos(t) * cos(a), sin(t), cos(t) * sin(a))
		var p := q * mezzi
		return p * (1.0 + r.get_noise_3dv(p) * bozzi)
	var tinta := func(p: Vector3) -> Color:
		return scuro.lerp(chiaro, clampf(0.5 + r.get_noise_3dv(p * 1.7 + Vector3(9, 3, 1)) * 1.3, 0.0, 1.0))
	return _solido(righe, spicchi, punto, tinta)


## Un nastro lungo x: `asse(t)` dà il punto, `traverso(t)` il mezzo lato; il colore va dal bordo alla costa
static func nastro(passi: int, asse: Callable, traverso: Callable, costa: Color, bordo: Color, barca: float = 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in passi:
		for lato in 2:
			var segno := -1.0 if lato == 0 else 1.0
			var t0 := float(i) / passi
			var t1 := float(i + 1) / passi
			var p := func(t: float, k: float) -> Vector3:
				var mezzo: Vector3 = traverso.call(t)
				return (asse.call(t) as Vector3) + mezzo * k * segno + Vector3(0, absf(k) * mezzo.length() * barca, 0)
			for v: Array in [[t0, 0.0, costa], [t0, 1.0, bordo], [t1, 0.0, costa], [t1, 0.0, costa], [t0, 1.0, bordo], [t1, 1.0, bordo]]:
				st.set_color(v[2])
				st.add_vertex(p.call(v[0], v[1]))
	st.generate_normals()
	return st.commit()


## Una foglia: picciolo, costa chiara in rilievo, nervature oblique, bordo ondulato (o dentellato) e curva sua.
## `seme` cambia piega, dentelli e macchie: due foglie vicine non sono mai la stessa
static func foglia(lungo: float, largo: float, verde: Color, costa: Color, denti: float, seme: int = 0) -> ArrayMesh:
	var r := _rumore(53 + seme * 7, 55.0)
	var piega := lungo * (0.06 + 0.04 * caso(seme, 5))
	var storta := lungo * 0.07 * caso(seme, 6)
	var lati := [-1.0, -0.82, -0.6, -0.36, -0.13, 0.0, 0.13, 0.36, 0.6, 0.82, 1.0]
	var passi := 22
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in passi + 1:
		var t := float(i) / passi
		var lama := maxf(0.0, (t - 0.14) / 0.86)
		var mezzo := largo / 2.0 * pow(maxf(0.0, sin(PI * pow(lama, 0.72 + 0.12 * caso(seme, 7)))), 0.85)
		for k: float in lati:
			# lobi tondi, più fondi vicino al gambo e quasi lisci in punta, diversi fra un lato e l'altro
			var dente := denti * sin(t * TAU * (3.0 + (seme % 3) * 0.8) + (2.1 if k < 0.0 else 0.0) + seme) * (1.15 - t)
			var x := k * (mezzo * (1.0 + dente * absf(k) * 1.6) + 0.0016 * (1.0 - t))  # il picciolo resta sottile
			var y := sin(PI * t) * piega + absf(k) * mezzo * 0.34 + sin(t * 24.0 + k * 3.0 + seme) * 0.0022 * absf(k)
			var p := Vector3(x + sin(t * 2.6) * storta, y + (0.0018 if k == 0.0 else 0.0), (t - 0.5) * lungo)
			var c := verde.darkened(clampf(r.get_noise_3dv(p) * 0.45, -0.16, 0.22)).darkened(0.07 * absf(k))
			# le nervature partono dalla costa e salgono verso la punta
			if lama > 0.0 and fposmod(t * 7.0 - absf(k) * 1.5, 1.0) < 0.2:
				c = c.lerp(costa, 0.5 * (1.0 - absf(k)))
			if absf(k) < 0.14:
				c = costa.lerp(verde, clampf(t * 0.75, 0.0, 1.0))
			st.set_color(c)
			st.add_vertex(p)
	var n := lati.size()
	for i in passi:
		for j in n - 1:
			var a := i * n + j
			for v: int in [a, a + 1, a + n, a + 1, a + n + 1, a + n]:
				st.add_index(v)
	st.generate_normals()
	return st.commit()


## La sagna 'ncannulata: un nastro che si attorciglia su se stesso (`giri` 0 = ancora disteso). `seme`: tagliata a
## mano, coi bordi che vanno e vengono e la sua sfumatura di semola
static func sagna(giri: float, seme: int = 0) -> ArrayMesh:
	var pasta := Color("e8cf8e").darkened(0.1 * absf(caso(seme, 27)))
	var ricciolo := 0.0045 * minf(1.0, giri)
	var asse := func(t: float) -> Vector3:
		var a := t * giri * TAU
		return Vector3((t - 0.5) * 0.11 * (1.0 - giri * 0.035), 0.002 + 0.009 * minf(1.0, giri) + cos(a) * ricciolo, -sin(a) * ricciolo)
	var traverso := func(t: float) -> Vector3:
		var largo := 0.0135 * (1.0 + 0.16 * sin(t * 13.0 + seme * 2.1) + 0.09 * sin(t * 31.0 + seme))
		return Vector3(0, sin(t * giri * TAU), cos(t * giri * TAU)) * largo
	return nastro(44, asse, traverso, pasta.lightened(0.14), pasta.darkened(0.16))


## Lo gnocco: un cilindretto; `k` 0 liscio, 1 rigato sulla forchetta e incavato sotto. `seme` lo fa più o meno
## tozzo, bitorzoluto e infarinato
static func gnocco(k: float, seme: int = 0) -> ArrayMesh:
	var bozzi := _rumore(61 + seme, 70.0)
	var punto := func(i: int, a: float) -> Vector3:
		var t := i / 16.0 * 2.0 - 1.0
		var r := 0.0125 * sqrt(maxf(0.002, 1.0 - pow(absf(t), 4.0)))
		var p := Vector3(t * 0.019 * (1.0 + 0.16 * caso(seme, 13)), sin(a) * r, cos(a) * r)
		p *= 1.0 + bozzi.get_noise_3dv(p) * 0.22
		if p.y > 0.0:
			p.y *= 1.0 + 0.1 * k + k * 0.24 * sin(t * 19.0)
		else:
			p.y *= 0.8 - 0.35 * k * (1.0 - absf(t))
		return p
	var tinta := func(p: Vector3) -> Color:
		var solco := maxf(0.0, -sin(p.x / 0.019 * 19.0)) * k * (0.3 if p.y > 0.0 else 0.0)
		var c := Color("ecd99c").darkened(clampf(0.12 - p.y * 16.0, 0.0, 0.25) + solco + 0.08 * absf(caso(seme, 14)))
		return c.lerp(Color("fbf5e2"), clampf(bozzi.get_noise_3dv(p * 2.6) * 2.4, 0.0, 0.7))  # la farina rimasta addosso
	return _solido(17, 16, punto, tinta)


static func _fai(nome: StringName, variante: int = 0) -> ArrayMesh:
	match nome:
		&"fave":
			return _palla(Vector3(0.015, 0.0065, 0.011), Color("cdbb6e"), Color("e9dd9e"), 0.12, 2, 12)
		&"ceci":
			return _palla(Vector3(0.0095, 0.0085, 0.009), Color("c79a54"), Color("e6c27c"), 0.3, 3, 10)
		&"grano":
			return _palla(Vector3(0.0068, 0.004, 0.0045), Color("b98a43"), Color("dcb66e"), 0.1, 4, 7)
		&"pomodoro":
			var r := _rumore(5, 40.0)
			var punto := func(i: int, a: float) -> Vector3:
				var t := -PI / 2.0 + PI * i / 10.0
				var k := 0.0165 * (1.0 - 0.1 * pow(maxf(0.0, sin(t)), 8.0))
				return Vector3(cos(t) * cos(a) * k, sin(t) * 0.0155, cos(t) * sin(a) * k)
			var tinta := func(p: Vector3) -> Color:
				if p.y > 0.0135 and Vector2(p.x, p.z).length() > 0.001:
					return Color("4c7326")
				return Color("b51d0e").lerp(Color("e04a1c"), clampf(0.4 + r.get_noise_3dv(p), 0.0, 1.0))
			return _solido(11, 18, punto, tinta)
		&"cipolla":
			# uno spicchio di cipolla affettata: un arco sottile
			var asse := func(t: float) -> Vector3: return Vector3(cos(t * 2.4 - 1.2) - 0.7, 0.0, sin(t * 2.4 - 1.2)) * 0.019
			var traverso := func(t: float) -> Vector3: return Vector3(0.0042, 0.005, 0) * (sin(PI * t) + 0.15)
			return nastro(10, asse, traverso, Color("f6efe0"), Color("cfaabc"))
		&"aglio":
			return _palla(Vector3(0.0085, 0.0075, 0.0125), Color("e6dcc2"), Color("fbf5e4"), 0.18, 7, 10)
		&"peperone":
			var asse := func(t: float) -> Vector3: return Vector3((t - 0.5) * 0.048, sin(PI * t) * 0.009, 0)
			var traverso := func(t: float) -> Vector3: return Vector3(0, 0, 0.0075 * (0.6 + 0.4 * sin(PI * t)))
			return nastro(8, asse, traverso, Color("d5391f"), Color("a81c12"), 0.5)
		&"carne":
			# un pezzo squadrato e irregolare, con le venature di grasso
			var forma := _rumore(11, 34.0)
			var grasso := _rumore(12, 70.0)
			var punto := func(i: int, a: float) -> Vector3:
				var t := -PI / 2.0 + PI * i / 11.0
				var q := Vector3(cos(t) * cos(a), sin(t), cos(t) * sin(a))
				q = Vector3(signf(q.x) * pow(absf(q.x), 0.6), signf(q.y) * pow(absf(q.y), 0.6), signf(q.z) * pow(absf(q.z), 0.6))
				var p := q * Vector3(0.029, 0.017, 0.021)
				return p * (1.0 + forma.get_noise_3dv(p) * 0.6)
			var tinta := func(p: Vector3) -> Color:
				var c := Color("7c3326").lerp(Color("c47462"), clampf(0.5 + forma.get_noise_3dv(p * 2.0) * 1.4, 0.0, 1.0))
				return c.lerp(Color("eed9c4"), clampf(absf(grasso.get_noise_3dv(p)) * -9.0 + 1.1, 0.0, 0.85))
			return _solido(12, 18, punto, tinta)
		&"patata":
			return _palla(Vector3(0.022, 0.015, 0.017), Color("d9ae45"), Color("f4da85"), 0.38, 13, 9)
		&"carciofo":
			var tinta_r := _rumore(17, 90.0)
			var punto := func(i: int, a: float) -> Vector3:
				var t := i / 10.0
				var r := 0.016 * sin(PI * pow(t, 0.75)) + 0.0006
				return Vector3(cos(a) * r, maxf(-0.004, sin(a) * r * 0.55), (0.5 - t) * 0.05)
			var tinta := func(p: Vector3) -> Color:
				var c := Color("c8c57c").lerp(Color("5f7436"), clampf(0.5 - p.z * 40.0, 0.0, 1.0))
				return c.lerp(Color("5a3356"), clampf(-p.z * 90.0 - 1.1, 0.0, 1.0)).darkened(tinta_r.get_noise_3dv(p) * 0.25)
			return _solido(11, 12, punto, tinta)
		&"melanzana":
			var punto := func(i: int, a: float) -> Vector3:
				var t := i / 16.0
				var r := 0.0285 * pow(sin(PI * clampf(t * 0.94 + 0.03, 0.0, 1.0)), 0.6) * (0.68 + 0.4 * t)
				return Vector3((t - 0.5) * 0.115, sin(a) * r, cos(a) * r)
			var tinta := func(p: Vector3) -> Color:
				return Color("56752a") if p.x < -0.044 else Color("2a0f30").lerp(Color("4a1f57"), clampf(p.y * 40.0, 0.0, 1.0))
			return _solido(17, 18, punto, tinta)
		&"sedano":
			var asse := func(t: float) -> Vector3: return Vector3(sin(t * PI) * 0.008, 0.004, (t - 0.5) * 0.11)
			var traverso := func(t: float) -> Vector3: return Vector3(0.008 * (1.0 - t * 0.45), 0, 0)
			return nastro(12, asse, traverso, Color("d6e3a0"), Color("8fb14c"), 0.9)
		&"alloro":
			return foglia(0.07, 0.03, Color("2f4a1e"), Color("71893f"), 0.02, variante)
		&"basilico":
			return foglia(0.062, 0.042, Color("3f7a1e"), Color("8dbb4a"), 0.05, variante)
		&"cicoria":
			return foglia(0.12, 0.05, Color("5c8c2c"), Color("dce8b0"), 0.26, variante)
		&"tria", &"tria_fritta":
			var c := Color("c4852a") if nome == &"tria_fritta" else Color("ecd595")
			var asse := func(t: float) -> Vector3: return Vector3((t - 0.5) * 0.058, 0.002 + sin(t * 9.0) * 0.0025, sin(t * 4.0) * 0.007)
			var traverso := func(t: float) -> Vector3: return Vector3(0, 0, 0.0065)
			return nastro(12, asse, traverso, c.lightened(0.1), c.darkened(0.12), 0.25)
		&"sagne":
			return sagna(2.5)
		&"gnocchi":
			return gnocco(1.0)
		&"orecchietta":
			# una cupoletta con la schiena ruvida e il bordo più liscio
			var r := _rumore(19, 260.0)
			var punto := func(i: int, a: float) -> Vector3:
				var t := i / 8.0
				var su := 0.011 * (1.0 - t * t)
				return Vector3(cos(a) * t * 0.017, su + r.get_noise_2d(cos(a) * t * 0.017, sin(a) * t * 0.017) * 0.0016, sin(a) * t * 0.017)
			var tinta := func(p: Vector3) -> Color: return Color("e6d19a").darkened(clampf(r.get_noise_3dv(p) * 0.3, 0.0, 0.2))
			return _solido(9, 16, punto, tinta)
		&"pittula":
			return _palla(Vector3(0.029, 0.022, 0.026), Color("b4701f"), Color("edbb5c"), 0.34, 23, 20)
		&"pasticciotto":
			# l'ovale di frolla: cupola dorata, fianchi più chiari
			var punto := func(i: int, a: float) -> Vector3:
				var t := i / 12.0
				var alto: float
				var k: float
				if t < 0.4:
					alto = t / 0.4 * 0.017
					k = 0.82 + 0.45 * t
				else:
					var u := (t - 0.4) / 0.6 * PI / 2.0
					alto = 0.017 + sin(u) * 0.013
					k = maxf(0.02, cos(u))
				return Vector3(cos(a) * 0.036 * k, alto - 0.012, sin(a) * 0.027 * k)
			var tinta := func(p: Vector3) -> Color:
				return Color("efc56a").lerp(Color("c57f22"), clampf((p.y - 0.004) * 60.0, 0.0, 1.0))
			return _solido(13, 24, punto, tinta)
		&"frisa":
			# la ciambella di pane duro: sopra è la mollica tagliata, sotto la crosta
			var r := _rumore(29, 55.0)
			var punto := func(i: int, a: float) -> Vector3:
				var b := TAU * i / 14.0
				var su := sin(b) * 0.018
				if su > 0.008:
					su = 0.008
				var p := Vector3(cos(a) * (0.064 + cos(b) * 0.031), su, sin(a) * (0.064 + cos(b) * 0.031))
				return p + Vector3(0, r.get_noise_3dv(p * 2.0) * 0.008, 0)
			var tinta := func(p: Vector3) -> Color:
				var c := Color("8a5420").lerp(Color("d9b06a"), clampf((p.y + 0.004) * 110.0, 0.0, 1.0))
				return c.darkened(clampf(-r.get_noise_3dv(p * 11.0) * 1.6, 0.0, 0.45))  # i buchi della mollica
			return _solido(15, 36, punto, tinta)
		&"pane":
			# una fetta di pane di casa: la crosta scura tutto intorno, la mollica coi buchi, un poco abbrustolita
			var r := _rumore(31, 26.0)
			# gli anelli dal sotto al centro di sopra: [quanto in fuori, quota]
			var anelli := [Vector2(0.001, -0.009), Vector2(0.6, -0.009), Vector2(0.93, -0.008), Vector2(1.0, -0.003), Vector2(1.0, 0.005),
				Vector2(0.94, 0.009), Vector2(0.84, 0.01), Vector2(0.7, 0.0105), Vector2(0.55, 0.011), Vector2(0.4, 0.011), Vector2(0.26, 0.011), Vector2(0.13, 0.011), Vector2(0.001, 0.011)]
			var punto := func(i: int, a: float) -> Vector3:
				var q: Vector2 = anelli[i]
				var p := Vector3(cos(a) * 0.082 * q.x, q.y, sin(a) * 0.058 * q.x * (1.0 + 0.12 * sin(a)))
				return p * (1.0 + r.get_noise_3dv(p * 2.0) * 0.07)
			var tinta := func(p: Vector3) -> Color:
				if Vector2(p.x / 0.082, p.z / 0.062).length() > 0.82:
					return Color("8a4f1c").lerp(Color("b97b34"), clampf(0.5 + r.get_noise_3dv(p * 2.0), 0.0, 1.0))
				# mollica chiara, abbrustolita a chiazze larghe
				return Color("f0dba8").lerp(Color("cf9a4c"), clampf(r.get_noise_3dv(p) * 1.6 + 0.2, 0.0, 0.85))
			return _solido(13, 48, punto, tinta)
		&"lievito":
			return _palla(Vector3(0.012, 0.007, 0.01), Color("c9ab78"), Color("e8d5a8"), 0.55, 37, 9)
	return _palla(Vector3(0.014, 0.012, 0.014), Color("b98a43"), Color("dcb66e"), 0.2, 41, 10)


## Il carciofo intero: il cuore e tre giri di foglie
static func carciofo_intero() -> ArrayMesh:
	if _maglie.has(&"carciofo_intero"):
		return _maglie[&"carciofo_intero"]
	var st := SurfaceTool.new()
	st.append_from(_palla(Vector3(0.022, 0.026, 0.022), Color("56692f"), Color("8b9a52"), 0.1, 43), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.002, 0)))
	var spicchio := maglia(&"carciofo")
	for giro in 3:
		for i in 7:
			var a := TAU * (i + giro * 0.5) / 7.0
			var base := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, deg_to_rad(58.0 + giro * 12.0))
			var r := 0.022 - giro * 0.006
			st.append_from(spicchio, 0, Transform3D(base.scaled_local(Vector3.ONE * (0.95 - giro * 0.08)), Vector3(sin(a) * r, -0.002 + giro * 0.011, cos(a) * r)))
	st.append_from(_palla(Vector3(0.007, 0.018, 0.007), Color("5f7436"), Color("98a85c"), 0.05, 44, 8), 0, Transform3D(Basis.IDENTITY, Vector3(0, -0.034, 0)))
	_maglie[&"carciofo_intero"] = st.commit()
	return _maglie[&"carciofo_intero"]


## Il peperone intero con il picciolo
static func peperone_intero() -> ArrayMesh:
	if _maglie.has(&"peperone_intero"):
		return _maglie[&"peperone_intero"]
	var punto := func(i: int, a: float) -> Vector3:
		var t := -PI / 2.0 + PI * i / 12.0
		var k := 0.027 * (1.0 + 0.1 * cos(a * 4.0)) * (1.0 + 0.12 * sin(t))
		return Vector3(cos(t) * cos(a) * k, sin(t) * 0.03, cos(t) * sin(a) * k)
	var tinta := func(p: Vector3) -> Color: return Color("9c150c").lerp(Color("d9341b"), clampf(0.5 + p.y * 16.0, 0.0, 1.0))
	var st := SurfaceTool.new()
	st.append_from(_solido(13, 24, punto, tinta), 0, Transform3D.IDENTITY)
	st.append_from(_palla(Vector3(0.006, 0.013, 0.006), Color("42611f"), Color("6f8f36"), 0.05, 47, 8), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.032, 0)))
	_maglie[&"peperone_intero"] = st.commit()
	return _maglie[&"peperone_intero"]
