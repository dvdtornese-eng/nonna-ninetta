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
	&"uovo": "uov[ao]\\b", &"arancia": "aranci[ao]?\\b",
	# il mare: senza queste il pesce non si vedeva mai (né in pentola né nel piatto)
	&"pesce": "((?<!colla di )pesc[ei]\\b|cernia)", &"triglia": "trigli", &"baccala": "baccal", &"polpo": "polp[oi]\\b", &"seppia": "sepp(ia|ie)\\b",
	&"gambero": "gamber", &"cozza": "cozz[ae]\\b",
}

const PESCI: Array[StringName] = [&"pesce", &"triglia", &"baccala", &"polpo", &"seppia", &"gambero", &"cozza"]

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


static func veste(nome: StringName) -> StandardMaterial3D:
	return crosta() if nome in [&"pasticciotto", &"pasticciotto_aperto"] else materiale(ruvido(nome))


static func ruvido(nome: StringName) -> float:
	if nome in [&"carne", &"carne_cotta", &"bistecca"]:  # umida e lucida di sugo, non laccata
		return 0.45
	if nome in PESCI or nome in [&"pomodoro", &"peperone", &"melanzana", &"alloro", &"carciofo_cotto", &"cipolla_cotta"]:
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
	n.material_override = veste(nome)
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
## `grana` mette sopra ai bozzi grandi una crosta fitta (le fritture)
static func _palla(mezzi: Vector3, scuro: Color, chiaro: Color, bozzi: float, seme: int, spicchi: int = 14, grana: float = 0.0) -> ArrayMesh:
	var r := _rumore(seme, 0.6 / maxf(mezzi.x, mezzi.z))
	var righe := maxi(6, spicchi * 2 / 3)
	var punto := func(i: int, a: float) -> Vector3:
		var t := -PI / 2.0 + PI * i / (righe - 1)
		var q := Vector3(cos(t) * cos(a), sin(t), cos(t) * sin(a))
		var p := q * mezzi
		return p * (1.0 + r.get_noise_3dv(p) * bozzi + r.get_noise_3dv(p * 3.3 + Vector3(4, 7, 2)) * grana)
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
			var giro := [[t0, 0.0, costa], [t0, 1.0, bordo], [t1, 0.0, costa], [t1, 0.0, costa], [t0, 1.0, bordo], [t1, 1.0, bordo]]
			# le due metà vanno girate nello stesso verso: sennò in mezzo le normali si annullano e resta una riga scura
			for i_v: int in ([0, 2, 1, 3, 5, 4] if lato == 0 else [0, 1, 2, 3, 4, 5]):
				var v: Array = giro[i_v]
				st.set_color(v[2])
				st.add_vertex(p.call(v[0], v[1]))
	st.generate_normals()
	st.index()  # senza indici, unito a un pezzo che li ha il nastro spariva (le code dei pesci, la costa del sedano)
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


## La sagna 'ncannulata: un nastro di semola spesso tre millimetri che si attorciglia su se stesso (`giri`: 0 =
## ancora disteso, 3 = fatto, due spire larghe). `seme`: tagliata a mano, coi bordi che vanno e vengono e la
## sua sfumatura di semola
static func sagna(giri: float, seme: int = 0) -> ArrayMesh:
	var pasta := Color("e6c77f").darkened(0.09 * absf(caso(seme, 27)))
	var ricciolo := 0.0026 * minf(1.0, giri)
	var spire := giri * 0.65  # due giri larghi: con tre fitti, dall'alto, tornava una molla
	var fino := minf(1.0, giri / 1.5)  # attorcigliandosi il nastro si stringe
	var grana := _rumore(23 + seme, 190.0)
	var asse := func(t: float) -> Vector3:
		var a := (t + 0.025 * sin(t * 8.0 + seme)) * spire * TAU
		return Vector3((t - 0.5) * 0.11 * (1.0 - giri * 0.04), 0.0024 + 0.0085 * minf(1.0, giri) + cos(a) * ricciolo, -sin(a) * ricciolo)
	var traverso := func(t: float) -> Vector3:
		var a := (t + 0.025 * sin(t * 8.0 + seme)) * spire * TAU
		var largo := lerpf(0.0128, 0.0116, fino) * (1.0 + 0.07 * sin(t * 11.0 + seme * 2.1) + 0.04 * sin(t * 23.0 + seme))
		return Vector3(0, sin(a), cos(a)) * largo
	var passi := 40 + int(giri * 6.0)  # più si attorciglia più anelli servono, sennò si vedono le facce
	var lati := [-1.0, -0.62, 0.0, 0.62, 1.0]
	var n := lati.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for faccia in 2:  # sopra e sotto
		var segno := 1.0 if faccia == 0 else -1.0
		for i in passi + 1:
			var t := float(i) / passi
			var mezzo: Vector3 = traverso.call(t)
			var avanti: Vector3 = (asse.call(minf(1.0, t + 0.01)) as Vector3) - (asse.call(maxf(0.0, t - 0.01)) as Vector3)
			var su := mezzo.cross(avanti).normalized()
			for k: float in lati:
				# più spesso nel mezzo, sottile sul bordo, dove resta la semola chiara del taglio
				var p: Vector3 = (asse.call(t) as Vector3) + mezzo * k + su * segno * 0.0017 * (1.0 - 0.45 * k * k)
				var g := grana.get_noise_3dv(p)
				var c := pasta.darkened(clampf(g * 0.45, 0.0, 0.17) + (0.17 if faccia == 1 else 0.0)).lightened(clampf(-g * 0.5, 0.0, 0.22))
				st.set_color(c.lerp(Color("f6e8c2"), 0.45 if absf(k) > 0.9 else 0.0))
				st.add_vertex(p)
	for faccia in 2:
		for i in passi:
			for j in n - 1:
				var a := faccia * (passi + 1) * n + i * n + j
				for v: int in [a, a + 1, a + n, a + 1, a + n + 1, a + n]:
					st.add_index(v)
	for lato in [0, n - 1]:  # i due orli
		for i in passi:
			var a: int = i * n + lato
			var b: int = a + (passi + 1) * n
			for v: int in [a, b, a + n, b, b + n, a + n]:
				st.add_index(v)
	st.generate_normals()
	return st.commit()


## Lo gnocco: un cilindretto; `k` 0 liscio, 1 rigato sulla forchetta e incavato sotto. `seme` lo fa più o meno
## tozzo, bitorzoluto e infarinato
static func gnocco(k: float, seme: int = 0) -> ArrayMesh:
	var bozzi := _rumore(61 + seme, 70.0)
	# fatti a mano: chi più lungo, chi più grosso, col taglio di sbieco, un poco curvo e rigato a modo suo
	var grosso := 1.0 + 0.18 * caso(seme, 12)
	var sbieco := 0.5 * caso(seme, 11)
	var curva := 0.004 * caso(seme, 10)
	var fitte := 19.0 + 4.0 * caso(seme, 9)
	var fase := 1.4 * caso(seme, 8)
	var scuro := caso(seme, 6)
	var punto := func(i: int, a: float) -> Vector3:
		var t := i / 16.0 * 2.0 - 1.0
		var r := 0.0125 * grosso * sqrt(maxf(0.002, 1.0 - pow(absf(t), 4.0)))
		var p := Vector3(t * 0.019 * (1.0 + 0.24 * caso(seme, 13)), sin(a) * r, cos(a) * r)
		p.x += p.z * sbieco * smoothstep(0.5, 1.0, absf(t))
		p.z += curva * (t * t * 2.0 - 0.6)
		p *= 1.0 + bozzi.get_noise_3dv(p) * 0.26
		if p.y > 0.0:
			p.y *= 1.0 + 0.1 * k + k * 0.24 * sin(t * fitte + fase)
		else:
			p.y *= 0.8 - 0.35 * k * (1.0 - absf(t))
		return p
	var tinta := func(p: Vector3) -> Color:
		var solco := maxf(0.0, -sin(p.x / 0.019 * fitte + fase)) * k * (0.3 if p.y > 0.0 else 0.0)
		var c := Color("ecd99c").lerp(Color("dfbd6a") if scuro > 0.0 else Color("f6ecc6"), absf(scuro) * 0.7).darkened(clampf(0.12 - p.y * 16.0, 0.0, 0.25) + solco + 0.08 * absf(caso(seme, 14)))
		return c.lerp(Color("fbf5e2"), clampf(bozzi.get_noise_3dv(p * 2.6) * 2.4, 0.0, 0.7))  # la farina rimasta addosso
	return _solido(17, 16, punto, tinta)


## La costa di sedano a doccia, con il ciuffo di foglie in cima: da sola la costa pareva un bastoncino
static func _sedano() -> ArrayMesh:
	var asse := func(t: float) -> Vector3: return Vector3(sin(t * PI) * 0.008, 0.004, (t - 0.5) * 0.1)
	var traverso := func(t: float) -> Vector3: return Vector3(0.0095 * (1.0 - t * 0.4), 0, 0)
	var st := SurfaceTool.new()
	st.append_from(nastro(12, asse, traverso, Color("d6e3a0"), Color("8fb14c"), 0.9), 0, Transform3D.IDENTITY)
	for k in 5:
		var giro := (k - 2) * 0.5
		var lunga := 0.032 - 0.004 * absi(k - 2)
		var f := foglia(lunga, lunga * 0.62, Color("4c7d20"), Color("9cc25a"), 0.3, k)
		# le foglie nascono lungo x: la punta della costa guarda +z
		var base := Basis(Vector3.UP, -PI / 2.0 + giro)
		st.append_from(f, 0, Transform3D(base, Vector3(0, 0.006 + 0.0012 * k, 0.048) + base.x * lunga * 0.45))
	return st.commit()


## La tria fritta: due fettucce arricciate una sull'altra, che si torcono mentre gonfiano
static func _ricciolo(variante: int) -> ArrayMesh:
	var oro := Color("d29a36")
	var tutta := SurfaceTool.new()
	for n in 2:
		var fase := n * 2.6 + variante * 1.3
		var asse := func(t: float) -> Vector3:
			var a := t * TAU * 1.1 + fase
			var r := 0.0125 + 0.004 * sin(t * 7.0 + n)
			return Vector3(cos(a) * r + (t - 0.5) * (0.016 - n * 0.03), 0.0035 + n * 0.0045 + sin(t * 13.0 + fase) * 0.0022, sin(a) * r * 0.75)
		var traverso := func(t: float) -> Vector3:
			var a := t * TAU * 1.1 + fase
			var su := 0.5 + 0.5 * sin(t * 9.0 + fase)
			return (Vector3(cos(a), 0, sin(a)) * (1.0 - su * 0.6) + Vector3.UP * su * 0.75).normalized() * 0.0042 * (1.0 + 0.22 * sin(t * 23.0))
		tutta.append_from(nastro(20, asse, traverso, oro.lightened(0.16), oro.darkened(0.2), 0.2), 0, Transform3D.IDENTITY)
	return tutta.commit()


static func _fai(nome: StringName, variante: int = 0) -> ArrayMesh:
	match nome:
		&"fave":
			return _palla(Vector3(0.015, 0.0065, 0.011), Color("cdbb6e"), Color("e9dd9e"), 0.12, 2, 20)
		&"ceci":
			return _palla(Vector3(0.0095, 0.0085, 0.009), Color("bd8432"), Color("f0cd82"), 0.3, 3, 20)
		&"fagiolo":  # borlotto: un ovale schiacciato, chiaro chiazzato di rosso
			return _palla(Vector3(0.0125, 0.0068, 0.0076), Color("6e2c22"), Color("c9906e"), 0.08, 6, 18)
		&"ditalino":  # la pasta corta: un cannellino bucato, coricato
			var tubo := [Vector2(-1, 1), Vector2(1, 1), Vector2(1, 0.58), Vector2(-1, 0.58), Vector2(-1, 1)]
			var punto := func(i: int, a: float) -> Vector3:
				var q: Vector2 = tubo[i]
				return Vector3(q.x * 0.0078, sin(a) * q.y * 0.0075, cos(a) * q.y * 0.0075)
			var tinta := func(p: Vector3) -> Color:
				return Color("f2dc98") if absf(p.x) < 0.0075 else Color("d9b866")
			return _solido(tubo.size(), 14, punto, tinta)
		&"grano":
			return _palla(Vector3(0.0068, 0.004, 0.0045), Color("b98a43"), Color("dcb66e"), 0.1, 4, 14)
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
		&"aglio":  # lo spicchio: pancia tonda, punta, velo bianco venato di viola (la pallina pareva un sassolino)
			var punto := func(i: int, a: float) -> Vector3:
				var t := i / 12.0
				var r := 0.0082 * pow(sin(PI * clampf(t * 0.9 + 0.06, 0.0, 1.0)), 0.8) * (1.0 - 0.6 * t * t)
				return Vector3(cos(a) * r, sin(a) * r * (0.85 if sin(a) > 0.0 else 0.45), (t - 0.45) * 0.03)
			var tinta := func(p: Vector3) -> Color:
				var vena := pow(absf(sin(atan2(p.y, p.x) * 3.0 + p.z * 90.0)), 6.0)
				return Color("f7f0e0").lerp(Color("b283a0"), vena * 0.6).lerp(Color("c9ae7e"), clampf(p.z * 80.0 - 0.3, 0.0, 1.0))
			return _solido(13, 14, punto, tinta)
		&"uovo":  # intero col guscio: un capo più stretto dell'altro
			var r := _rumore(43, 260.0)
			var punto := func(i: int, a: float) -> Vector3:
				var t := -PI / 2.0 + PI * i / 14.0
				var largo := 0.0185 * cos(t) * (1.0 - 0.13 * sin(t))
				return Vector3(sin(t) * 0.0245, sin(a) * largo, cos(a) * largo)
			var tinta := func(p: Vector3) -> Color:
				return Color("e3bd92").darkened(clampf(r.get_noise_3dv(p) * 0.35, -0.0, 0.16))
			return _solido(15, 18, punto, tinta)
		&"arancia":  # la buccia a puntini col picciolo verde
			var r := _rumore(45, 300.0)
			var punto := func(i: int, a: float) -> Vector3:
				var t := -PI / 2.0 + PI * i / 14.0
				return Vector3(cos(t) * cos(a), sin(t) * 0.95, cos(t) * sin(a)) * 0.031
			var tinta := func(p: Vector3) -> Color:
				if p.y > 0.0285:
					return Color("5a6a24")
				return Color("e8780c").lerp(Color("f79a1c"), clampf(0.5 + r.get_noise_3dv(p) * 1.4, 0.0, 1.0))
			return _solido(15, 22, punto, tinta)
		&"peperone":
			var asse := func(t: float) -> Vector3: return Vector3((t - 0.5) * 0.048, sin(PI * t) * 0.009, 0)
			var traverso := func(t: float) -> Vector3: return Vector3(0, 0, 0.0075 * (0.6 + 0.4 * sin(PI * t)))
			return nastro(8, asse, traverso, Color("d5391f"), Color("a81c12"), 0.5)
		&"carne", &"carne_cotta":
			return (load("res://cucina/cibo_cotto.gd") as GDScript).call(&"carne", nome == &"carne_cotta")
		&"bistecca", &"patata_rosolata", &"cipolla_cotta", &"spicchio_cotto", &"cozza", &"fetta_patata", &"fetta_zucchina", &"pesce", &"triglia", &"baccala", &"polpo", &"seppia", &"gambero":
			return (load("res://cucina/cibo_cotto.gd") as GDScript).call(nome)
		&"carciofo_cotto":
			return maglia(&"spicchio_cotto", variante)
		&"polpetta":  # tonda, rosolata, macchiata di prezzemolo e velata di sugo
			return _palla(Vector3(0.0185, 0.017, 0.0185), Color("5c230e"), Color("b05a24"), 0.2, 47, 24, 0.08)
		&"patata":
			return _palla(Vector3(0.022, 0.015, 0.017), Color("d9ae45"), Color("f4da85"), 0.3, 13, 20)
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
			return _sedano()
		&"alloro":
			return foglia(0.07, 0.03, Color("2f4a1e"), Color("71893f"), 0.02, variante)
		&"basilico":
			return foglia(0.062, 0.042, Color("3f7a1e"), Color("8dbb4a"), 0.05, variante)
		&"cicoria":
			return foglia(0.12, 0.05, Color("5c8c2c"), Color("dce8b0"), 0.26, variante)
		&"tria_fritta":
			return _ricciolo(variante)
		&"tria":
			var c := Color("e6c479")
			# la fettuccia corta e larga, ondulata: l'orlo scuro la stacca dal brodo
			var asse := func(t: float) -> Vector3: return Vector3((t - 0.5) * 0.064, 0.003 + sin(t * 9.0) * 0.003, sin(t * 4.0) * 0.009)
			var traverso := func(t: float) -> Vector3: return Vector3(0, sin(t * 12.0) * 0.0014, 0.0078)
			return nastro(14, asse, traverso, c.lightened(0.28), c.darkened(0.14), 0.3)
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
			return _palla(Vector3(0.029, 0.022, 0.026), Color("a35f18"), Color("efc063"), 0.46, 23, 26, 0.2)
		&"pasticciotto":
			return _pasticciotto(variante == 1)
		&"pasticciotto_aperto":
			return _pasticciotto_aperto()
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
			return _palla(Vector3(0.012, 0.007, 0.01), Color("c9ab78"), Color("e8d5a8"), 0.45, 37, 18)
	return _palla(Vector3(0.014, 0.012, 0.014), Color("b98a43"), Color("dcb66e"), 0.2, 41, 18)


## Il pasticciotto leccese: ovale di frolla col fianco dello stampo, l'orlo cotto più scuro che sborda e la
## cupola lucida d'uovo, chiazzata dal forno. [quanto in fuori (1 = bordo dell'ovale), quota]
const OVALE := Vector2(0.037, 0.026)  ## mezzi assi
const SAGOMA_PASTICCIOTTO := [Vector2(0.02, 0.0), Vector2(0.72, 0.0), Vector2(0.81, 0.002), Vector2(0.87, 0.0065), Vector2(0.93, 0.0125),
	Vector2(0.97, 0.0175), Vector2(1.06, 0.0198), Vector2(1.065, 0.0232), Vector2(0.97, 0.0238), Vector2(0.95, 0.026), Vector2(0.905, 0.0302),
	Vector2(0.82, 0.0346), Vector2(0.69, 0.0382), Vector2(0.53, 0.041), Vector2(0.36, 0.0426), Vector2(0.19, 0.0434), Vector2(0.02, 0.0438)]


## La sagoma campionata fitta a passi uguali: serve alle chiazze del colore
static func _sagoma_pasticciotto(righe: int) -> Array[Vector2]:
	var lunghe := PackedFloat32Array([0.0])
	for i in range(1, SAGOMA_PASTICCIOTTO.size()):
		var a: Vector2 = SAGOMA_PASTICCIOTTO[i - 1] * Vector2(0.032, 1.0)
		var b: Vector2 = SAGOMA_PASTICCIOTTO[i] * Vector2(0.032, 1.0)
		lunghe.append(lunghe[i - 1] + a.distance_to(b))
	var s: Array[Vector2] = []
	var k := 0
	for r in righe:
		var d := lunghe[lunghe.size() - 1] * r / (righe - 1)
		while k < lunghe.size() - 2 and lunghe[k + 1] < d:
			k += 1
		var t := clampf((d - lunghe[k]) / maxf(0.000001, lunghe[k + 1] - lunghe[k]), 0.0, 1.0)
		s.append((SAGOMA_PASTICCIOTTO[k] as Vector2).lerp(SAGOMA_PASTICCIOTTO[k + 1], t))
	return s


## Un punto della buccia all'angolo `a`: rigature leggere dello stampo, orlo che va e viene, cupola mai liscia
static func _buccia(q: Vector2, a: float, bozzi: FastNoiseLite) -> Vector3:
	var k := q.x
	if q.y < 0.019:
		k *= 1.0 + 0.014 * sin(a * 24.0) * clampf(q.y / 0.006, 0.0, 1.0)
	var p := Vector3(cos(a) * OVALE.x * k, q.y, sin(a) * OVALE.y * k)
	var orlo := clampf(1.0 - absf(q.y - 0.0216) / 0.0045, 0.0, 1.0) * clampf((q.x - 0.9) * 8.0, 0.0, 1.0)
	var onda := 1.0 + orlo * (0.02 * sin(a * 11.0 + 1.3) + bozzi.get_noise_3dv(p * 1.6) * 0.07)
	p.x *= onda
	p.z *= onda
	p.y += bozzi.get_noise_3dv(p) * 0.0028 * smoothstep(0.024, 0.033, q.y)
	return p


## Il colore della frolla in quel punto: cotta (uovo e forno) o cruda, ancora da infornare
static func _cottura(p: Vector3, macchie: FastNoiseLite, crudo: bool) -> Color:
	var k := Vector2(p.x / OVALE.x, p.z / OVALE.y).length()
	var n := macchie.get_noise_3dv(p)
	if crudo:
		if p.y < 0.0215:
			return Color("e8cd8e").darkened(clampf(n * 0.25, 0.0, 0.1))
		return Color("f1d074").lerp(Color("e0ab44"), clampf(0.4 + n * 1.4, 0.0, 1.0))
	if p.y < 0.0188:  # il fianco: dorato, più bruno verso l'orlo
		var fianco := Color("e6b866").lerp(Color("bd7526"), clampf((p.y - 0.005) / 0.013, 0.0, 1.0))
		return fianco.darkened(clampf(n * 0.4, 0.0, 0.16)).lightened(clampf(-n * 0.3, 0.0, 0.12))
	if p.y < 0.026 and k > 0.93:  # l'orlo, cotto più di tutto
		return Color("7a3a0c").lerp(Color("b36b20"), clampf(0.5 + n * 1.5, 0.0, 1.0))
	# la cupola: dorata attorno, bruna in cima, con le bruciature e le zone dove l'uovo è più sottile
	var centro := clampf(1.0 - k / 0.86, 0.0, 1.0)
	var c := Color("e3a23a").lerp(Color("a3500f"), smoothstep(0.1, 0.72, centro))
	c = c.lerp(Color("6e2d07"), clampf(n * 2.4 - 0.45, 0.0, 0.7))
	return c.lerp(Color("efba52"), clampf(-n * 2.0 - 0.45, 0.0, 0.55))


static func _pasticciotto(crudo: bool) -> ArrayMesh:
	var sagoma := _sagoma_pasticciotto(34)
	var bozzi := _rumore(67, 70.0)
	var macchie := _rumore(71, 72.0)
	var punto := func(i: int, a: float) -> Vector3: return _buccia(sagoma[i], a, bozzi)
	var tinta := func(p: Vector3) -> Color: return _cottura(p, macchie, crudo)
	return _solido(sagoma.size(), 52, punto, tinta)


## Uno spezzato a metà per il lungo del lato corto: la crosta attorno, la frolla e la crema gialla dentro.
## Il taglio guarda verso -x
static func _pasticciotto_aperto() -> ArrayMesh:
	var sagoma := _sagoma_pasticciotto(34)
	var bozzi := _rumore(67, 70.0)
	var macchie := _rumore(71, 72.0)
	var spicchi := 26
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in sagoma.size():
		for j in spicchi + 1:
			var p := _buccia(sagoma[i], -PI / 2.0 + PI * j / spicchi, bozzi)
			st.set_color(_cottura(p, macchie, false))
			st.add_vertex(p)
	for i in sagoma.size() - 1:
		for j in spicchi:
			var a := i * (spicchi + 1) + j
			for k: int in [a, a + 1, a + spicchi + 1, a + 1, a + spicchi + 2, a + spicchi + 1]:
				st.add_index(k)
	st.generate_normals()
	var tutto := st.commit()
	# la faccia del taglio: l'orlo della buccia e, dentro, due anelli di frolla e la crema
	var giro: Array[Vector3] = []
	for i in sagoma.size():
		giro.append(_buccia(sagoma[i], PI / 2.0, bozzi))
	for i in range(sagoma.size() - 1, -1, -1):
		giro.append(_buccia(sagoma[i], -PI / 2.0, bozzi))
	var cuore := Vector3(0.0, 0.021, 0.0)
	var verso := func(p: Vector3, fuori: float) -> Vector3:
		return Vector3(0.0, cuore.y + (p.y - cuore.y) * fuori, clampf(p.z * fuori, -OVALE.y * fuori, OVALE.y * fuori))
	# [quanto del giro, colore]; le righe doppie fanno uno stacco netto fra crosta, frolla e crema
	var anelli := [[1.0, Color.TRANSPARENT], [0.92, Color("d69a44")], [0.86, Color("f2d291")], [0.72, Color("edc67a")],
		[0.71, Color("fbe06a")], [0.45, Color("f7cc35")], [0.001, Color("eeb224")]]
	var faccia := SurfaceTool.new()
	faccia.begin(Mesh.PRIMITIVE_TRIANGLES)
	faccia.set_normal(Vector3.LEFT)
	var vertice := func(r: int, n: int) -> void:
		var p: Vector3 = giro[n % giro.size()]
		var fuori: float = anelli[r][0]
		var q: Vector3 = p if r == 0 else verso.call(p, fuori)
		if r >= 4:  # la crema fa un poco di pancia
			q.x = -0.0022 * (1.0 - fuori) - 0.0006
			q.y += bozzi.get_noise_3dv(p * 3.0) * 0.001
		faccia.set_color(_cottura(p, macchie, false) if r == 0 else anelli[r][1])
		faccia.add_vertex(q)
	for r in anelli.size() - 1:
		for n in giro.size():
			for v: Array in [[r, n], [r + 1, n], [r, n + 1], [r, n + 1], [r + 1, n], [r + 1, n + 1]]:
				vertice.call(v[0], v[1])
	faccia.commit(tutto)
	return tutto


## La crosta lucida d'uovo: i colori stanno nei vertici, la grana della frolla in una tessitura
static func crosta() -> StandardMaterial3D:
	if not _materiali.has(&"crosta"):
		var m := materiale(0.34).duplicate() as StandardMaterial3D
		m.albedo_texture = Forme.grana("crosta")
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 11.0
		_materiali[&"crosta"] = m
	return _materiali[&"crosta"]


## Dolci da forno e impasti rustici: il colore dei vertici con sopra una grana fitta, e niente lucido (erano di plastica)
static func granoso() -> StandardMaterial3D:
	if not _materiali.has(&"granoso"):
		var m := materiale(0.92).duplicate() as StandardMaterial3D
		m.albedo_texture = Forme.grana("crosta")
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 15.0
		m.metallic_specular = 0.2
		_materiali[&"granoso"] = m
	return _materiali[&"granoso"]


## La buccia degli agrumi: pori fitti e piccolissimi, veri punto per punto (nei vertici venivano macchie)
static func bucciato() -> StandardMaterial3D:
	if not _materiali.has(&"bucciato"):
		var m := materiale(0.4).duplicate() as StandardMaterial3D
		m.albedo_texture = Forme.grana("pori")
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 13.0
		_materiali[&"bucciato"] = m
	return _materiali[&"bucciato"]


## Il carciofo intero: il cuore e tre giri di foglie
static func carciofo_intero() -> ArrayMesh:
	if not _maglie.has(&"carciofo_intero"):
		_maglie[&"carciofo_intero"] = (load("res://cucina/cibo_cotto.gd") as GDScript).call(&"carciofo_intero")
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
