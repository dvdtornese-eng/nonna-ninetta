class_name Mare
extends MeshInstance3D
## Il mare a sud, fino all'orizzonte: griglia fitta in riva e rada al largo, fondale e schiuma dalla mappa della riva,
## onde e increspature spinte da vento, tempo e stagione. Con lui gli scogli (`Scogli`) e i gozzi alla fonda (`Barche`).

const PIENA := preload("res://mondo/mare/mare.gdshader")
const LEGGERA := preload("res://mondo/mare/mare_leggera.gdshader")
const INIZIO_Z := Quote.COSTA_Z - 6.0  ## parte sotto la terra, così non resta un filo vuoto
const CENTRO_X := 4.0
const LONTANO := 2600.0
## stagione → [turchese del basso fondale, blu del largo]
const TINTE := {
	&"primavera": [Color("22cfc2"), Color("0a5a96")],
	&"estate": [Color("25dccb"), Color("0860a6")],
	&"autunno": [Color("22b6b0"), Color("0c4f82")],
	&"inverno": [Color("1fb9bd"), Color("094a86")],
}
const GRIGIE := [Color("4f9690"), Color("234c60")]  ## col cielo coperto il mare perde il turchese
const AGITAZIONE := {&"sereno": 0.3, &"nuvoloso": 0.48, &"pioggia": 0.72}

var _mat: ShaderMaterial
var _scorri := Vector2.ZERO
var _copiata := {}
var _forza := -1.0
var _pioggia := -1.0

@onready var _scogli: ScogliMare = %Scogli
@onready var _barche: BarcheMare = %Barche


func _ready() -> void:
	_mat = material_override
	var grana := GranaMare.tessitura()
	_mat.set_shader_parameter(&"riva", load(RivaMare.FILE))
	var r := RivaMare.RETT
	_mat.set_shader_parameter(&"riva_rett", Vector4(r.position.x, r.position.y, 1.0 / r.size.x, 1.0 / r.size.y))
	_mat.set_shader_parameter(&"grana", grana)
	_mat.set_shader_parameter(&"increspature", RumoreCielo.onde())
	var sasso := _scogli.material_override as ShaderMaterial
	sasso.set_shader_parameter(&"grana", grana)
	sasso.set_shader_parameter(&"mare_y", Quote.MARE_Y)
	position = Vector3(0, Quote.MARE_Y, 0)
	var ombre := PackedVector4Array()
	for b: Array in BarcheMare.BARCHE:
		var a := deg_to_rad(b[2])
		ombre.append(Vector4(b[0], b[1], sin(a), cos(a)))
	_mat.set_shader_parameter(&"barche", ombre)
	_qualita()
	Preferenze.cambiate.connect(_qualita)
	_process(0.0)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_stato_del_mare(delta)
	var t := TavolozzaCielo.ora if not TavolozzaCielo.ora.is_empty() else TavolozzaCielo.calcola()
	if not is_same(t, _copiata):
		_copiata = t
		_colori(t)
	# le increspature scorrono col vento; sommando qui, quando il vento gira non saltano
	_scorri = (_scorri + Vector2(Ambiente.vento.x, Ambiente.vento.z) * delta * 0.6).posmod(1000.0)
	_mat.set_shader_parameter(&"scorri", _scorri)
	_barche._dondola(delta, _forza)
	var luce := Ambiente.lampade_k
	var p := _barche.lanterna()
	_mat.set_shader_parameter(&"lampara", Vector4(p.x, p.y, p.z, luce))
	(_barche.material_override as ShaderMaterial).set_shader_parameter(&"lampade", luce)


## Quanto è mosso e se piove: cambiano piano, sennò a ogni raffica le onde «respirano»
func _stato_del_mare(delta: float) -> void:
	var meta: float = AGITAZIONE.get(Ambiente.tempo, 0.3)
	if Ambiente.stagione == &"inverno":
		meta += 0.08
	meta = clampf(meta + (Ambiente.vento_forza - 0.45) * 0.3, 0.0, 1.0)
	var bagna := 1.0 if Ambiente.tempo == &"pioggia" else 0.0
	_forza = meta if _forza < 0.0 else lerpf(_forza, meta, minf(1.0, delta * 0.2))
	_pioggia = bagna if _pioggia < 0.0 else move_toward(_pioggia, bagna, delta / 3.0)
	_mat.set_shader_parameter(&"forza", _forza)
	_mat.set_shader_parameter(&"pioggia", _pioggia)
	(_scogli.material_override as ShaderMaterial).set_shader_parameter(&"forza", _forza)


func _colori(t: Dictionary) -> void:
	for nome: String in ["zenit", "orizzonte", "orizzonte_sole", "antisole", "sole_dir", "sole_vis", "velatura", "luna_dir", "notte"]:
		_mat.set_shader_parameter(nome, t[nome])
	var basso := smoothstep(0.0, 0.35, Ambiente.alto)
	_mat.set_shader_parameter(&"sole_colore", Color("ff7a30").lerp(Color("fff0d0"), basso))
	# quanta luce riceve l'acqua: cielo più sole
	var luce: Color = (t.zenit as Color).lerp(t.orizzonte, 0.5) * 0.55 + (t.luce as Color) * float(t.energia) * 0.45
	_mat.set_shader_parameter(&"luce_acqua", luce)
	var tinta: Array = TINTE.get(Ambiente.stagione, TINTE[&"estate"])
	var velo: float = t.velatura
	_mat.set_shader_parameter(&"acqua_chiara", (tinta[0] as Color).lerp(GRIGIE[0], velo))
	_mat.set_shader_parameter(&"acqua_fonda", (tinta[1] as Color).lerp(GRIGIE[1], velo))


func _qualita() -> void:
	_mat.shader = LEGGERA if Preferenze.leggera() else PIENA
	_griglia()
	_copiata = {}


## Passi che si allargano allontanandosi: `n` celle di partenza larghe `primo`, ognuna `ragione` volte la precedente
func _passi(primo: float, ragione: float, limite: float, fitti_fino: float) -> PackedFloat32Array:
	var v := PackedFloat32Array([0.0])
	var passo := primo
	while v[-1] < limite:
		v.append(v[-1] + passo)
		if v[-1] > fitti_fino:
			passo *= ragione
	return v


func _griglia() -> void:
	var leggera := Preferenze.leggera()
	var primo := 3.0 if leggera else 1.8
	var ragione := 1.3 if leggera else 1.2
	var mezzo := _passi(primo * 1.3, ragione, LONTANO, 45.0)
	var xs := PackedFloat32Array()
	for i in range(mezzo.size() - 1, 0, -1):
		xs.append(CENTRO_X - mezzo[i])
	for i in mezzo.size():
		xs.append(CENTRO_X + mezzo[i])
	var zs := _passi(primo, ragione, LONTANO, 26.0)
	var punti := PackedVector3Array()
	var indici := PackedInt32Array()
	for z in zs:
		for x in xs:
			punti.append(Vector3(x, 0, INIZIO_Z + z))
	var nx := xs.size()
	for k in zs.size() - 1:
		for i in nx - 1:
			var a := k * nx + i
			indici.append_array([a, a + 1, a + nx, a + 1, a + nx + 1, a + nx])
	var dati := []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = punti
	dati[Mesh.ARRAY_INDEX] = indici
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	mesh = m
