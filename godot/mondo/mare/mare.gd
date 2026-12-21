class_name Mare
extends MeshInstance3D
## Il mare a sud, fino all'orizzonte: griglia fitta in riva e rada al largo, profondità e schiuma dalla distanza dalla
## riva (calcolata dalle altezze del terreno), onde e increspature spinte dal vento.

const INIZIO_Z := Quote.COSTA_Z - 6.0  ## parte sotto la terra, così non resta un filo vuoto
const CENTRO_X := 4.0
const LONTANO := 2600.0
## La tessitura della riva: celle di mezzo metro attorno al plastico
const RIVA := Rect2(-72.0, 29.0, 152.0, 60.0)
const PASSO_RIVA := 0.5
const DISTANZA_MASSIMA := 32.0  ## metri scritti nel canale rosso

var _mat: ShaderMaterial
var _scorri := Vector2.ZERO
var _copiata := {}


func _ready() -> void:
	_mat = material_override
	_mat.set_shader_parameter(&"riva", _tessitura_riva())
	_mat.set_shader_parameter(&"riva_rett", Vector4(RIVA.position.x, RIVA.position.y, 1.0 / RIVA.size.x, 1.0 / RIVA.size.y))
	_mat.set_shader_parameter(&"costa_z", Quote.COSTA_Z)
	_mat.set_shader_parameter(&"rumore", RumoreCielo.nubi())
	_mat.set_shader_parameter(&"increspature", RumoreCielo.onde())
	position = Vector3(0, Quote.MARE_Y, 0)
	_griglia()
	Preferenze.cambiate.connect(_griglia)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var t := TavolozzaCielo.ora if not TavolozzaCielo.ora.is_empty() else TavolozzaCielo.calcola()
	if not is_same(t, _copiata):
		_copiata = t
		for nome: String in ["zenit", "orizzonte", "orizzonte_sole", "antisole", "sole_dir", "sole_vis", "velatura", "luna_dir", "notte"]:
			_mat.set_shader_parameter(nome, t[nome])
		var basso := smoothstep(0.0, 0.35, Ambiente.alto)
		_mat.set_shader_parameter(&"sole_colore", Color("ff7a30").lerp(Color("fff0d0"), basso))
		# quanta luce riceve il fondale: cielo più sole
		var luce: Color = (t.zenit as Color).lerp(t.orizzonte, 0.5) * 0.55 + (t.luce as Color) * float(t.energia) * 0.45
		_mat.set_shader_parameter(&"luce_acqua", luce)
	# le increspature scorrono col vento; sommando qui, quando il vento gira non saltano
	_scorri = (_scorri + Vector2(Ambiente.vento.x, Ambiente.vento.z) * delta * 0.6).posmod(1000.0)
	_mat.set_shader_parameter(&"scorri", _scorri)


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


## Distanza dalla riva (passate «a scacchiera»): terra è dove il terreno sta sopra l'acqua
func _tessitura_riva() -> ImageTexture:
	var nx := int(RIVA.size.x / PASSO_RIVA)
	var nz := int(RIVA.size.y / PASSO_RIVA)
	var d := PackedFloat32Array()
	d.resize(nx * nz)
	for k in nz:
		for i in nx:
			var h := Quote.altezza(RIVA.position.x + (i + 0.5) * PASSO_RIVA, RIVA.position.y + (k + 0.5) * PASSO_RIVA)
			d[k * nx + i] = 0.0 if h > Quote.MARE_Y + 0.15 else 1e6
	var retta := PASSO_RIVA
	var diag := PASSO_RIVA * 1.414
	for verso: int in [1, -1]:
		for kk in nz:
			var k := kk if verso > 0 else nz - 1 - kk
			for ii in nx:
				var i := ii if verso > 0 else nx - 1 - ii
				var j := k * nx + i
				var v := d[j]
				if ii > 0:
					v = minf(v, d[j - verso] + retta)
				if kk > 0:
					v = minf(v, d[j - verso * nx] + retta)
					if ii > 0:
						v = minf(v, d[j - verso * nx - verso] + diag)
					if ii < nx - 1:
						v = minf(v, d[j - verso * nx + verso] + diag)
				d[j] = v
	var byte := PackedByteArray()
	byte.resize(nx * nz)
	for j in nx * nz:
		byte[j] = int(minf(d[j] / DISTANZA_MASSIMA, 1.0) * 255.0)
	return ImageTexture.create_from_image(Image.create_from_data(nx, nz, false, Image.FORMAT_L8, byte))
