class_name DettagliCasa
extends Node3D
## I dettagli costruiti a mano (dettagli_cucina/sala/cantina.gd): una maglia opaca e una lucida per stanza, con lo
## stesso shader della casa (taglio, luce del fuoco). Qui anche ciò che si muove o brilla in sala: le lancette
## dell'orologio all'ora della masseria, il pendolo, il vetro e la fiammella della lampada a petrolio.

const F := preload("res://casa/forme.gd")
const C := preload("res://casa/cose.gd")
const ATLANTE := "res://materiali/interni/dettagli.webp"  ## si apre con load: l'immagine sta nel pacco casa
const STANZE := {StanzeCasa.CUCINA: preload("res://casa/dettagli_cucina.gd"), StanzeCasa.SALA: preload("res://casa/dettagli_sala.gd"),
	StanzeCasa.CANTINA: preload("res://casa/dettagli_cantina.gd")}
const Sala := preload("res://casa/dettagli_sala.gd")
const PERNO_PENDOLO := Vector3(0.0, -0.1, -0.036)  ## rispetto al centro della mostra
const PERNO_LANCETTE := Vector3(0.0, 0.0, -0.052)

var opaco: ShaderMaterial
var lucido: ShaderMaterial
var pezzi: Array[Dictionary] = []  ## come ModelloCasa.arredi: {nodo, stanza, gruppo, grande}
var ore: Node3D
var minuti: Node3D
var pendolo: Node3D
var fiammella: MeshInstance3D
var _fiamma_mat: ShaderMaterial
var _alone: MeshInstance3D
var _alone_mat: ShaderMaterial


func _init() -> void:
	name = "Dettagli"
	var atlante: Texture2D = load(ATLANTE)
	opaco = _materiale("dettagli", ModelloCasa.SUPERFICIE_DUE, atlante, {"ruvido": 0.93, "speculare": 0.18, "rimbalzo": 0.7})
	lucido = _materiale("dettagli_lucidi", ModelloCasa.SUPERFICIE, atlante, {"ruvido": 0.3, "speculare": 0.5, "riflesso": 0.4, "rimbalzo": 0.6})


## Le maglie ferme, stanza per stanza: vanno sotto `radice`, accanto agli arredi del modello
func costruisci(radice: Node3D) -> void:
	for passo in passi(radice):
		passo.call()


## La stessa costruzione a passi brevi (la casa ne fa uno per fotogramma): prima i gruppi di oggetti di una stanza,
## poi la sua maglia opaca e la sua lucida
func passi(radice: Node3D) -> Array[Callable]:
	var p: Array[Callable] = []
	for stanza: StringName in STANZE:
		var o: F = F.new()
		var l: F = F.new()
		p.append_array(STANZE[stanza].passi(o, l))
		p.append(_chiudi.bind(radice, stanza, o, opaco, "opaco"))
		p.append(_chiudi.bind(radice, stanza, l, lucido, "lucido"))
	return p


func _chiudi(radice: Node3D, stanza: StringName, forme: F, materiale: ShaderMaterial, tipo: String) -> void:
	if forme.indici.is_empty():
		return
	var n := _nodo(forme.maglia(), materiale)
	n.name = "dettagli_%s_%s" % [stanza, tipo]
	radice.add_child(n)
	pezzi.append({"nodo": n, "stanza": stanza, "gruppo": &"", "grande": false})


func _ready() -> void:
	_fai_orologio()
	_fai_lampada()


static func _materiale(nome: String, shader: Shader, atlante: Texture2D, valori: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = nome
	m.shader = shader
	m.set_shader_parameter("albedo_tex", atlante)
	m.set_shader_parameter("colore_vertice", true)
	for k: String in valori:
		m.set_shader_parameter(k, valori[k])
	return m


static func _nodo(maglia: Mesh, materiale: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = maglia
	n.material_override = materiale
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func _fai_orologio() -> void:
	var ferro := Color(0.1, 0.07, 0.05)
	ore = _lancetta(0.072, 0.011, ferro, -0.001)
	minuti = _lancetta(0.104, 0.008, ferro, -0.003)
	var p: F = F.new()
	p.tubo(PackedVector3Array([Vector3.ZERO, Vector3(0, -0.28, 0)]), PackedFloat32Array([0.0035]), F.LISCIO, Sala.OTTONE, 5)
	p.tornio(C.profilo([[0, -0.006], [0.028, -0.005], [0.038, 0.0], [0.028, 0.005], [0, 0.006]]),
		Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, -0.3, 0)), F.LISCIO, Sala.OTTONE, 16)
	pendolo = _nodo(p.maglia(), opaco)
	pendolo.name = "Pendolo"
	pendolo.position = Sala.OROLOGIO + PERNO_PENDOLO
	add_child(pendolo)


## Una lancetta a punta che parte dal perno verso l'alto
func _lancetta(lunga: float, larga: float, colore: Color, avanti: float) -> Node3D:
	var p: F = F.new()
	var z := 0.0
	p.quadro(Vector3(larga * 0.5, -lunga * 0.22, z), Vector3(-larga * 0.5, -lunga * 0.22, z), Vector3(-larga * 0.14, lunga, z),
		Vector3(larga * 0.14, lunga, z), F.LISCIO, colore)
	p.disco(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0, -0.001)), larga * 0.8, F.LISCIO, colore, 10)
	var n := _nodo(p.maglia(), opaco)
	n.position = Sala.OROLOGIO + PERNO_LANCETTE + Vector3(0, 0, avanti)
	add_child(n)
	return n


## In qualità leggera resta solo la fiammella: il vetro e l'alone sono due disegni in più
func _fai_lampada() -> void:
	_fai_fiammella()
	if Preferenze.leggera():
		return
	var p: F = F.new()
	p.tornio(C.profilo([[0.024, 0.156], [0.04, 0.185], [0.042, 0.205], [0.022, 0.245], [0.019, 0.295], [0.023, 0.302]]),
		Transform3D(Basis.IDENTITY, Sala.LAMPADA), F.LISCIO, Color.WHITE, 14)
	var vetro := StandardMaterial3D.new()
	vetro.albedo_color = Color(0.8, 0.9, 0.95, 0.2)
	vetro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vetro.roughness = 0.08
	vetro.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tubo := _nodo(p.maglia(), vetro)
	tubo.name = "Vetro"
	add_child(tubo)
	var alone := QuadMesh.new()
	alone.size = Vector2.ONE * 0.6
	_alone_mat = ShaderMaterial.new()
	_alone_mat.shader = FuocoCasa.ALONE
	_alone_mat.set_shader_parameter("colore", Color(1.0, 0.62, 0.25))
	_alone_mat.render_priority = 1
	_alone = _nodo(alone, _alone_mat)
	_alone.position = Sala.LAMPADA + Vector3(-0.02, 0.2, 0)
	add_child(_alone)


func _fai_fiammella() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.038, 0.082)
	q.center_offset = Vector3(0, 0.041, 0)
	_fiamma_mat = ShaderMaterial.new()
	_fiamma_mat.shader = FuocoCasa.FIAMMA
	_fiamma_mat.set_shader_parameter("seme", 0.7)
	_fiamma_mat.render_priority = 2
	fiammella = _nodo(q, _fiamma_mat)
	fiammella.position = Sala.LAMPADA + Vector3(0, 0.158, 0)
	add_child(fiammella)


## L'angolo delle due lancette all'ora `ora` (0…1): in senso orario per chi guarda dalla stanza
static func angoli(ora: float) -> Vector2:
	return Vector2(TAU * fposmod(ora * 2.0, 1.0), TAU * fposmod(ora * 24.0, 1.0))


func aggiorna(t: float, calmo: bool) -> void:
	var a := angoli(Ambiente.ora)
	ore.rotation.z = a.x
	minuti.rotation.z = a.y
	pendolo.rotation.z = 0.0 if calmo else 0.1 * sin(t * PI)
	var k := Ambiente.lampade_k
	fiammella.visible = k > 0.05
	var trema := 1.0 if calmo else 0.95 + 0.05 * sin(t * 11.0) * sin(t * 3.7)
	_fiamma_mat.set_shader_parameter("tempo", fmod(t * 0.35, 600.0))
	_fiamma_mat.set_shader_parameter("forza", 0.9 * k * trema)
	if _alone != null:
		_alone.visible = k > 0.05
		_alone_mat.set_shader_parameter("forza", 0.3 * k * trema)
