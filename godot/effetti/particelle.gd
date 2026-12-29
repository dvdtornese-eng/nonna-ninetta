class_name Particelle
extends MultiMeshInstance3D
## La riserva delle particelle a colpi: array fissi, nessun oggetto nuovo mentre si gioca, un solo disegno.
## Piena la riserva, le nuove prendono il posto delle più vecchie.

const PASSI := 20  ## float per istanza nel buffer: 12 trasformazione, 4 colore, 4 dati
const ATLANTE := "res://effetti/tessiture/atlante.png"
const CHIARO_COSE := 0.35  ## quanto le cose solide restano chiare quando la luce cala

var _caso := RandomNumberGenerator.new()  ## suo: non sposta le scelte del gioco (le prove fissano il seme)
var massimo := 0
var vive := 0
## colore della luce all'aperto e in casa: tinge tutto ciò che non brilla da sé
var luce_fuori := Color.WHITE
var luce_dentro := Color(1.0, 0.86, 0.7)

var _buf := PackedFloat32Array()
var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _eta := PackedFloat32Array()
var _vita := PackedFloat32Array()
var _m0 := PackedFloat32Array()
var _m1 := PackedFloat32Array()
var _ang := PackedFloat32Array()
var _giro := PackedFloat32Array()
var _terra := PackedFloat32Array()
var _col := PackedColorArray()
var _tipo: Array[Ricetta] = []
var _prossima := 0


## Come si comporta una famiglia di particelle
class Ricetta:
	var cella := 0
	var fotogrammi := 1  ## celle consecutive percorse lungo la vita
	var vita := Vector2(0.5, 1.0)  ## s
	var misura := Vector2(0.05, 0.05)  ## m, inizio e fine
	var colore := Color.WHITE
	var colore2 := Color.WHITE  ## a caso fra i due
	var alfa := 1.0
	var gravita := 0.0  ## m/s², positiva = giù
	var freno := 0.0  ## 1/s
	var giro := 0.0  ## rad/s
	var modo := 0
	var entra := 0.05  ## s per comparire
	var esce := 0.6  ## frazione di vita da cui sfuma
	var vento := 0.0  ## quanto lo trascina il vento
	var sul_suolo := false  ## quando tocca terra si ferma lì (scaglie, semi)


func prepara(quante: int) -> void:
	massimo = quante
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = quante
	mm.visible_instance_count = 0
	multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://effetti/particelle.gdshader")
	mat.set_shader_parameter(&"atlante", load(ATLANTE))
	mat.render_priority = 2
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-200, -260, -200), Vector3(400, 320, 400))
	_buf.resize(quante * PASSI)
	_pos.resize(quante)
	_vel.resize(quante)
	_eta.resize(quante)
	_vita.resize(quante)
	_m0.resize(quante)
	_m1.resize(quante)
	_ang.resize(quante)
	_giro.resize(quante)
	_terra.resize(quante)
	_col.resize(quante)
	_tipo.resize(quante)


func svuota() -> void:
	vive = 0
	multimesh.visible_instance_count = 0


## Una particella nuova. `terra` = quota sotto la quale si ferma o muore; `scala` sulla misura;
## `tinta` (alfa > 0) sostituisce il colore della famiglia, con un poco di grana
func nasci(r: Ricetta, p: Vector3, v: Vector3, terra: float = -1.0e9, scala: float = 1.0, tinta: Color = Color(0, 0, 0, 0)) -> void:
	var i := vive
	if vive < massimo:
		vive += 1
	else:
		i = _prossima
		_prossima = (_prossima + 1) % massimo
	_pos[i] = p
	_vel[i] = v
	_eta[i] = 0.0
	_vita[i] = _caso.randf_range(r.vita.x, r.vita.y)
	var s := scala * _caso.randf_range(0.8, 1.2)
	_m0[i] = r.misura.x * s
	_m1[i] = r.misura.y * s
	_ang[i] = _caso.randf() * TAU
	_giro[i] = _caso.randf_range(-r.giro, r.giro)
	_terra[i] = terra
	_col[i] = r.colore.lerp(r.colore2, _caso.randf()) if tinta.a <= 0.0 else tinta.darkened(_caso.randf() * 0.18)
	_tipo[i] = r


func _process(delta: float) -> void:
	if vive == 0:
		if multimesh.visible_instance_count != 0:
			multimesh.visible_instance_count = 0
		return
	var dt := minf(delta, 0.05)
	var vento := Ambiente.vento
	var i := 0
	while i < vive:
		_eta[i] += dt
		var f := _eta[i] / _vita[i]
		var r := _tipo[i]
		var p := _pos[i]
		var v := _vel[i]
		if f < 1.0:
			v.y -= r.gravita * dt
			if r.freno > 0.0:
				v *= exp(-r.freno * dt)
			p += (v + vento * r.vento) * dt
			if p.y < _terra[i]:
				if r.sul_suolo:
					p.y = _terra[i]
					v = Vector3.ZERO
					_giro[i] = 0.0
				else:
					f = 1.0
		if f >= 1.0:
			# muore: l'ultima viva prende il suo posto
			vive -= 1
			if i < vive:
				_copia(vive, i)
			continue
		_pos[i] = p
		_vel[i] = v
		_ang[i] += _giro[i] * dt
		var a := r.alfa * minf(1.0, _eta[i] / r.entra) * (1.0 - smoothstep(r.esce, 1.0, f))
		var c := _col[i]
		if r.modo != 1 and r.modo != 3:
			var luce := luce_dentro if p.y < -100.0 else luce_fuori
			# foglie, olive e semi sono cose solide: tinte come il fumo, la sera parevano ritagli neri
			if r.modo == 0 and (r.cella == 12 or r.cella == 13):
				luce = luce.lerp(Color.WHITE, CHIARO_COSE)
			c *= luce
		var k := i * PASSI
		_buf[k] = v.x
		_buf[k + 3] = p.x
		_buf[k + 4] = v.y
		_buf[k + 7] = p.y
		_buf[k + 8] = v.z
		_buf[k + 11] = p.z
		_buf[k + 12] = c.r
		_buf[k + 13] = c.g
		_buf[k + 14] = c.b
		_buf[k + 15] = a
		_buf[k + 16] = r.cella + mini(r.fotogrammi - 1, int(f * r.fotogrammi))
		_buf[k + 17] = _ang[i]
		_buf[k + 18] = lerpf(_m0[i], _m1[i], 1.0 - (1.0 - f) * (1.0 - f))
		_buf[k + 19] = r.modo
		i += 1
	multimesh.buffer = _buf
	multimesh.visible_instance_count = vive


func _copia(da: int, a: int) -> void:
	_pos[a] = _pos[da]
	_vel[a] = _vel[da]
	_eta[a] = _eta[da]
	_vita[a] = _vita[da]
	_m0[a] = _m0[da]
	_m1[a] = _m1[da]
	_ang[a] = _ang[da]
	_giro[a] = _giro[da]
	_terra[a] = _terra[da]
	_col[a] = _col[da]
	_tipo[a] = _tipo[da]
