extends GestoMani
## I pasticciotti: la crema è negli stampini, si mette il disco di frolla e si sigilla il bordo col dito.

const PEZZI := 6
const CORSA := 0.2  ## metri di dito per chiuderne uno (circa due giri sul bordo)

var _fatti := PackedFloat32Array()
var _coperchi: Array[MeshInstance3D] = []
var _bordi: Array[MeshInstance3D] = []
var _sotto := -1


func prepara() -> void:
	istruzione = "Sigilla: gira col dito sul bordo"
	raggio = 0.235
	alto = 0.16
	piano = 0.03
	elevazione = 60.0
	spianatoia(0.56, 0.42)
	var latta := Forme.materiale(Color("b9b4a8"), 0.35, 0.8)
	var crema := Forme.materiale(Color("f2cf6a"), 0.3)
	var frolla := Forme.materiale(Color("e8c57a"), 0.75)
	frolla.albedo_texture = Forme.tessitura("frolla", Color("dccca6"), Color.WHITE, Vector2.ONE, 0.12)
	frolla.uv1_triplanar = true
	frolla.uv1_scale = Vector3.ONE * 8.0
	var forma := Forme.tornio([Vector2(0.001, 0.0), Vector2(0.034, 0.0), Vector2(0.047, 0.026), Vector2(0.051, 0.028), Vector2(0.046, 0.029), Vector2(0.041, 0.026), Vector2(0.031, 0.007), Vector2(0.001, 0.007)], 30)
	var ripieno := Forme.tornio([Vector2(0.043, 0.022), Vector2(0.03, 0.028), Vector2(0.015, 0.031), Vector2(0.001, 0.032)], 26)
	# chiara in cima, più scura nel solco attorno al bordo: la cupola si vede anche dall'alto
	var tinte := [Color(0.9, 0.84, 0.74), Color(0.74, 0.62, 0.48), Color(0.92, 0.86, 0.76), Color(1, 1, 1), Color(1.15, 1.14, 1.1), Color(1.15, 1.14, 1.1)]
	var cupola := Forme.tornio([Vector2(0.046, 0.0), Vector2(0.04, 0.007), Vector2(0.035, 0.022), Vector2(0.026, 0.031), Vector2(0.013, 0.036), Vector2(0.001, 0.038)], 30,
		func(i: int, _a: float) -> Color: return tinte[i])
	var chiusa := frolla.duplicate() as StandardMaterial3D
	chiusa.vertex_color_use_as_albedo = true
	var orlo := _pizzicato()
	_fatti.resize(PEZZI)
	for i in PEZZI:
		var stampo := Node3D.new()
		stampo.position = posto(i)
		stampo.scale = Vector3(1.28, 1.0, 0.86)  # il pasticciotto è ovale, e si deve vedere
		add_child(stampo)
		Forme.ombra(stampo, 0.13, 0.13, Vector3(0, 0.001, 0), 0.55)
		Forme.pezzo(stampo, forma, latta)
		Forme.pezzo(stampo, ripieno, crema)
		var c := Forme.pezzo(stampo, cupola, chiusa, Vector3(0, 0.027, 0))
		c.visible = false
		_coperchi.append(c)
		var b := Forme.pezzo(stampo, orlo, frolla, Vector3(0, 0.028, 0))
		b.visible = false
		_bordi.append(b)


## L'orlo pizzicato: un cordoncino a dentini, come lo lasciano le dita
func _pizzicato() -> ArrayMesh:
	var st := SurfaceTool.new()
	var dente := Forme.tornio(Forme.sagoma_palla(0.0065, 0.005, 6), 10)
	for k in 18:
		var a := TAU * k / 18.0
		st.append_from(dente, 0, Transform3D(Basis(Vector3.UP, -a).scaled_local(Vector3(1.25, 1.0, 0.85)), Vector3(cos(a) * 0.043, 0.0, sin(a) * 0.043)))
	return st.commit()


func posto(i: int) -> Vector3:
	return Vector3((i % 3 - 1) * 0.135, 0.0, (i / 3 - 0.5) * 0.12)


func _primo() -> int:
	for i in PEZZI:
		if _fatti[i] < 1.0:
			return i
	return -1


func _vicino(p: Vector3) -> int:
	var meglio := -1
	var d := 0.075
	for i in PEZZI:
		var q := Vector2(p.x - posto(i).x, p.z - posto(i).z).length()
		if q < d and _fatti[i] < 1.0:
			d = q
			meglio = i
	return meglio


func premi(p: Vector3) -> void:
	super(p)
	_sotto = _vicino(p)
	if _sotto >= 0:
		_mostra(_sotto)


func muovi(p: Vector3) -> void:
	var corsa := Vector2(p.x - dito.x, p.z - dito.z).length()
	super(p)
	if not premuto:
		return
	if _sotto < 0 or Vector2(p.x - posto(_sotto).x, p.z - posto(_sotto).z).length() > 0.09:
		_sotto = _vicino(p)
		return
	var i := _sotto
	_fatti[i] = minf(1.0, _fatti[i] + corsa / CORSA)
	_mostra(i)
	var somma := 0.0
	for f in _fatti:
		somma += f
	fatto = somma / PEZZI
	if _fatti[i] >= 1.0:
		suono(&"orecchietta", 100)
		momento(&"posa", posto(i), 200)
		vibra(25)
		pezzo_fatto(posto(i))
		_sotto = -1
		if somma > PEZZI - 0.05:
			fatto = 1.0


## Il disco di frolla scende sulla crema, poi il bordo si chiude
func _mostra(i: int) -> void:
	var k := _fatti[i]
	var c := _coperchi[i]
	c.visible = true
	c.position.y = 0.027 + 0.03 * maxf(0.0, 1.0 - k * 4.0)
	c.scale = Vector3(1.0, 1.15 - 0.35 * k, 1.0)
	_bordi[i].visible = k > 0.35
	_bordi[i].scale = Vector3(1.0, clampf(k, 0.35, 1.0) * 0.8, 1.0)


func rilascia() -> void:
	super()
	_sotto = -1


## Dalla tastiera il dito gira sul bordo di uno stampino alla volta
func guida(t: float) -> Vector3:
	var i := maxi(0, _primo())
	var p := posto(i) + Vector3(cos(t * 8.0) * 0.03, piano, sin(t * 8.0) * 0.026)
	if premuto and _sotto != i:
		_sotto = i
		dito = p
		_mostra(i)
	return p


func accenno(t: float) -> Vector3:
	return posto(maxi(0, _primo())) + Vector3(cos(t * 8.0) * 0.035, piano, sin(t * 8.0) * 0.03)
