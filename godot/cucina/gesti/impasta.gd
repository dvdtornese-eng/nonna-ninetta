extends GestoMani
## Impastare: si parte dalla fontana con gli ingredienti del passo; sotto le mani diventa una palla a brandelli,
## che cede sotto il dito, si piega nel verso del movimento e da ruvida si fa liscia.

const RAGGIO := 0.105
const Fontana := preload("res://cucina/gesti/fontana.gd")

var _mat: ShaderMaterial
var _palla: MeshInstance3D
var _ombra: MeshInstance3D
var _fontana: Node3D
var _farina: CPUParticles3D
var _premi := 0.0  ## quanto è schiacciata adesso
var _verso := Vector2.ZERO
var _spinta := Vector2.ZERO
var _lavoro := 0.0  ## metri di dito sulla pasta
var _pieghe := 0.0  ## quante volte è stata piegata, per come la disegna pasta.gdshader
var _ballo := 0.0  ## la mano va e viene col movimento, non striscia


func prepara() -> void:
	istruzione = "Impasta la carne con le mani" if _macinato(self) else "Premi e spingi la pasta"
	raggio = 0.19
	alto = 0.155
	piano = 0.055
	elevazione = 56.0
	spianatoia(0.52, 0.4)
	_ombra = Forme.ombra(self, 0.29, 0.25, Vector3(0, 0.0016, 0.004), 0.55)
	_fontana = Fontana.new()
	add_child(_fontana)
	_fontana.call(&"prepara", _nella_fontana())
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://cucina/pasta.gdshader")
	_mat.set_shader_parameter(&"raggio", RAGGIO)
	var tinte := tinte_pasta(self)
	_mat.set_shader_parameter(&"colore_ruvido", tinte[0])
	_mat.set_shader_parameter(&"colore_liscio", tinte[1])
	if _macinato(self):
		_mat.set_shader_parameter(&"colore_farina", Color("d3ac6a"))
		_mat.set_shader_parameter(&"macinato", 1.0)
	var s := SphereMesh.new()
	s.radius = RAGGIO
	s.height = RAGGIO * 2.0
	s.radial_segments = 72
	s.rings = 48
	_palla = Forme.pezzo(self, s, _mat)
	_palla.custom_aabb = AABB(Vector3(-0.3, -0.05, -0.3), Vector3(0.6, 0.3, 0.6))
	_palla.visible = false
	_ombra.visible = false
	_farina = Forme.nuvola(self, 24, 0.7, 0.008, Color("d3ac6a") if _macinato(self) else Color(1, 0.98, 0.93), Vector3(0, -0.6, 0), 0.22, 80.0)
	_farina.one_shot = true
	_farina.explosiveness = 0.9
	_mani_a_posto(1.0)


## Che cosa dire alla fontana: il passo e il titolo; con «tutti gli ingredienti» anche la lista (meno ciò che si tiene fuori)
func _nella_fontana() -> String:
	var testo := testo_passo() + " " + ricetta_nome
	if "tutti gli ingredienti" in testo:
		var lista := ingredienti
		if "tranne il latte" in testo:
			testo = testo.replace("tranne il latte", "")
			lista = lista.replace("latte tiepido", "").replace("latte", "")
		testo += " " + lista
	return testo


## Che pasta è: la frolla è chiara di burro e uova, quella di patate quasi bianca, di semola color grano.
## [cruda, lavorata]
static func tinte_pasta(g: GestoMani) -> Array:
	if _macinato(g):
		return [Color("a9503f"), Color("96472f")]
	# la pasta verde: gli spinaci sono nell'impasto (non nel ripieno)
	var testo := g.testo_passo()
	if ("verd" in g.ricetta_nome and "spinac" in g.ingredienti) or (testo.contains("impast") and testo.contains("spinac")):
		return [Color("b3bd74"), Color("9fb552")]
	if g.ha_parola(["frolla", "burro", "tuorl"]) or "pasticciotto" in g.ricetta_nome:
		return [Color("e8d49c"), Color("ebcb80")]
	if g.ha_parola(["patat", "gnocch", "pecorino"]) or "gnocchi" in g.ricetta_nome:
		return [Color("e9dcb0"), Color("e9d494")]
	if g.ha_parola(["lievito", "pittul"]) or "pittule" in g.ricetta_nome:
		return [Color("e4dcc4"), Color("eadcb6")]
	return [Color("e0cd98"), Color("e2c478")]  # semola e acqua


## Non è pasta ma l'impasto di carne delle polpette o del ripieno
static func _macinato(g: GestoMani) -> bool:
	var testo := g.testo_passo()
	return Cibo.quali(testo, [&"carne"]).size() > 0 and not Cibo.dice(testo, "(farina|semola)")


func premi(p: Vector3) -> void:
	super(p)
	if Vector2(p.x, p.z).length() < RAGGIO * 1.5:
		_sbuffo(p)


func muovi(p: Vector3) -> void:
	var d := Vector2(p.x - dito.x, p.z - dito.z)
	super(p)
	if not premuto or Vector2(p.x, p.z).length() > RAGGIO * 1.6:
		return
	_spinta = (_spinta + d * 20.0).limit_length(1.0)
	_lavoro += d.length()
	_pieghe += d.length() / 0.16
	_ballo += d.length()
	avanza(d.length() / 2.8)
	if _lavoro > 0.22:
		_lavoro = 0.0
		_sbuffo(p)


func _sbuffo(p: Vector3) -> void:
	_farina.position = Vector3(p.x, 0.03, p.z)
	if not calmo:
		_farina.restart()
		sbuffo(&"farina", _farina.position, Color(1, 0.97, 0.9))
	suono(&"impasto", 300)
	suono(&"spolvera", 900)
	vibra(12)


func guida(t: float) -> Vector3:
	return Vector3(sin(t * 2.3) * 0.02, piano, -0.02 + sin(t * 5.0) * 0.06)


## Quanto è grande la palla adesso (nasce mentre la fontana crolla)
func _grande() -> float:
	return lerpf(0.42, 1.0, smoothstep(0.03, 0.34, fatto))


## Le mani: una preme dove sta il dito e l'altra tiene la pasta dal suo lato; ferme, la tengono in mezzo
func _mani_a_posto(delta: float) -> void:
	var attiva := 1 if dito.x > -0.035 else -1
	var k := _grande() if _palla and _palla.visible else 1.0
	for lato: int in [1, -1]:
		if fatto >= 1.0:
			porta_mano(lato, &"conca", &"palmo", Vector3(0.16 * lato, 0.03, 0.085), ManiNonna.base_mano(lato, 28.0, 0.0, -24.0), delta, 7.0)
		elif premuto and lato == attiva:
			var su := sin(_ballo * 42.0)
			var dove := Vector3(clampf(dito.x, -0.1, 0.1) + 0.014 * lato, 0.084 * k - 0.024 * _premi + 0.006 * su, clampf(dito.z, -0.08, 0.09) + 0.038)
			# le dita affondano quando il palmo scende, e si riaprono quando risale
			porta_mano(lato, &"piatta", &"palmo", dove, ManiNonna.base_mano(lato, 30.0, 4.0 + 7.0 * su, -6.0), delta, 20.0, 0.55 - 0.55 * su)
		elif premuto:
			porta_mano(lato, &"conca", &"palmo", Vector3((0.115 * k + 0.012) * lato, 0.045, 0.035), ManiNonna.base_mano(lato, 40.0, 0.0, -48.0), delta, 9.0)
		else:
			# a dito alzato non stanno ferme in disparte: tengono la pasta e la rincalzano piano, una per volta
			var piano_piano := 0.0 if calmo else maxf(0.0, sin(Time.get_ticks_msec() * 0.0024 + lato * PI / 2.0))
			porta_mano(lato, &"conca", &"palmo", Vector3((0.122 * k + 0.012 - 0.012 * piano_piano) * lato, 0.044 + 0.008 * piano_piano, 0.04),
				ManiNonna.base_mano(lato, 36.0, 2.0, -46.0), delta, 8.0, 0.5 * piano_piano)


func _process(delta: float) -> void:
	var k := 1.0 - exp(-delta * (14.0 if premuto else 7.0))
	var sopra := premuto and Vector2(dito.x, dito.z).length() < RAGGIO * 1.5
	_premi = lerpf(_premi, 1.0 if sopra else 0.0, k)
	_verso = _verso.lerp(Vector2(dito.x, dito.z) if sopra else _verso, k)
	_spinta = _spinta.lerp(Vector2.ZERO, 1.0 - exp(-delta * 2.2))
	_fontana.call(&"assorbi", fatto)
	_palla.visible = fatto > 0.03
	_ombra.visible = _palla.visible
	var g := _grande()
	_palla.scale = Vector3(g, lerpf(0.75, 1.0, g), g)
	_ombra.scale = Vector3(g, 1.0, g)
	_mat.set_shader_parameter(&"premi", _premi)
	_mat.set_shader_parameter(&"dito", _verso / maxf(g, 0.01))
	_mat.set_shader_parameter(&"spinta", _spinta)
	_mat.set_shader_parameter(&"liscio", smoothstep(0.05, 0.75, fatto))
	_mat.set_shader_parameter(&"lavoro", _pieghe)
	_mani_a_posto(delta)
