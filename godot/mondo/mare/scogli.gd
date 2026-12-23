class_name ScogliMare
extends MeshInstance3D
## Gli scogli che affiorano sotto la scogliera: calcare spezzato, bagnato a pelo d'acqua. Una sola maglia (un disegno),
## senza ombre. Il mare sa dove stanno dalla mappa della riva (schiuma e fondale basso attorno): se cambiano,
## si rifà la mappa (`cuoci_riva.tscn`).

## [x, z, raggio a pelo d'acqua, quanto sporge], metri
const SCOGLI := [
	[2.2, 39.4, 1.0, 0.45], [3.9, 40.3, 0.45, 0.18], [0.9, 40.9, 0.35, 0.12], [9.6, 38.3, 1.5, 0.75], [11.4, 39.4, 0.6, 0.25],
	[-8.2, 37.6, 1.2, 0.55], [-13.5, 36.2, 0.8, 0.35], [-12.0, 38.4, 0.4, 0.14], [16.5, 39.2, 0.8, 0.22], [23.5, 36.8, 1.7, 0.95],
	[26.6, 39.6, 0.7, 0.25], [36.0, 39.6, 1.3, 0.55], [-25.0, 39.4, 1.6, 0.7], [-44.0, 39.0, 1.4, 0.65], [49.0, 40.0, 1.9, 0.9],
	[-63.0, 41.5, 2.3, 1.1], [73.0, 40.5, 2.5, 1.2], [18.5, 50.0, 1.1, 0.16],
]


var _centri := PackedVector3Array()  ## di ogni scoglio, con il suo ingombro: servono a sapere se ce n'è uno in vista
var _ingombri := PackedFloat32Array()


## La maglia è una sola e il suo riquadro è largo 140 m: la si disegnava anche quando nessuno scoglio si vede
func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		visible = in_vista(camera.get_frustum(), _centri, _ingombri)


## Vero se almeno una delle sfere (centro, raggio) tocca il campo visivo; i piani guardano in fuori
static func in_vista(piani: Array[Plane], centri: PackedVector3Array, raggi: PackedFloat32Array) -> bool:
	for i in centri.size():
		var dentro := true
		for piano in piani:
			if piano.distance_to(centri[i]) > raggi[i]:
				dentro = false
				break
		if dentro:
			return true
	return false


func _ready() -> void:
	# fini solo quelli grossi vicino a dove passa la nonna: gli altri si vedono piccoli
	var fini := _sasso(2)
	var grossi := _sasso(1)
	var rumore := FastNoiseLite.new()
	rumore.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	rumore.frequency = 0.9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in SCOGLI.size():
		var s: Array = SCOGLI[n]
		rumore.seed = 100 + n
		var caso := RandomNumberGenerator.new()
		caso.seed = 7 * n + 3
		var giro := Basis(Vector3.UP, caso.randf() * TAU)
		var r: float = s[2]
		var su: float = s[3]
		# il centro sta poco sotto l'acqua: sopra esce la cima, sotto lo scoglio si allarga (e non si vede)
		var mezzo_alto := maxf(su * 1.6, r * 0.55)
		var centro := Vector3(s[0], Quote.MARE_Y - (mezzo_alto - su), s[1])
		_centri.append(centro)
		_ingombri.append(maxf(r * 2.0, mezzo_alto * 1.8))
		var base := fini if r >= 0.8 and absf(s[0]) < 30.0 and not Preferenze.leggera() else grossi
		var punti := PackedVector3Array()
		var tondi := PackedVector3Array()  ## verso di fuori della sfera di partenza, per ammorbidire le facce
		for p in base:
			# spezzato: grandi spigoli più una grana fine
			var k := 1.0 + (rumore.get_noise_3dv(p * 1.1) * 0.6 + rumore.get_noise_3dv(p * 3.4) * 0.22) * clampf(r, 0.55, 1.0)
			var q := giro * Vector3(p.x * r * 1.25 * k, p.y * mezzo_alto * k, p.z * r * k)
			# cima a gradoni, come il calcare della costa
			q.y = lerpf(q.y, snappedf(q.y, mezzo_alto * 0.34), 0.45)
			punti.append(centro + q)
			tondi.append(giro * Vector3(p.x / (r * 1.25), p.y / mezzo_alto, p.z / r).normalized())
		for t in range(0, punti.size(), 3):
			var a := punti[t]
			var b := punti[t + 1]
			var c := punti[t + 2]
			# sotto il mare non serve niente
			if maxf(a.y, maxf(b.y, c.y)) < Quote.MARE_Y - 0.35:
				continue
			var nor := (c - a).cross(b - a).normalized()
			for i in 3:
				st.set_normal((nor * 0.4 + tondi[t + i] * 0.6).normalized())  # spigoli smussati dal mare
				st.add_vertex(punti[t + i])
	mesh = st.commit()


## I triangoli (tre punti di fila) di una sfera di raggio 1 fatta spezzando un ottaedro
func _sasso(volte: int) -> PackedVector3Array:
	var punte := [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
	var tri := PackedVector3Array()
	for i in 4:
		var a: Vector3 = punte[i]
		var b: Vector3 = punte[(i + 1) % 4]
		tri.append_array([Vector3.UP, a, b, Vector3.DOWN, b, a])
	for v in volte + 1:
		var nuovi := PackedVector3Array()
		for t in range(0, tri.size(), 3):
			var a := tri[t]
			var b := tri[t + 1]
			var c := tri[t + 2]
			var ab := (a + b).normalized()
			var bc := (b + c).normalized()
			var ca := (c + a).normalized()
			nuovi.append_array([a, ab, ca, ab, b, bc, ca, bc, c, ab, bc, ca])
		tri = nuovi
	return tri
