class_name LuciFesta
extends Node3D
## La lanterna accanto al portale del cortile e, dall'Immacolata all'Epifania, il filo di lucine sotto il cornicione
## (stesse misure del gioco di prima). Si accendono con Ambiente.lampade_k.
## Quando la nonna è lontana dal portale e dal pozzo (orto, uliveto, belvedere), dove di sera non c'è nessuna lampada,
## la stessa luce la segue bassa e calda: non si aggiunge un'altra luce, e passa di mano da spenta.

const FILO_DA := Vector3(10.35, 5.24, -7.15)
const FILO_A := Vector3(15.65, 5.24, -7.15)
const CALATA := 0.32  ## m, quanto pende il filo a metà
const LAMPADINE := 23
const LANTERNA := Vector3(14.95, 2.45, -6.85)  ## dentro la lanterna appesa al muro (effetti/lanterne.gd)
const TINTE := [Color("ffd27a"), Color("ffbf6a"), Color("fff0c0")]
const CAVO := Color(0.08, 0.1, 0.07)
const POZZO := Vector2(0.0, 0.0)  ## qui fa già luce la lanterna del pozzo (effetti/lanterne.gd)
const RAGGIO_PORTALE := 11.0
const RAGGIO_NONNA := 4.0
const ENERGIA_NONNA := 1.2

@onready var _lanterna: OmniLight3D = %Lanterna
var _filo: Node3D
var _vetro: StandardMaterial3D
var _calmo := false  ## in cache: sul web `calmo()` chiede al browser, non ogni fotogramma


func _ready() -> void:
	_lanterna.position = LANTERNA
	_filo = Node3D.new()
	add_child(_filo)
	_fai_filo()
	Eventi.ambiente_cambiato.connect(_festa)
	Preferenze.cambiate.connect(func() -> void: _calmo = Preferenze.calmo())
	_calmo = Preferenze.calmo()
	_festa()


func _process(_delta: float) -> void:
	var k := Ambiente.lampade_k
	# fiammella: un tremolio piccolo, fermo se chi gioca vuole calma
	var f := 1.0 if _calmo else 0.95 + 0.05 * sin(Ambiente.secondi * 11.0) * sin(Ambiente.secondi * 4.3)
	var via := _lontana_dalle_lampade()
	# metà strada per spegnersi dov'è, metà per riaccendersi dall'altra parte
	if via < 0.5:
		_lanterna.position = LANTERNA
		_lanterna.omni_range = RAGGIO_PORTALE
		_lanterna.light_energy = 2.4 * k * f * (1.0 - via * 2.0)
	else:
		var p := (Gioco.nonna as Node3D).global_position
		var occhio := get_viewport().get_camera_3d()
		# un passo verso chi guarda, così le schiarisce il lato che si vede
		var verso := (occhio.global_position - p) * Vector3(1, 0, 1) if occhio else Vector3.BACK
		_lanterna.position = p + verso.normalized() * 1.1 + Vector3(0, 1.75, 0)
		_lanterna.omni_range = RAGGIO_NONNA
		_lanterna.light_energy = ENERGIA_NONNA * k * f * (via * 2.0 - 1.0)
	_lanterna.visible = k > 0.01
	if _filo.visible:
		# spente di giorno sembrano vetro chiaro; accese superano il bianco e il bagliore le allarga
		_vetro.albedo_color = Color(0.45, 0.42, 0.36).lerp(Color(1.9, 1.35, 0.7), k)


## 0 la nonna è vicina a una lampada (o non c'è), 1 è al buio: orto, uliveto, belvedere
func _lontana_dalle_lampade() -> float:
	if not is_instance_valid(Gioco.nonna) or not Gioco.nonna.is_inside_tree():
		return 0.0
	var nonna := Gioco.nonna as Node3D
	var p := Vector2(nonna.global_position.x, nonna.global_position.z)
	return smoothstep(7.0, 11.0, p.distance_to(POZZO)) * smoothstep(16.0, 20.0, p.distance_to(Vector2(LANTERNA.x, LANTERNA.z)))


func _festa() -> void:
	_filo.visible = Ambiente.festa == &"natale" or Ambiente.festa == &"immacolata"


## Lampadine e cavo in una maglia sola (un disegno): il colore sta nei vertici, l'albedo del materiale le accende
func _fai_filo() -> void:
	_vetro = StandardMaterial3D.new()
	_vetro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_vetro.vertex_color_use_as_albedo = true
	var palla := SphereMesh.new()
	palla.radius = 0.038
	palla.height = 0.09
	palla.radial_segments = 6
	palla.rings = 3
	var dati_palla := palla.get_mesh_arrays()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prima := Vector3.ZERO
	for i in LAMPADINE:
		var t := float(i) / (LAMPADINE - 1)
		var p := FILO_DA.lerp(FILO_A, t) + Vector3.DOWN * sin(t * PI) * CALATA
		for k: int in dati_palla[Mesh.ARRAY_INDEX]:
			st.set_color(TINTE[i % TINTE.size()])
			st.add_vertex(p + Vector3.DOWN * 0.04 + dati_palla[Mesh.ARRAY_VERTEX][k])
		if i > 0:
			_tratto(st, prima, p)
		prima = p
	var filo := MeshInstance3D.new()
	filo.mesh = st.commit()
	filo.material_override = _vetro
	filo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_filo.add_child(filo)


## Un pezzo di cavo: un nastro scuro di 6 mm, visibile dalle due parti
func _tratto(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	var su := Vector3(0.0, 0.003, 0.0)
	for v: Vector3 in [a - su, a + su, b + su, a - su, b + su, b - su, a - su, b + su, a + su, a - su, b - su, b + su]:
		st.set_color(CAVO)
		st.add_vertex(v)
