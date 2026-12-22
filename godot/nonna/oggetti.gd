extends RefCounted
## Gli oggetti dei luoghi (i gruppi «og_<luogo>» del modello): stanno fermi nel mondo alla loro postazione e le clip li
## muovono insieme alle mani. Qui anche la corda del pozzo (un tubo ritesa fra secchio, carrucola, mani e gancio), i
## momenti delle clip da annunciare (`Eventi.gesto`) e ciò che deve restare dove lei l'ha lasciato.

const Luoghi := preload("res://nonna/luoghi.gd")

## dove sta il portello del forno quando lei non ci lavora: a terra, appoggiato di fianco alla bocca
const CHIUSINO_A_TERRA := Vector3(0.5, 0.0, 0.42)
const CHIUSINO_PIEGA := 0.16  ## rad, appoggiato all'indietro
const CORDA_PUNTI := 25
const CORDA_LATI := 5
## clip → [istante s, nome del gesto, oggetto che dà la posizione («mano_d» = mano destra)]
const MOMENTI := {
	&"Pozzo": [[2.8, &"secchio_giu", "og_secchio"], [5.6, &"tonfo", "og_secchio"], [6.6, &"secchio_su", "og_secchio"],
		[13.0, &"versa_acqua", "og_getto"], [15.4, &"versa_fine", "og_getto"]],
	&"Orto": [[2.3, &"zappa", "og_cicoria_terra"], [6.3, &"cesto", "og_cicoria"]],
	&"Focolare": [[2.6, &"mescola", "og_mestolo"], [3.9, &"mescola", "og_mestolo"], [5.2, &"mescola", "og_mestolo"],
		[6.5, &"mescola", "og_mestolo"], [7.5, &"vapore", "og_brodo"], [9.2, &"soffia", "og_mestolo"]],
	&"Tavola": [[2.1, &"impasta", "og_pasta"], [4.6, &"impasta", "og_pasta"], [7.1, &"impasta", "og_pasta"],
		[10.25, &"farina", "mano_d"], [10.5, &"farina", "mano_d"], [10.75, &"farina", "mano_d"]],
	&"Sala": [[2.3, &"bicchiere", "og_bicchiere"], [9.2, &"piatto", "og_piatto"]],
	&"Forno": [[2.45, &"forno_apre", "og_chiusino"], [3.4, &"vapore", "og_pagnotta"], [9.25, &"forno_chiude", "og_chiusino"]],
	&"Taglia": [[2.8, &"taglio", "og_coltello_cucina"], [3.8, &"taglio", "og_coltello_cucina"],
		[4.8, &"taglio", "og_coltello_cucina"], [5.8, &"taglio", "og_coltello_cucina"]],
	&"Cantina": [[3.75, &"versa_vino", "og_getto_vino"], [7.0, &"versa_fine", "og_getto_vino"]],
	&"Dispensa": [[2.3, &"barattolo", "og_barattolo"], [10.55, &"posa", "og_barattolo"]],
	&"Uliveto": [[4.4, &"olive", "og_cesta_u"], [6.4, &"olive", "og_cesta_u"], [8.4, &"olive", "og_cesta_u"], [10.4, &"olive", "og_cesta_u"]],
	&"Serve": [[2.45, &"posa", "mano_d"]],
	&"Legna": [[4.15, &"legna", "og_legnetto"]],
	&"Semina": [[1.7, &"semina", "mano_d"], [3.9, &"semina", "mano_d"], [6.1, &"semina", "mano_d"]],
}

var gruppi: Dictionary = {}  ## luogo → Node3D
var _nodi: Dictionary = {}  ## nome → Node3D
var _corda: MeshInstance3D
var _dati_corda: Dictionary = {}
var _firma := Vector3.INF
var _voce: Dictionary = {}
var _prima := 0.0
var _nascosto := &""  ## il luogo i cui oggetti sono tolti di scena
var _dentro := false
var _lasciati: Dictionary = {}  ## clip del luogo → {t, pose {Node3D: [posizione, giro, scala]}}
var _riposo: Dictionary = {}  ## Node3D → [posizione, giro, scala] prima di ogni clip
var _figli: Dictionary = {}  ## luogo → Array dei suoi Node3D (cercati una volta sola)


func prepara(modello: Node3D, scala: float) -> void:
	for figlio in modello.get_children():
		if not figlio.name.begins_with("og_"):
			continue
		var luogo := StringName(String(figlio.name).substr(3))
		var g := figlio as Node3D
		if not Luoghi.stazioni().has(luogo):
			continue
		g.top_level = true
		var st: Dictionary = Luoghi.stazioni()[luogo]
		var n: Dictionary = Luoghi.nodi()[luogo]
		g.global_transform = Transform3D(Basis(Vector3.UP, st.faccia).scaled(Vector3.ONE * scala), n.p)
		gruppi[luogo] = g
		_figli[luogo] = g.find_children("*", "Node3D", true, false)
		for o: Node3D in _figli[luogo]:
			_riposo[o] = [o.position, o.quaternion, o.scale]
	for n in modello.find_children("og_*", "Node3D", true, false):
		_nodi[String(n.name)] = n
	for n: Node3D in _nodi.values():
		if n is MeshInstance3D:
			(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Preferenze.leggera() else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_monta_corda()


## dati scritti dalle scene di Blender per il luogo (libera, testa, mira…)
func dato(luogo: StringName, nome: String, altrimenti: Variant) -> Variant:
	var g: Node3D = gruppi.get(luogo)
	return g.get_meta(nome) if g and g.has_meta(nome) else altrimenti


## un punto del gruppo di un luogo, nel mondo
func nel_mondo(luogo: StringName, punto: Vector3) -> Vector3:
	var g: Node3D = gruppi.get(luogo)
	return g.global_transform * punto if g else punto


func nodo(nome: String) -> Node3D:
	return _nodi.get(nome)


## si vedono solo dalla parte della porta dove si sta
func mostra(dentro: bool) -> void:
	_dentro = dentro
	for k: StringName in gruppi:
		(gruppi[k] as Node3D).visible = Luoghi.stazioni()[k].dentro == dentro and k != _nascosto


## toglie di scena gli oggetti di un luogo («» = li rimette tutti)
func nascondi(luogo: StringName) -> void:
	_nascosto = luogo
	mostra(_dentro)


## Il nome di un dato nella scena: il secondo lavoro di un luogo lo ha con la clip in coda (libera_Legna)
static func chiave(luogo: StringName, clip: StringName, nome: String) -> String:
	var altro: Array = Luoghi.GESTO_ALTRO.get(luogo, [])
	return "%s_%s" % [nome, clip] if not altro.is_empty() and altro[0] == clip else nome


## Se se ne va a mani libere, le cose restano dove le ha messe (la cicoria nel cesto): senza, il miscelatore le
## riporterebbe al posto di partenza sotto gli occhi di chi guarda. Quando torna al lavoro sfumano verso la clip.
## Va chiamata dopo il miscelatore, a ogni fotogramma.
func resta(anim: RefCounted) -> void:
	for k: StringName in gruppi:
		if not Luoghi.GESTO.has(k):
			continue
		var clip: StringName = Luoghi.GESTO[k][0]
		var w: float = anim.peso(clip)
		var altro: StringName = Luoghi.GESTO_ALTRO[k][0] if Luoghi.GESTO_ALTRO.has(k) else &""
		if altro != &"":
			w += anim.peso(altro)
		if w >= 0.999:
			if not _lasciati.has(k):
				_lasciati[k] = {"clip": clip, "t": 0.0, "pose": {}}
			var voce: Dictionary = anim.voce()
			_lasciati[k].clip = voce.nome
			_lasciati[k].t = voce.t
			for n: Node3D in _figli[k]:
				_lasciati[k].pose[n] = [n.position, n.quaternion, n.scale]
		elif _lasciati.has(k):
			if not _a_mani_libere(k, _lasciati[k].clip, _lasciati[k].t):
				_lasciati.erase(k)  # le aveva in mano (guarda le mani di chi gioca): tornano al loro posto
				continue
			# il miscelatore ha scritto «riposo → clip» pesato w: si aggiunge lo scarto lasciato, pesato 1 − w
			for n: Node3D in _lasciati[k].pose:
				var p: Array = _lasciati[k].pose[n]
				var r: Array = _riposo[n]
				n.position += ((p[0] as Vector3) - (r[0] as Vector3)) * (1.0 - w)
				n.quaternion = Quaternion.IDENTITY.slerp((p[1] as Quaternion) * (r[1] as Quaternion).inverse(), 1.0 - w) * n.quaternion
				n.scale += ((p[2] as Vector3) - (r[2] as Vector3)) * (1.0 - w)


func _a_mani_libere(luogo: StringName, clip: StringName, t: float) -> bool:
	for x: Array in dato(luogo, chiave(luogo, clip, "libera"), []):
		if t >= x[0] - 0.1 and t <= x[1] + 0.1:
			return true
	return false


## Ciò che è ridotto a niente (la cicoria non ancora colta, il filo di vino chiuso) non si disegna: una chiamata in meno.
## Il legnetto a riposo sta dentro quello uguale della catasta. Il piatto lo nasconde e lo mostra «piatto.gd».
func sfoltisci() -> void:
	for n: Node3D in _riposo:
		if n is MeshInstance3D and n.name != &"og_piatto":
			n.visible = n.scale.x > 0.004 and (n.name != &"og_legnetto" or not n.position.is_equal_approx(_riposo[n][0]))


## Dietro un salto tutto torna com'era
func scorda() -> void:
	_lasciati.clear()


## Il portello del forno non copre il fuoco: sta a terra, e va sulla bocca solo mentre lei fa il gesto (quota 0..1).
## Si chiama dopo il miscelatore, che a ogni fotogramma riscrive la posa della clip.
func riponi(quota_forno: float) -> void:
	var c: Node3D = _nodi.get("og_chiusino")
	if not c or quota_forno >= 1.0:
		return
	var w := smoothstep(0.0, 1.0, quota_forno)
	c.position = CHIUSINO_A_TERRA.lerp(c.position, w)
	c.quaternion = Quaternion(Vector3.RIGHT, CHIUSINO_PIEGA).slerp(c.quaternion, w)


func _monta_corda() -> void:
	var g: Node3D = gruppi.get(&"pozzo")
	if not g or not g.has_meta("corda"):
		return
	for n: String in ["og_corda_s", "og_corda_a", "og_corda_b", "og_corda_v"]:
		if not _nodi.has(n):
			return
	_dati_corda = g.get_meta("corda")
	_corda = MeshInstance3D.new()
	_corda.mesh = ArrayMesh.new()
	var matassa: MeshInstance3D = _nodi.get("og_matassa")
	var m: Material = matassa.mesh.surface_get_material(0) if matassa else null
	if m is BaseMaterial3D:
		m = m.duplicate()
		(m as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	_corda.material_override = m
	g.add_child(_corda)


func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func ritendi_corda() -> void:
	if not _corda or not _corda.is_visible_in_tree():
		return
	var g: Node3D = gruppi[&"pozzo"]
	var inv := g.global_transform.affine_inverse()
	var S: Vector3 = inv * (_nodi["og_corda_s"] as Node3D).global_position
	var A: Vector3 = inv * (_nodi["og_corda_a"] as Node3D).global_position
	var B: Vector3 = inv * (_nodi["og_corda_b"] as Node3D).global_position
	var Vv: Vector3 = inv * (_nodi["og_corda_v"] as Node3D).global_position
	var firma := S + A * 3.0 + B * 7.0 + Vv * 11.0
	if firma.distance_to(_firma) < 0.0005:
		return  # ferma: non si rifà
	_firma = firma
	var c := _v(_dati_corda.ruota)
	var r: float = _dati_corda.raggio
	# dove la corda tocca la ruota (piano x-y): dal secchio a sinistra, dalle mani a destra, e l'arco sopra
	var tocca := func(p: Vector3, segno: float) -> float:
		return atan2(p.y - c.y, p.x - c.x) + segno * acos(minf(1.0, r / Vector2(p.x - c.x, p.y - c.y).length()))
	var f1: float = tocca.call(S, -1.0)
	var f2: float = tocca.call(A, 1.0)
	while f1 < f2:
		f1 += TAU
	while f1 - f2 > TAU:
		f1 -= TAU
	var P := PackedVector3Array()
	P.append(S)
	for i in 9:
		var f := f1 + (f2 - f1) * i / 8.0
		P.append(Vector3(c.x + r * cos(f), c.y + r * sin(f), c.z))
	P.append(A)
	P.append(B)
	var curva := func(a: Vector3, m: Vector3, b: Vector3, n: int) -> void:
		for i in range(1, n + 1):
			var u := float(i) / n
			P.append(a * (1.0 - u) * (1.0 - u) + m * 2.0 * u * (1.0 - u) + b * u * u)
	curva.call(B, Vv, _v(_dati_corda.gancio), 6)
	var coda: Array = _dati_corda.coda
	P.append(_v(coda[0]))
	curva.call(P[P.size() - 1], _v(coda[1]), _v(coda[2]), 6)
	_tubo(P, _dati_corda.spessore)


func _tubo(P: PackedVector3Array, raggio: float) -> void:
	var N := mini(P.size(), CORDA_PUNTI)
	var vert := PackedVector3Array()
	var norm := PackedVector3Array()
	var idx := PackedInt32Array()
	vert.resize(N * CORDA_LATI)
	norm.resize(N * CORDA_LATI)
	var n := Vector3.BACK
	var t := Vector3.UP
	for i in N:
		var d := P[mini(i + 1, N - 1)] - P[maxi(i - 1, 0)]
		if d.length_squared() > 1e-10:
			t = d.normalized()
		n -= t * n.dot(t)
		if n.length_squared() < 1e-6:
			n = Vector3(t.y, -t.x, 0)
		n = n.normalized()
		var b := t.cross(n)
		for j in CORDA_LATI:
			var f := TAU * j / CORDA_LATI
			var dir := n * cos(f) + b * sin(f)
			norm[i * CORDA_LATI + j] = dir
			vert[i * CORDA_LATI + j] = P[i] + dir * raggio
	for i in N - 1:
		for k in CORDA_LATI:
			var a := i * CORDA_LATI + k
			var b := i * CORDA_LATI + (k + 1) % CORDA_LATI
			idx.append_array([a, b, b + CORDA_LATI, a, b + CORDA_LATI, a + CORDA_LATI])
	var dati := []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = vert
	dati[Mesh.ARRAY_NORMAL] = norm
	dati[Mesh.ARRAY_INDEX] = idx
	var am := _corda.mesh as ArrayMesh
	am.clear_surfaces()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)


## Annuncia i momenti attraversati dalla clip in primo piano; mano = la mano destra nel mondo
func annuncia(voce: Dictionary, mano: Vector3) -> void:
	if voce.is_empty():
		return
	if not is_same(voce, _voce):
		_voce = voce
		_prima = -0.001
	var t: float = voce.t
	var da := _prima
	_prima = t
	if voce.get("vel", 1.0) < 0.0:
		return  # il gesto che torna indietro non rifà i suoi momenti
	if not MOMENTI.has(voce.nome) or voce.quota < 0.5:
		return
	for m: Array in MOMENTI[voce.nome]:
		var quando: float = m[0]
		var passato := (quando > da and quando <= t) if t >= da else (quando > da or quando <= t)
		if passato:
			var dove := mano
			var n: Node3D = _nodi.get(m[2])
			if n:
				dove = n.global_position
			Eventi.gesto.emit(m[1], dove)
