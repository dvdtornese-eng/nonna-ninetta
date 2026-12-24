extends GestoMani
## I pasticciotti: la crema è negli stampini, si mette il disco di frolla e si sigilla il bordo col dito.

const PEZZI := 6
const CORSA := 0.2  ## metri di dito per chiuderne uno (circa due giri sul bordo)

var _fatti := PackedFloat32Array()
var _coperchi: Array[MeshInstance3D] = []
var _bordi: Array[MeshInstance3D] = []
var _disco: MeshInstance3D
var _sotto := -1
var _lato := 1  ## la mano al lavoro


func prepara() -> void:
	istruzione = "Sigilla: gira col dito sul bordo"
	raggio = 0.235
	alto = 0.16
	piano = 0.03
	elevazione = 58.0
	spianatoia(0.56, 0.42)
	var latta := metallo()
	var crema := Forme.materiale(Color.WHITE, 0.26)
	crema.vertex_color_use_as_albedo = true
	crema.vertex_color_is_srgb = true
	var frolla := pasta_frolla()
	var forma := latta_a_coste()
	# la fodera di frolla che spunta attorno alla crema, e la crema a cupoletta
	var fodera := Forme.tornio([Vector2(0.0465, 0.025), Vector2(0.045, 0.0325), Vector2(0.041, 0.0325), Vector2(0.037, 0.025)], 30)
	var gialli := [Color("d99a1e"), Color("eeb52e"), Color("fcd052"), Color("ffdd70"), Color("ffe27e")]
	var ripieno := Forme.tornio([Vector2(0.0395, 0.022), Vector2(0.035, 0.031), Vector2(0.025, 0.038), Vector2(0.013, 0.042), Vector2(0.001, 0.043)], 26,
		func(i: int, _a: float) -> Color: return gialli[i])
	var cupola := coperchio()
	var chiusa := frolla.duplicate() as StandardMaterial3D
	chiusa.vertex_color_use_as_albedo = true
	var orlo := pizzicato()
	_fatti.resize(PEZZI)
	for i in PEZZI:
		var stampo := Node3D.new()
		stampo.position = posto(i)
		stampo.scale = Vector3(1.34, 1.12, 0.96)  # il pasticciotto è ovale, e si deve vedere
		add_child(stampo)
		Forme.ombra(stampo, 0.13, 0.13, Vector3(0, 0.001, 0), 0.55)
		Forme.pezzo(stampo, forma, latta)
		Forme.pezzo(stampo, ripieno, crema)
		Forme.pezzo(stampo, fodera, frolla)
		var c := Forme.pezzo(stampo, cupola, chiusa, Vector3(0, 0.027, 0))
		c.visible = false
		_coperchi.append(c)
		var b := Forme.pezzo(stampo, orlo, frolla, Vector3(0, 0.031, 0))
		b.visible = false
		_bordi.append(b)
	# il disco del prossimo, fra le dita
	_disco = Forme.pezzo(self, Forme.tornio([Vector2(0.044, 0.0), Vector2(0.043, 0.004), Vector2(0.02, 0.006), Vector2(0.001, 0.006)], 30), frolla)
	_mani_al_lavoro(1.0)


## La mano dalla parte dello stampino porta il disco di frolla, poi pizzica il bordo seguendo il giro del dito
func _mani_al_lavoro(delta: float) -> void:
	var resta := _primo() >= 0
	_disco.visible = resta and not premuto
	if not resta and not premuto:
		scosta(1, delta)
		scosta(-1, delta)
		return
	var qui := posto(maxi(0, _primo()))
	_lato = dalla_parte(dito.x if premuto else qui.x, _lato)
	# si pizzica l'orlo dalla parte del braccio: il mezzo del pasticciotto resta in vista
	var su := Vector3(dito.x + 0.024 * _lato, 0.058, dito.z) if premuto else qui + Vector3(0.062 * _lato, 0.095, 0.02)
	porta_mano(_lato, &"pizzico", &"pizzico", su, ManiNonna.base_mano(_lato, DI_LATO, 12.0, -10.0), delta, 20.0)
	scosta(-_lato, delta)
	var m: MeshInstance3D = _mani.get(_lato)
	if m:
		_disco.position = m.transform * ManiNonna.punto(m, &"pizzico") + Vector3(-0.026 * _lato, -0.008, -0.01)


func _process(delta: float) -> void:
	_mani_al_lavoro(delta)


## Lo stampino di latta: serve anche al forno (forno.gd)
static func metallo() -> StandardMaterial3D:
	var m := Forme.materiale(Color("aca79c"), 0.32, 0.85)
	m.vertex_color_use_as_albedo = true
	return m


static func pasta_frolla() -> StandardMaterial3D:
	var m := Forme.materiale(Color("e8c57a"), 0.75)
	m.albedo_texture = Forme.grana("frolla")
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 8.0
	return m


## Latta a coste: chiaro e scuro alternati attorno fanno la plissettatura
static func latta_a_coste() -> ArrayMesh:
	return Forme.tornio([Vector2(0.001, 0.0), Vector2(0.034, 0.0), Vector2(0.048, 0.026), Vector2(0.053, 0.029), Vector2(0.047, 0.03), Vector2(0.041, 0.026), Vector2(0.031, 0.007), Vector2(0.001, 0.007)], 48,
		func(i: int, a: float) -> Color:
			var v := 1.0 + 0.3 * cos(a * 16.0) if i in [1, 2, 3] else 1.0
			return Color(v, v, v))


## La cupola di frolla: chiara in cima, più scura nel solco attorno al bordo, così si vede anche dall'alto
static func coperchio() -> ArrayMesh:
	var tinte := [Color(0.9, 0.84, 0.74), Color(0.74, 0.62, 0.48), Color(0.92, 0.86, 0.76), Color(1, 1, 1), Color(1.15, 1.14, 1.1), Color(1.15, 1.14, 1.1)]
	return Forme.tornio([Vector2(0.048, 0.0), Vector2(0.043, 0.008), Vector2(0.039, 0.025), Vector2(0.03, 0.039), Vector2(0.016, 0.048), Vector2(0.001, 0.051)], 30,
		func(i: int, _a: float) -> Color: return tinte[i])


## L'orlo pizzicato: un cordoncino a dentini, come lo lasciano le dita
static func pizzicato() -> ArrayMesh:
	var st := SurfaceTool.new()
	var dente := Forme.tornio(Forme.sagoma_palla(0.0065, 0.005, 6), 10)
	for k in 18:
		var a := TAU * k / 18.0
		st.append_from(dente, 0, Transform3D(Basis(Vector3.UP, -a).scaled_local(Vector3(1.25, 1.0, 0.85)), Vector3(cos(a) * 0.045, 0.0, sin(a) * 0.045)))
	return st.commit()


func posto(i: int) -> Vector3:
	return Vector3((i % 3 - 1) * 0.147, 0.0, (i / 3 - 0.5) * 0.135)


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
	c.scale = Vector3(1.0, 1.12 - 0.26 * k, 1.0)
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
