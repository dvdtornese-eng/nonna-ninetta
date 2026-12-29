extends Node3D
## Il bucato steso: due pali, la corda che fa la pancia e i panni che il vento muove (lo shader `panni.gdshader`).
## Nei colori dei vertici il tessuto; in UV (u, v) la posizione nel panno (v = 0 sulla corda), in UV2 la fase del
## vento e il disegno (0 tinta unita, 1 righe rosse, 2 quadretti, 3 righe blu).

const F := preload("res://mondo/terra/forme.gd")
const O := preload("res://mondo/terra/oggetti.gd")
const ALTEZZA := 1.82  ## metri: dove la corda è legata ai pali
const PANCIA := 0.14   ## quanto scende in mezzo

## [largo, lungo, colore, disegno]
const CAPI := [
	[1.15, 1.05, Color(0.93, 0.91, 0.86), 0],  # il lenzuolo
	[0.46, 0.66, Color(0.90, 0.87, 0.80), 1],  # lo strofinaccio a righe rosse
	[0.62, 0.74, Color(0.34, 0.46, 0.64), 2],  # la tovaglia a quadretti
	[0.55, 0.86, Color(0.95, 0.93, 0.88), 0],  # il grembiule della nonna
	[0.44, 0.60, Color(0.88, 0.84, 0.74), 3],  # l'asciugamano a righe blu
]

var _panni: MeshInstance3D


## Stende il filo fra due punti a terra; «pochi» = quattro capi (nel cortile si vede da lontano). Pali e corda
## si aggiungono al banco «f» della zona (stesso materiale degli arredi: nessuna chiamata in più).
func stendi(da: Vector2, a: Vector2, pochi: bool, f: F, vista: float) -> void:
	var capo_a := Vector3(da.x, Quote.altezza(da.x, da.y) + ALTEZZA, da.y)
	var capo_b := Vector3(a.x, Quote.altezza(a.x, a.y) + ALTEZZA, a.y)
	var lungo := capo_a.distance_to(capo_b)
	var verso := (capo_b - capo_a) / lungo
	var normale := verso.cross(Vector3.UP).normalized()

	for p: Vector3 in [capo_a, capo_b]:
		f.nuovo()
		f.bastone(Vector3(p.x, Quote.altezza(p.x, p.z) - 0.05, p.z), p + Vector3(0, 0.1, 0), 0.05, 0.038, 7, O.LEGNO_VECCHIO, F.LEGNO)
		f.bastone(p + Vector3(0, 0.02, 0) - normale * 0.14, p + Vector3(0, 0.02, 0) + normale * 0.14, 0.022, 0.022, 5, O.LEGNO, F.LEGNO)
	var via := PackedVector3Array()
	for i in 17:
		var k := i / 16.0
		via.append(capo_a.lerp(capo_b, k) - Vector3(0, PANCIA * 4.0 * k * (1.0 - k), 0))
	f.corda(via, 0.006, O.CORDA, F.CORDA, 3)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# anche da lontano qualche panno colorato: di sole lenzuola parevano cartoncini bianchi
	var ordine := [2, 0, 1, 4] if pochi else [1, 0, 3, 2, 4, 1]
	var pieno := 0.0
	for i: int in ordine:
		pieno += CAPI[i][0]
	var aria := maxf(0.05, (lungo - pieno) / (ordine.size() + 1))
	var u := aria
	var n := 0
	for i: int in ordine:
		var capo: Array = CAPI[i]
		if u + capo[0] > lungo - 0.03:
			break
		_panno(st, capo_a, capo_b, u / lungo, (u + capo[0]) / lungo, capo, normale, fposmod(n * 0.37, 1.0))
		# le mollette
		for k: float in [u / lungo + 0.012, (u + capo[0]) / lungo - 0.012]:
			var p := capo_a.lerp(capo_b, k) - Vector3(0, PANCIA * 4.0 * k * (1.0 - k), 0)
			var mf := F.new()
			mf.scatola(Transform3D(Basis(Vector3.UP, atan2(-verso.z, verso.x)), p), Vector3(0.022, 0.075, 0.028), O.LEGNO_VECCHIO, F.LEGNO)
			for j in range(0, mf.indici.size()):
				var v := mf.indici[j]
				st.set_normal(mf.normali[v])
				st.set_color(Color(0.55, 0.4, 0.22))
				st.set_uv(Vector2(0.5, 0.0))
				st.set_uv2(Vector2.ZERO)
				st.add_vertex(mf.punti[v])
		u += capo[0] + aria
		n += 1
	var mesh := st.commit()
	mesh.surface_set_material(0, load("res://materiali/comune-terra/panni.tres"))
	_panni = MeshInstance3D.new()
	_panni.name = "Panni"
	_panni.mesh = mesh
	_panni.visibility_range_end = vista
	_panni.extra_cull_margin = 0.4
	_panni.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Preferenze.leggera() or pochi else GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(_panni)


## Con la pioggia i panni si ritirano (restano pali e corda)
func ritira(si: bool) -> void:
	if _panni:
		_panni.visible = not si


## Un panno appeso fra le frazioni k0 e k1 del filo: una griglia 6 × 6 che segue la pancia della corda
func _panno(st: SurfaceTool, a: Vector3, b: Vector3, k0: float, k1: float, capo: Array, normale: Vector3, fase: float) -> void:
	const NU := 6
	const NV := 6
	var colore: Color = capo[2]
	var disegno := float(capo[3])
	var punto := func(i: int, j: int) -> Array:
		var u := float(i) / NU
		var v := float(j) / NV
		var k := lerpf(k0, k1, u)
		var p := a.lerp(b, k) - Vector3(0, PANCIA * 4.0 * k * (1.0 - k), 0)
		p.y -= v * capo[1] * (1.0 - 0.02 * sin(u * 9.0 + fase * 7.0))
		# le pieghe dritte dello stiro e il panno che si stringe un filo in basso
		p += normale * sin(u * 11.0 + fase * 20.0) * 0.022 * v
		p += (b - a).normalized() * (0.5 - u) * 0.05 * v
		return [p, Vector2(u, v)]
	for j in NV:
		for i in NU:
			var q0: Array = punto.call(i, j + 1)
			var q1: Array = punto.call(i, j)
			var q2: Array = punto.call(i + 1, j)
			var q3: Array = punto.call(i + 1, j + 1)
			for q: Array in [q0, q1, q2, q0, q2, q3]:
				st.set_normal(normale)
				st.set_color(colore)
				st.set_uv(q[1])
				st.set_uv2(Vector2(fase, disegno))
				st.add_vertex(q[0])
