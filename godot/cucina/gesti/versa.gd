extends GestoMani
## Versare l'olio o il vino, versare l'acqua, spolverare sale e farina: tenendo premuto la brocca (o la ciotolina)
## si inclina; il filo o la pioggia vanno dove sta il dito e la terrina si riempie.

const R := 0.12
const Mescola := preload("res://cucina/gesti/mescola.gd")
## dove finisce: [raggio dello specchio a vuoto e da pieno, quanto sale il livello, quanto il dito lo sposta, quanto più su sta la brocca]
const MISURE := {&"ciotola": [0.064, 0.112, 0.042, R * 0.6, 0.0], &"pentola": [0.084, 0.114, 0.042, R * 0.5, 0.025],
	&"stampo": [0.1, 0.12, 0.034, R * 0.5, 0.0], &"cassetta": [0.098, 0.11, 0.036, R * 0.4, 0.0], &"vaso": [0.059, 0.059, 0.1, 0.025, 0.05], &"bottiglia": [0.034, 0.034, 0.11, 0.008, 0.09]}

## che cosa può stare già nella pentola o nel vaso
const DENTRO := [&"carne", &"uovo", &"arancia", &"pomodoro", &"cipolla", &"patata", &"carciofo", &"fave", &"ceci", &"grano", &"cicoria", &"peperone", &"aglio", &"sedano", &"alloro", &"pesce", &"triglia", &"baccala", &"polpo", &"seppia", &"gambero", &"cozza"]

var verso_che: StringName = &"ciotola"
var _colonna: MeshInstance3D  ## nei vasi e nelle bottiglie il liquido si vede di fianco

var modo: StringName = &"pour"  ## pour, water, sprinkle
var _brocca := Node3D.new()
var _filo: MeshInstance3D
var _acqua := false
var _specchio: ShaderMaterial
var _tinta_filo := Color.WHITE
var _fondo: MeshInstance3D
var _onde: Array[MeshInstance3D] = []  ## i cerchi dove cade il filo
var _t_onda := 0.0
var _t_polvere := 0.0
var _pioggia: CPUParticles3D
var _granelli: MultiMeshInstance3D
var _china := 0.0
var _dove := Vector3.ZERO
var _dentro: StringName = &""  ## che cosa c'è già nella terrina (fave a bagno, frisa, lievito…)
var _ammollo: Array[MultiMeshInstance3D] = []


func prepara() -> void:
	tieni_fermo = true
	modo = StringName(str(passo.get("azione", "pour")))
	raggio = 0.19 if modo == &"sprinkle" else 0.205
	alto = 0.19
	piano = 0.05
	elevazione = 46.0
	centro = Vector3(0, 0.09, 0)
	istruzione = "Tieni il dito giù e gira" if modo == &"sprinkle" else "Tieni premuto per versare"
	var colore := Color("d6a520")
	_acqua = modo == &"water" or ha_parola(["acqua"])
	if _acqua:
		colore = Color(0.5, 0.74, 0.86)
	elif ha_parola(["latte"]):
		colore = Color("f4efe2")
	elif ha_parola(["vino", "mosto", "vincotto"]):
		colore = Color("741c22")
	elif ha_parola(["salsa", "passata", "pomodor", "sugo"]):
		colore = Color("b23a1c")
	elif ha_parola(["salamoia"]):
		_acqua = true
		colore = Color(0.62, 0.74, 0.6)
	elif not ha_parola(["olio"]):
		# il passo non nomina il liquido: lo dice il titolo («versalo nel bicchiere», «imbottiglia la conserva»)
		if Cibo.dice(ricetta_nome, "caffè"):
			colore = Color("3b2012")
		elif Cibo.dice(ricetta_nome, "pomodor"):
			colore = Color("b23a1c")
		elif Cibo.dice(ricetta_nome, "aranc") and Cibo.dice(ricetta_nome, "(conserva|marmellat)"):
			colore = Color("e8821a")
	verso_che = dove_finisce(testo_passo(), str(passo.get("luogo", "")))
	var impasto := verso_che in [&"stampo", &"cassetta"] and not _acqua and not ha_parola(["olio", "vino", "latte", "sugo", "salsa", "liquore"])
	if impasto:
		colore = Color("e8bd6c")
	var polvere := Color("fbf7ec")
	if ha_parola(["zucchero", "sale"]):
		polvere = Color.WHITE
	elif ha_parola(["cannella", "cacao", "pepe"]):
		polvere = Color("7a4526")
	elif ha_parola(["origano", "prezzemolo", "menta", "basilico"]):
		polvere = Color("5c7a2c")
	elif ha_parola(["formaggio", "pecorino", "mandorl"]):
		polvere = Color("eed9a0")
	elif ha_parola(["pangrattato", "mollica"]):
		polvere = Color("c89650")
	Forme.ombra(self, 0.36, 0.36, Vector3(0, -0.008, 0), 0.6)
	_fai_recipiente()
	add_child(_brocca)
	if modo == &"sprinkle":
		var ciotola := [Vector2(0.001, -0.02), Vector2(0.03, -0.018), Vector2(0.046, 0.012), Vector2(0.049, 0.018), Vector2(0.043, 0.017), Vector2(0.028, -0.008), Vector2(0.001, -0.01)]
		Forme.pezzo(_brocca, Forme.tornio(ciotola, 28), Forme.coccio())
		# nella ciotolina un mucchietto granuloso, non un disco liscio
		var mucchietto := Forme.materiale(Color.WHITE, 0.95)
		mucchietto.albedo_texture = Forme.tessitura("polvere" + polvere.to_html(), polvere.darkened(0.2), polvere, Vector2.ONE, 0.3)
		mucchietto.uv1_triplanar = true
		mucchietto.uv1_scale = Vector3.ONE * 12.0
		Forme.pezzo(_brocca, Forme.grumi(Forme.tornio(Forme.sagoma_palla(0.036, 0.019, 12), 28), 0.008), mucchietto, Vector3(0, -0.006, 0))
		_pioggia = Forme.nuvola(self, 60, 0.42, 0.006, polvere, Vector3(0, -1.2, 0), 0.05, 180.0)
		_pioggia.emission_sphere_radius = 0.022
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var grano := SphereMesh.new()
		grano.radius = 0.0028
		grano.height = 0.004
		grano.radial_segments = 6
		grano.rings = 3
		mm.mesh = grano
		mm.instance_count = 520
		mm.visible_instance_count = 0
		var r := RandomNumberGenerator.new()
		r.seed = 7
		for i in 520:
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * r.randf_range(0.7, 1.5)), Vector3.ZERO))
		_granelli = MultiMeshInstance3D.new()
		_granelli.multimesh = mm
		_granelli.material_override = Forme.materiale(polvere, 0.9)
		_granelli.custom_aabb = AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 0.1, 0.4))
		add_child(_granelli)
	else:
		var brocca := [Vector2(0.001, -0.06), Vector2(0.038, -0.058), Vector2(0.056, -0.02), Vector2(0.046, 0.025), Vector2(0.028, 0.045), Vector2(0.036, 0.068), Vector2(0.031, 0.067), Vector2(0.022, 0.045), Vector2(0.001, 0.03)]
		Forme.pezzo(_brocca, Forme.tornio(brocca, 32), Forme.coccio())
		var ansa := TorusMesh.new()
		ansa.inner_radius = 0.028
		ansa.outer_radius = 0.041
		ansa.rings = 20
		ansa.ring_segments = 8
		var a := Forme.pezzo(_brocca, ansa, Forme.coccio(), Vector3(0.056, 0.01, 0))
		a.rotation.x = deg_to_rad(90.0)
		var liquido := Forme.materiale(colore, 0.6 if impasto else 0.08)
		liquido.metallic_specular = 0.3 if impasto else 0.8
		_tinta_filo = colore
		_riempi()
		if modo == &"water" or _dentro != &"":
			liquido.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			liquido.albedo_color.a = 0.42 if _dentro != &"" else 0.66
		var c := CylinderMesh.new()
		c.top_radius = 0.009
		c.bottom_radius = 0.006
		c.height = 1.0
		c.radial_segments = 10
		c.cap_top = false
		c.cap_bottom = false
		_filo = Forme.pezzo(self, c, liquido)
		_filo.visible = false
		var specchio: Mesh = _scatola(Vector3(2.0, 0.002, 1.0)) if verso_che == &"cassetta" else Forme.tornio([Vector2(1.0, 0.0), Vector2(0.7, 0.001), Vector2(0.001, 0.002)], 40)
		_fondo = Forme.pezzo(self, specchio, liquido, Vector3(0, 0.012, 0))
		if verso_che in [&"vaso", &"bottiglia"]:
			var tondo := CylinderMesh.new()
			tondo.top_radius = MISURE[verso_che][1]
			tondo.bottom_radius = MISURE[verso_che][1]
			tondo.height = 1.0
			tondo.radial_segments = 32
			tondo.cap_top = false
			_colonna = Forme.pezzo(self, tondo, liquido)
			_colonna.visible = false
		if _acqua:
			_specchio = _fai_acqua(colore, 0.36 if _dentro != &"" else 0.62, true)
			_fondo.material_override = _specchio
			_filo.material_override = _fai_acqua(colore.lightened(0.15), 0.7, false)
		_fondo.visible = false
		_pioggia = Forme.nuvola(self, 24, 0.36, 0.0105, colore.lightened(0.2), Vector3(0, -1.6, 0), 0.32, 60.0)
		var cerchio := TorusMesh.new()
		cerchio.inner_radius = 0.86
		cerchio.outer_radius = 1.0
		cerchio.rings = 24
		cerchio.ring_segments = 3
		for i in 2:
			var chiaro := Forme.materiale(Color(colore.lightened(0.45), 0.0), 0.2)
			chiaro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			chiaro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var o := Forme.pezzo(self, cerchio, chiaro)
			o.visible = false
			_onde.append(o)
	_pioggia.emitting = false
	_brocca.position = Vector3(0.1, 0.2, -0.01)
	_mani_al_lavoro(1.0)


func _fai_acqua(colore: Color, velo: float, disco: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://cucina/acqua.gdshader")
	m.set_shader_parameter(&"colore", Color(colore, velo))
	m.set_shader_parameter(&"disco", 1.0 if disco else 0.0)
	m.set_shader_parameter(&"mosso", 0.0 if calmo else 1.0)
	return m


## Lo dicono le parole del passo: vasi e bottiglie, stampo, pentola (tutto quello che si versa al focolare), se no la terrina
static func dove_finisce(testo: String, luogo: String) -> StringName:
	if Cibo.dice(testo, "(invasa|vas[oi]\\b|vasett|capasa|bicchiere in cui)"):
		return &"vaso"
	if Cibo.dice(testo, "bottiglie in (una |la )?(caldaia|pentola)"):
		return &"pentola"
	if Cibo.dice(testo, "(imbottigli|bottigli|fiasco)"):
		return &"bottiglia"
	if Cibo.dice(testo, "(plum[- ]?cake|a cassetta)") and Cibo.dice(testo, "stampo"):
		return &"cassetta"
	if Cibo.dice(testo, "(stampo|sorbettiera)"):
		return &"stampo"
	if luogo == "focolare" or Cibo.dice(testo, "(pentola|pignata|casseruola|coccio|tegame|padella)"):
		return &"pentola"
	return &"ciotola"


func _fai_recipiente() -> void:
	var vetro := ShaderMaterial.new()
	vetro.shader = preload("res://cucina/vetro.gdshader")
	vetro.render_priority = 1  # davanti al liquido che contiene
	var orlo := TorusMesh.new()
	orlo.rings = 48
	orlo.ring_segments = 6
	match verso_che:
		&"pentola":
			Forme.pezzo(self, Forme.tornio(Mescola.tegame(R * 1.04), 48), Forme.coccio())
			for lato: float in [-1.0, 1.0]:
				orlo.inner_radius = 0.02
				orlo.outer_radius = 0.034
				Forme.pezzo(self, orlo, Forme.coccio(), Vector3(lato * R * 1.2, 0.085, 0))
			if ha_parola(["bottiglie"]):
				_bottiglie(vetro)
		&"cassetta":
			# stampo da plum cake: fondo, quattro sponde svasate e la carta forno che sporge
			var latta := Forme.materiale(Color("8f8a82"), 0.32, 0.7)
			var carta := Forme.materiale(Color("e9ddc2"), 0.85)
			Forme.pezzo(self, _scatola(Vector3(0.24, 0.008, 0.116)), latta, Vector3(0, -0.004, 0))
			for lato: float in [-1.0, 1.0]:
				var lunga := Forme.pezzo(self, _scatola(Vector3(0.252, 0.072, 0.007)), latta, Vector3(0, 0.03, lato * 0.063))
				lunga.rotation.x = lato * 0.16
				var corta := Forme.pezzo(self, _scatola(Vector3(0.007, 0.072, 0.13)), latta, Vector3(lato * 0.127, 0.03, 0))
				corta.rotation.z = -lato * 0.16
				var lembo := Forme.pezzo(self, _scatola(Vector3(0.23, 0.014, 0.004)), carta, Vector3(0, 0.069, lato * 0.066))
				lembo.rotation.x = lato * 0.3
		&"stampo":
			Forme.pezzo(self, Forme.tornio([Vector2(0.001, -0.008), Vector2(R * 0.92, -0.008), Vector2(R * 1.1, 0.058), Vector2(R * 1.04, 0.06), Vector2(R * 0.91, 0.008), Vector2(0.001, 0.008)], 24),
				Forme.materiale(Color("9a958c"), 0.3, 0.7))
		&"vaso", &"bottiglia":
			var sagoma := [Vector2(0.001, -0.006), Vector2(0.06, -0.006), Vector2(0.066, 0.006), Vector2(0.066, 0.11), Vector2(0.054, 0.122), Vector2(0.054, 0.136)]
			if verso_che == &"bottiglia":
				sagoma = [Vector2(0.001, -0.006), Vector2(0.036, -0.006), Vector2(0.041, 0.006), Vector2(0.041, 0.11), Vector2(0.016, 0.145), Vector2(0.015, 0.19)]
			Forme.pezzo(self, Forme.tornio(sagoma, 36), vetro)
			var cima: Vector2 = sagoma[-1]
			orlo.inner_radius = cima.x - 0.001
			orlo.outer_radius = cima.x + 0.007
			Forme.pezzo(self, orlo, Forme.materiale(Color("8fb5ab"), 0.08), Vector3(0, cima.y, 0))
		_:
			var sagoma := [Vector2(0.001, -0.006), Vector2(R * 0.55, -0.005), Vector2(R * 0.9, 0.025), Vector2(R * 1.08, 0.07), Vector2(R * 1.1, 0.078),
				Vector2(R * 1.02, 0.076), Vector2(R * 0.84, 0.032), Vector2(R * 0.5, 0.01), Vector2(0.001, 0.009)]
			# per le polveri la terrina è di coccio: sale e farina chiari ci si leggono bene
			Forme.pezzo(self, Forme.tornio(sagoma, 44), Forme.coccio() if modo == &"sprinkle" else Forme.smalto())
			orlo.inner_radius = R * 1.065
			orlo.outer_radius = R * 1.115
			Forme.pezzo(self, orlo, Forme.materiale(Color("2f5d8c"), 0.25), Vector3(0, 0.075, 0))


## Il bagnomaria: le bottiglie piene in piedi nella caldaia, col tappo
func _bottiglie(vetro: ShaderMaterial) -> void:
	var sagoma := [Vector2(0.001, 0.0), Vector2(0.028, 0.0), Vector2(0.032, 0.008), Vector2(0.032, 0.085), Vector2(0.013, 0.112), Vector2(0.012, 0.15)]
	var salsa := Forme.materiale(Color("9e2a12"), 0.35)
	var sughero := Forme.materiale(Color("b98c55"), 0.9)
	var pieno := CylinderMesh.new()
	pieno.top_radius = 0.028
	pieno.bottom_radius = 0.028
	pieno.height = 0.08
	var tappo := CylinderMesh.new()
	tappo.top_radius = 0.012
	tappo.bottom_radius = 0.011
	tappo.height = 0.018
	for k in 4:
		var dove := Vector3(cos(TAU * k / 4.0 + 0.5), 0, sin(TAU * k / 4.0 + 0.5)) * R * 0.55 + Vector3(0, 0.012, 0)
		Forme.pezzo(self, Forme.tornio(sagoma, 24), vetro, dove).add_to_group(&"bottiglie_a_bagno")
		Forme.pezzo(self, pieno, salsa, dove + Vector3(0, 0.045, 0))
		Forme.pezzo(self, tappo, sughero, dove + Vector3(0, 0.156, 0))


## La destra regge la brocca per il manico (o la ciotolina per l'orlo) e la segue mentre si inclina
func _mani_al_lavoro(delta: float) -> void:
	var t := _brocca.transform
	var china := _brocca.rotation.z
	if modo == &"sprinkle":
		porta_mano(1, &"pizzico", &"pizzico", t * Vector3(0.046, 0.016, 0.004), ManiNonna.base_mano(1, 62.0, 14.0, -24.0 + rad_to_deg(china) * 0.3), delta, 24.0)
		return
	# il polso piega la metà di quanto piega la brocca, e l'avambraccio resta di lato
	impugna(1, t * Vector3(0.09, 0.012, 0.0), Basis(Vector3.BACK, china * 0.5) * Vector3.UP, Vector3(-1.0, -0.45, -0.25), delta, 26.0)


## Che cosa si sta bagnando: lo dice il passo («metti le fave in ammollo») o la ricetta («scolale»)
func _riempi() -> void:
	const BAGNA := ["acqua", "ammollo", "bagno", "scola", "sciacqu", "coccio", "pentola"]
	# nella pentola e nel vaso si mette quello che il passo nomina; se nomina solo odori («scolale, con l'alloro»)
	# il grosso lo dice la ricetta, come per l'ammollo
	if verso_che in [&"pentola", &"vaso"]:
		var grosso := Cibo.quali(testo_passo(), DENTRO).filter(func(n: StringName) -> bool: return not n in [&"aglio", &"alloro", &"sedano"])
		if not grosso.is_empty() or _di_carne() or _di_mare() != &"" or not ha_parola(BAGNA):
			_gia_dentro()
			return
	if not ha_parola(BAGNA):
		return
	const BAGNABILI := [&"frisa", &"uovo", &"arancia", &"lievito", &"fave", &"ceci", &"grano", &"carciofo", &"cicoria"]
	var nominati := Cibo.quali(testo_passo(), BAGNABILI)
	_dentro = nominati[0] if not nominati.is_empty() else cibo(BAGNABILI)
	if _dentro == &"":
		return
	var quanti: int = {&"frisa": 1, &"uovo": 5, &"arancia": 4, &"lievito": 9, &"fave": 46, &"ceci": 80, &"grano": 130, &"carciofo": 13, &"cicoria": 9}[_dentro]
	var n := Cibo.mucchio(self, &"spicchio_cotto" if _dentro == &"carciofo" else _dentro, quanti)
	_ammollo.append(n)
	if _dentro == &"frisa":
		n.multimesh.set_instance_transform(0, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.78), Vector3(0, 0.022, 0)))
	elif _dentro == &"carciofo":  # crudi: più verdi dello spicchio cotto
		Cibo.spargi(n, R * 0.66, 0.02, 0.01, 1.1)
		for i in quanti:
			n.multimesh.set_instance_color(i, Color(0.85, 1.08, 0.9))
	elif _dentro == &"cicoria":
		Cibo.spargi(n, R * 0.45, 0.016, 0.01, 0.62)
	elif _dentro in [&"uovo", &"arancia"]:  # pochi e grossi: in cerchio, senza compenetrarsi
		var giro := 0.052 if _dentro == &"uovo" else 0.044
		for i in quanti:
			var a := TAU * i / quanti + 0.5
			n.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a * 2.3), Vector3(cos(a) * giro, 0.032 if _dentro == &"arancia" else 0.022, sin(a) * giro)))
	else:
		Cibo.spargi(n, R * 0.7, 0.014, 0.008)
	# nel coccio insieme ai legumi ci va quello che il passo nomina
	if _dentro in [&"ceci", &"fave"]:
		var k := 0
		for altro in Cibo.quali(testo_passo(), [&"aglio", &"pomodoro", &"sedano", &"alloro"]):
			var m := Cibo.mucchio(self, altro, 2 if altro != &"alloro" else 1)
			for i in m.multimesh.instance_count:
				k += 1
				var a := k * 2.2
				m.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * 0.055, 0.034, sin(a) * 0.05)))


static func _scatola(misure: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = misure
	return b


func _di_carne() -> bool:
	return verso_che == &"pentola" and Cibo.dice(ricetta_nome, Cibo.PAROLE[&"carne"])


## Il pesce della ricetta («zuppa di pesce»): è in pentola anche quando il passo non lo nomina
func _di_mare() -> StringName:
	var q := Cibo.quali(ricetta_nome, Cibo.PESCI)
	return q[0] if verso_che == &"pentola" and not q.is_empty() else &""


## Nella pentola e nel vaso c'è già quello che il passo nomina («sulla carne», «nel coccio con le cipolle»)
func _gia_dentro() -> void:
	var k := 0
	var nomi := Cibo.quali(testo_passo(), DENTRO)
	if _di_carne() and not &"carne" in nomi:
		nomi.push_front(&"carne")
	var mare := _di_mare()
	if mare != &"" and not nomi.any(func(n: StringName) -> bool: return n in Cibo.PESCI):
		nomi.push_front(mare)
	for nome: StringName in nomi.slice(0, 3):
		var quanti: int = {&"carne": 5, &"uovo": 3, &"arancia": 2, &"fave": 24, &"ceci": 40, &"grano": 60, &"aglio": 3, &"alloro": 2, &"pesce": 4, &"triglia": 3, &"baccala": 5}.get(nome, 8)
		if verso_che == &"vaso":
			quanti = mini(quanti, 5)
		var n := Cibo.mucchio(self, nome, quanti)
		_ammollo.append(n)
		if nome == &"carne" and Cibo.dice(ricetta_nome, "poll"):  # il pollo è più chiaro e dorato
			for i in quanti:
				n.multimesh.set_instance_color(i, Color(1.5, 1.3, 0.9))
		for i in quanti:
			k += 1
			var r := (0.038 if verso_che == &"vaso" else 0.08) * sqrt(fmod(k * 0.618, 1.0))
			var a := k * 2.39996
			var su := 0.018 + 0.007 * (k % 3) + (0.02 * (i % 4) if verso_che == &"vaso" else 0.0)
			n.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a * 1.7).scaled_local(Vector3.ONE * (0.7 if nome in [&"cicoria", &"arancia"] else 1.0)), Vector3(cos(a) * r, su, sin(a) * r)))


func guida(t: float) -> Vector3:
	return Vector3(cos(t * 1.8) * 0.045, piano, sin(t * 2.6) * 0.04)


## Spargendo la mano fa un giro largo sopra la terrina; versando sta ferma e preme
func accenno(_t: float) -> Vector3:
	if modo != &"sprinkle":
		return guida(0.0)
	return Vector3(cos(_t * 4.6) * 0.07, piano, sin(_t * 4.6) * 0.055)


func _process(delta: float) -> void:
	var misure: Array = MISURE[verso_che if modo != &"sprinkle" else &"ciotola"]
	_dove = _dove.lerp(Vector3(dito.x, 0, dito.z).limit_length(misure[3]), 1.0 - exp(-delta * 9.0))
	_china = move_toward(_china, 1.0 if premuto else 0.0, delta * 3.5)
	var spruzzo := modo != &"sprinkle"
	# il beccuccio (a sinistra della brocca) sta sopra il punto scelto
	var meta := _dove + Vector3(0.075 if spruzzo else 0.035, (0.19 + float(misure[4])) if spruzzo else 0.16, 0)
	_brocca.position = _brocca.position.lerp(meta, 1.0 - exp(-delta * 10.0))
	_brocca.rotation.z = _china * deg_to_rad(68.0 if spruzzo else 62.0)
	if not spruzzo and premuto and not calmo:
		_brocca.rotation.z += sin(Time.get_ticks_msec() * 0.03) * 0.1
	_mani_al_lavoro(delta)
	var cola := _china > 0.75
	var bocca := _brocca.transform * (Vector3(-0.028, 0.062, 0) if spruzzo else Vector3(-0.045, 0.016, 0))
	var livello := 0.012 + fatto * float(misure[2])
	_pioggia.emitting = cola and not calmo
	_pioggia.position = bocca if not spruzzo else Vector3(bocca.x, livello + 0.004, bocca.z)
	if _filo:
		_filo.visible = cola
		var lungo := maxf(0.01, bocca.y - livello)
		_filo.position = Vector3(bocca.x, livello + lungo / 2.0, bocca.z)
		_filo.scale = Vector3(1.0 + sin(Time.get_ticks_msec() * 0.04) * 0.12, lungo, 1.0)
		_fondo.visible = fatto > 0.01
		_fondo.position.y = livello
		if _colonna:
			_colonna.visible = _fondo.visible
			_colonna.position.y = livello / 2.0
			_colonna.scale.y = livello
		if _dentro == &"lievito":
			# il lievito si scioglie nell'acqua tiepida
			var mm := _ammollo[0].multimesh
			for i in mm.instance_count:
				var p := mm.get_instance_transform(i)
				mm.set_instance_transform(i, Transform3D(p.basis.orthonormalized().scaled(Vector3.ONE * maxf(0.001, 1.0 - fatto)), p.origin))
		# il raggio segue la parete della terrina
		var k := clampf(fatto * 1.4, 0.0, 1.0)
		var largo := lerpf(misure[0], misure[1], k) * clampf(fatto * 8.0, 0.2, 1.0)
		_fondo.scale = Vector3(largo, 1.0, 0.1 + 0.012 * k if verso_che == &"cassetta" else largo)
		if _specchio:
			var nel_disco := Vector2(bocca.x, bocca.z) / maxf(0.001, largo)
			_specchio.set_shader_parameter(&"dove", nel_disco.limit_length(0.9))
			_specchio.set_shader_parameter(&"forza", 1.0 if cola else maxf(0.0, _china - 0.2))
	_increspa(delta, cola and not calmo, Vector3(bocca.x, livello + 0.003, bocca.z))
	continuo(&"versa", 0.8 if cola and spruzzo else 0.0)
	if not cola:
		return
	avanza(delta / 9.0)
	vibra_piano()
	if spruzzo:
		_spruzza(Vector3(bocca.x, livello + 0.004, bocca.z))
	else:
		suono(&"spolvera", 450)
		_t_polvere += delta
		if _t_polvere > 0.4:
			_t_polvere = 0.0
			sbuffo(&"farina", Vector3(bocca.x, 0.03, bocca.z), Color((_granelli.material_override as StandardMaterial3D).albedo_color, 1.0))
		var mm := _granelli.multimesh
		var voluti := int(fatto * mm.instance_count)
		for i in range(maxi(0, mm.visible_instance_count), voluti):
			var a := randf() * TAU
			var d := sqrt(randf()) * 0.038
			var p := Vector3(bocca.x + cos(a) * d, 0.014 + randf() * 0.004, bocca.z + sin(a) * d)
			var t := mm.get_instance_transform(i)
			t.origin = p.limit_length(R * 0.62)
			mm.set_instance_transform(i, t)
		mm.visible_instance_count = maxi(0, voluti)


## Due cerchi che si allargano e svaniscono uno dopo l'altro dove arriva il liquido
func _increspa(delta: float, si: bool, p: Vector3) -> void:
	_t_onda += delta
	for i in _onde.size():
		var o := _onde[i]
		o.visible = si
		if si:
			var u := fmod(_t_onda * 1.7 + i * 0.5, 1.0)
			o.position = p
			o.scale = Vector3.ONE * (0.008 + u * 0.032)
			(o.material_override as StandardMaterial3D).albedo_color.a = (1.0 - u) * 0.6


var _ronzio := 0
var _schizzo := 0


func _spruzza(p: Vector3) -> void:
	if Effetti.attivo and Time.get_ticks_msec() - _schizzo > 350:
		_schizzo = Time.get_ticks_msec()
		Effetti.attivo.schizzo(to_global(p), _tinta_filo, 0.25, to_global(p).y - 0.004)


func _exit_tree() -> void:
	continuo(&"versa", 0.0)


func vibra_piano() -> void:
	if Time.get_ticks_msec() - _ronzio > 500:
		_ronzio = Time.get_ticks_msec()
		vibra(6)
