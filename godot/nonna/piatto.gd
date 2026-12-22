extends RefCounted
## La fine della ricetta: porta il piatto (le braccia di «Porta» sopra la camminata, il piatto fra le mani), lo posa in
## tavola con «Serve» e lo offre; al belvedere, dove un tavolo non c'è, resta voltata verso chi gioca col piatto in mano.
## Il piatto non compare né sparisce di colpo: cresce mentre le braccia salgono, resta in tavola finché lei è lì.
## Dipende da: oggetti (la maglia del piatto), animazioni (lo strato «Porta»).

const Animazioni := preload("res://nonna/animazioni.gd")
const Oggetti := preload("res://nonna/oggetti.gd")

const POSA_S := 2.45  ## istante di «Serve» in cui le mani lasciano il piatto sul tavolo
const SOPRA_LE_MANI := 0.018  ## m dal polso al fondo del piatto
const LONTANA_M := 4.5  ## m: oltre, il piatto lasciato in tavola è fuori vista e si sparecchia
const VIA_S := 0.3  ## s per farlo rientrare se lei va altrove col piatto in mano

## &"" niente · &"porta" · &"serve" (la clip) · &"servito" (il piatto è in tavola) · &"offre" (lo tiene, ferma)
## · &"resta" (servito, e lei sta andando via) · &"via" (lo aveva in mano e va altrove)
var fase: StringName = &""
var piatto: MeshInstance3D

var _anim: Animazioni
var _oggetti: Oggetti
var _sk: Skeleton3D
var _mani := PackedInt32Array()
var _t := 0.0
var _peso := 0.0


func prepara(padre: Node3D, sk: Skeleton3D, anim: Animazioni, oggetti: Oggetti) -> void:
	_anim = anim
	_oggetti = oggetti
	_sk = sk
	_mani = [sk.find_bone("mixamorig_LeftHand"), sk.find_bone("mixamorig_RightHand")]
	var base := oggetti.nodo("og_piatto") as MeshInstance3D
	piatto = MeshInstance3D.new()
	piatto.name = "PiattoServito"
	piatto.mesh = base.mesh if base else null
	piatto.top_level = true
	piatto.visible = false
	var cibo := MeshInstance3D.new()
	cibo.mesh = _mucchietto()
	piatto.add_child(cibo)
	padre.add_child(piatto)


## un piatto di orecchiette col sugo e due foglie di basilico, tutto in una maglia a colori per vertice
func _mucchietto() -> ArrayMesh:
	var caso := RandomNumberGenerator.new()
	caso.seed = 11
	var sfera := SphereMesh.new()
	sfera.radius = 1.0
	sfera.height = 2.0
	sfera.radial_segments = 7
	sfera.rings = 3
	var dati := sfera.get_mesh_arrays()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 34:
		var r := sqrt(caso.randf()) * 0.07
		var a := caso.randf() * TAU
		var foglia := i >= 32
		var dove := Vector3(r * cos(a), 0.016 + (0.07 - r) * 0.35 * caso.randf(), r * sin(a))
		var misura := Vector3(0.017, 0.007, 0.014)
		var colore := Color(0.86, 0.66, 0.36).lerp(Color(0.66, 0.16, 0.07), caso.randf_range(0.15, 0.8))
		if foglia:
			dove = Vector3(0.012 * (i - 32), 0.048, 0.008)
			misura = Vector3(0.022, 0.003, 0.012)
			colore = Color(0.16, 0.36, 0.08)
		var base := Basis.from_euler(Vector3(caso.randf_range(-0.5, 0.5), a, caso.randf_range(-0.5, 0.5))).scaled_local(misura)
		var v: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = dati[Mesh.ARRAY_NORMAL]
		for k: int in dati[Mesh.ARRAY_INDEX]:
			st.set_color(colore.srgb_to_linear())
			st.set_normal((base.inverse().transposed() * n[k]).normalized())
			st.add_vertex(base * v[k] + dove)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.45
	st.set_material(m)
	return st.commit()


func comincia() -> void:
	fase = &"porta"
	_t = 0.0
	_peso = 0.0
	piatto.visible = true
	piatto.global_basis = Basis.IDENTITY.scaled(Vector3.ONE * 0.001)


## Lei va altrove. «subito» = dietro un salto, dove nessuno vede: sparisce e basta.
func togli(subito: bool) -> void:
	if fase == &"":
		return
	if not subito:
		if fase == &"servito" or fase == &"resta":
			fase = &"resta"
		else:
			fase = &"via"
		return
	fase = &""
	piatto.visible = false
	_vuoto(true)


## il piatto vuoto apparecchiato in sala lascia il posto a quello servito
func _vuoto(si: bool) -> void:
	var v := _oggetti.nodo("og_piatto")
	if v:
		v.visible = si


func _tra_le_mani() -> Transform3D:
	var p := Vector3.ZERO
	for m: int in _mani:
		p += (_sk.global_transform * _sk.get_bone_global_pose(m).origin) / 2.0
	var avanti := _sk.global_transform.basis.z.normalized()
	return Transform3D(Basis.IDENTITY, p + Vector3(0, SOPRA_LE_MANI, 0) + avanti * 0.07)


## Lo strato delle braccia: va chiamato dopo il saluto (che riscrive gli strati) e prima di avanzare il miscelatore
func strato(dt: float) -> void:
	if fase != &"porta" and fase != &"offre" and fase != &"via":
		return
	_t = fposmod(_t + dt, maxf(0.1, _anim.durata(&"Porta")))
	_peso = move_toward(_peso, 0.0 if fase == &"via" else 1.0, dt / (VIA_S if fase == &"via" else 0.4))
	if fase == &"via" and _peso <= 0.0:
		togli(true)
		return
	_anim.strati.append({"nome": &"Porta", "t": _t, "peso": _peso})


## Dopo che le ossa sono a posto: il piatto segue le mani, o scende sul suo posto in tavola
func segui(dt: float) -> void:
	if fase == &"":
		return
	var voce := _anim.voce()
	var posato: bool = fase == &"servito" or fase == &"resta" or (fase == &"serve" and voce.get("nome", &"") == &"Serve" and voce.t >= POSA_S)
	if not posato:
		piatto.global_transform = _tra_le_mani()
		var grande := clampf((_peso - 0.15) / 0.75, 0.0, 1.0)
		piatto.global_basis = Basis.IDENTITY.scaled(Vector3.ONE * maxf(0.001, grande * grande * (3.0 - 2.0 * grande)))
		return
	_vuoto(false)  # il piatto apparecchiato lascia il posto solo quando il suo arriva lì
	var tavola := _oggetti.nodo("og_piatto")
	if tavola:
		var meta := tavola.global_position
		piatto.global_position = piatto.global_position.lerp(meta, minf(1.0, dt * 14.0)) if dt > 0.0 else meta
		piatto.global_basis = Basis.IDENTITY
	if fase == &"resta" and _sk.global_position.distance_to(piatto.global_position) > LONTANA_M:
		togli(true)
