extends RefCounted
## L'ombra di contatto: una macchia morbida appoggiata a terra sotto un oggetto (arredi, Ape, bici).
## Senza, di giorno sembrano sospesi, e in qualità leggera non hanno nessuna ombra.

static var _quadro: QuadMesh


static func quadro() -> QuadMesh:
	if _quadro == null:
		_quadro = QuadMesh.new()
		_quadro.size = Vector2(2, 2)
		_quadro.orientation = PlaneMesh.FACE_Y
		_quadro.material = load("res://materiali/comune-terra/ombra.tres")
	return _quadro


## La macchia per un oggetto in (x, z), largo 2·mx e fondo 2·mz, girato di «giro»: si stende un po' oltre il piede
static func posa(x: float, z: float, mx: float, mz: float, giro: float) -> Transform3D:
	var base := Basis(Vector3.UP, giro).scaled_local(Vector3(mx + 0.14, 1.0, mz + 0.14))
	return Transform3D(base, Vector3(x, Quote.altezza(x, z) + 0.012, z))
