extends RefCounted
## Gli oggetti dei luoghi (i gruppi «og_<luogo>» del modello): stanno fermi nel mondo alla loro postazione e le clip li
## muovono insieme alle mani. Qui anche i momenti delle clip da annunciare (`Eventi.gesto`) e ciò che deve restare dove
## lei l'ha lasciato. La fune del pozzo è in `fune.gd`.

const Luoghi := preload("res://nonna/luoghi.gd")
const Fune := preload("res://nonna/fune.gd")

## dove sta il portello del forno quando lei non ci lavora: a terra, appoggiato di fianco alla bocca
const CHIUSINO_A_TERRA := Vector3(0.5, 0.0, 0.42)
const CHIUSINO_PIEGA := 0.16  ## rad, appoggiato all'indietro
## clip → [istante s, nome del gesto, oggetto che dà la posizione («mano_d» = mano destra)]
const MOMENTI := {
	&"Pozzo": [[2.8, &"secchio_giu", "og_secchio"], [5.6, &"tonfo", "og_secchio"], [6.6, &"secchio_su", "og_secchio"],
		[13.0, &"versa_acqua", "og_getto"], [15.4, &"versa_fine", "og_getto"]],
	&"Orto": [[2.3, &"zappa", "og_cicoria_terra"], [6.3, &"cesto", "og_cicoria"]],
	&"Focolare": [[2.6, &"mescola", "og_mestolo"], [3.9, &"mescola", "og_mestolo"], [5.2, &"mescola", "og_mestolo"],
		[6.5, &"mescola", "og_mestolo"], [7.5, &"vapore", "og_brodo"], [9.2, &"soffia", "og_mestolo"]],
	&"Tavola": [[2.1, &"impasta", "og_pasta"], [4.6, &"impasta", "og_pasta"], [7.1, &"impasta", "og_pasta"],
		[10.25, &"farina", "mano_d"], [10.5, &"farina", "mano_d"], [10.75, &"farina", "mano_d"]],
	&"Sala": [[4.18, &"bicchiere", "og_bicchiere"], [9.32, &"piatto", "og_piatto"]],   # quando posano, non a mezz'aria
	&"Forno": [[2.45, &"forno_apre", "og_chiusino"], [3.4, &"vapore", "og_pagnotta"], [9.25, &"forno_chiude", "og_chiusino"]],
	&"Taglia": [[2.83, &"taglio", "og_coltello_cucina"], [3.92, &"taglio", "og_coltello_cucina"],   # la lama sul legno
		[4.92, &"taglio", "og_coltello_cucina"], [5.98, &"taglio", "og_coltello_cucina"]],
	&"Cantina": [[3.75, &"versa_vino", "og_getto_vino"], [7.0, &"versa_fine", "og_getto_vino"]],
	&"Dispensa": [[2.3, &"barattolo", "og_barattolo"], [10.55, &"posa", "og_barattolo"]],
	&"Uliveto": [[4.4, &"olive", "og_cesta_u"], [6.4, &"olive", "og_cesta_u"], [8.4, &"olive", "og_cesta_u"], [10.4, &"olive", "og_cesta_u"]],
	&"Serve": [[2.45, &"posa", "mano_d"]],
	&"Legna": [[4.0, &"legna", "og_legnetto"]],
	&"Semina": [[1.7, &"semina", "mano_d"], [3.9, &"semina", "mano_d"], [6.1, &"semina", "mano_d"]],
}

## ciò che non è zucchina si vede sul tagliere come un mucchietto del suo colore (collaudo: «trita le mandorle» e lei
## affettava zucchine). I nomi sono quelli di `cucina/taglio_scelta.gd`; chi manca resta chiaro (pasta, formaggio, pane…)
const COLORI := {&"mandorle": Color("d8b184"), &"noci": Color("8a5a34"), &"capperi": Color("6b7a3a"), &"aglio": Color("efe6cf"),
	&"cipolla": Color("e9dcc4"), &"pomodoro": Color("c0392b"), &"carota": Color("d9731f"), &"patata": Color("e0c27a"),
	&"peperone": Color("b8321f"), &"melanzana": Color("d9d2b0"), &"fungo": Color("cbb08c"), &"fico": Color("7d4a63"),
	&"mela": Color("e8d9a8"), &"limone": Color("e6d44c"), &"arancia": Color("e8912a"), &"zucca": Color("e08a1e"),
	&"prezzemolo": Color("3f7d2c"), &"cicoria": Color("4f7a35"), &"spinaci": Color("3a6b2e"), &"insalata": Color("8fb24f"),
	&"cavolo": Color("9cba6a"), &"cardo": Color("a9bd86"), &"cetriolo": Color("b9d48a"), &"carciofo": Color("8a8f5a"),
	&"carne": Color("a9433c"), &"rigaglie": Color("7a2e2a"), &"salume": Color("b44a42"), &"pollo": Color("e3b6a0"),
	&"polpo": Color("a4606a"), &"ricci": Color("d8701c"), &"acciughe": Color("8d7a6a"), &"pesce": Color("c9c9c2"),
	&"biscotto": Color("c9944f"), &"cotognata": Color("b4521f"), &"cotogna": Color("e3c352")}
const CHIARO := Color("ead9b0")
const PEZZI := 48

var gruppi: Dictionary = {}  ## luogo → Node3D
var _nodi: Dictionary = {}  ## nome → Node3D
var fune: RefCounted  ## la fune del pozzo (fune.gd), se il modello ha i suoi punti
var _voce: Dictionary = {}
var _prima := 0.0
var _nascosto := &""  ## il luogo i cui oggetti sono tolti di scena
var _dentro := false
var _lasciati: Dictionary = {}  ## clip del luogo → {t, pose {Node3D: [posizione, giro, scala]}}
var _riposo: Dictionary = {}  ## Node3D → [posizione, giro, scala] prima di ogni clip
var _figli: Dictionary = {}  ## luogo → Array dei suoi Node3D (cercati una volta sola)
var sul := &""  ## che cosa c'è sul tagliere al posto delle zucchine («» = le zucchine)
var _mucchio: MultiMeshInstance3D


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
	_versa_meglio()
	_riempi_bicchiere()
	_monta_corda()


## Il bicchiere del brindisi era solo vetro quasi invisibile: con un dito di vino si vede che cosa ha in mano
func _riempi_bicchiere() -> void:
	var bicchiere := _nodi.get("og_bicchiere") as MeshInstance3D
	if not bicchiere:
		return
	var vetro := bicchiere.get_active_material(0).duplicate() as StandardMaterial3D
	vetro.albedo_color.a = 0.45
	bicchiere.set_surface_override_material(0, vetro)
	var forma := CylinderMesh.new()
	forma.top_radius = 0.033
	forma.bottom_radius = 0.03
	forma.height = 0.045
	forma.radial_segments = 16
	forma.rings = 0
	var tinta := StandardMaterial3D.new()
	tinta.albedo_color = Color(0.36, 0.03, 0.07)
	tinta.roughness = 0.2
	forma.material = tinta
	var vino := MeshInstance3D.new()
	vino.name = "vino"
	vino.mesh = forma
	vino.position.y = 0.028  # il fondo del vetro sta a 0
	vino.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bicchiere.add_child(vino)


## Il getto del modello è un cilindro dritto e uguale (IP-N3: pareva una stecca grigia): al suo posto un filo che si
## assottiglia, ondeggia e sfuma, nella stessa misura (lungo 1 verso il basso, la clip lo scala)
func _versa_meglio() -> void:
	var maglia := _filo_d_acqua()
	for nome: String in ["og_getto", "og_filo"]:
		var n := _nodi.get(nome) as MeshInstance3D
		if n:
			n.mesh = maglia
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _filo_d_acqua() -> ArrayMesh:
	const ANELLI := 14
	const LATI := 6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ANELLI + 1:
		var u := float(i) / ANELLI  # 0 al becco, 1 dove arriva
		var r := 0.0085 * (1.0 - 0.45 * u) * (1.0 + 0.2 * sin(u * 23.0) + 0.12 * sin(u * 51.0 + 1.0))
		var storto := Vector3(0.0022 * sin(u * 13.0), 0.0, 0.0018 * sin(u * 17.0 + 2.0)) * u
		for k in LATI:
			var a := TAU * k / LATI
			var fuori := Vector3(cos(a), 0.0, sin(a))
			st.set_color(Color(0.78, 0.9, 0.97, lerpf(0.66, 0.2, u * u)).srgb_to_linear())
			st.set_normal(fuori)
			st.add_vertex(Vector3(0.0, -u, 0.0) + storto + fuori * r)
	for i in ANELLI:
		for k in LATI:
			var a := i * LATI + k
			var b := i * LATI + (k + 1) % LATI
			for v: int in [a, b, b + LATI, a, b + LATI, a + LATI]:
				st.add_index(v)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.04
	st.set_material(m)
	return st.commit()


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
			var t_via: float = _lasciati[k].t  # −10: un atto in più, di cui non si ricorda niente
			if not _a_mani_libere(k, _lasciati[k].clip, t_via) and (t_via < 0.0 or anim.tiene(_lasciati[k].clip, t_via)):
				_lasciati.erase(k)  # le aveva in mano (guarda le mani di chi gioca): tornano al loro posto
				continue
			# il miscelatore ha scritto «riposo → clip» pesato w: si aggiunge lo scarto lasciato, pesato 1 − w.
			# Solo dove uno scarto c'è: ciò che nessuna clip muove non viene riscritto, e anche il granello di uno
			# scarto nullo si sommava a ogni fotogramma (dopo qualche visita il cesto dell'orto girava da solo)
			for n: Node3D in _lasciati[k].pose:
				var p: Array = _lasciati[k].pose[n]
				var r: Array = _riposo[n]
				if not (p[0] as Vector3).is_equal_approx(r[0]):
					n.position += ((p[0] as Vector3) - (r[0] as Vector3)) * (1.0 - w)
				if not (p[1] as Quaternion).is_equal_approx(r[1]):
					n.quaternion = Quaternion.IDENTITY.slerp((p[1] as Quaternion) * (r[1] as Quaternion).inverse(), 1.0 - w) * n.quaternion
				if not (p[2] as Vector3).is_equal_approx(r[2]):
					n.scale += ((p[2] as Vector3) - (r[2] as Vector3)) * (1.0 - w)


func _a_mani_libere(luogo: StringName, clip: StringName, t: float) -> bool:
	for x: Array in dato(luogo, chiave(luogo, clip, "libera"), []):
		if t >= x[0] - 0.1 and t <= x[1] + 0.1:
			return true
	return false


## Ciò che è ridotto a niente (la cicoria non ancora colta, il filo di vino chiuso) non si disegna: una chiamata in meno.
## Il legnetto a riposo sta dentro quello uguale della catasta. Il piatto lo nasconde e lo mostra «piatto.gd».
## Al pozzo l'acqua che si versa la disegnano gli effetti (acqua_pozzo.gd, col movimento pieno): il getto del modello
## non deve starci insieme (questa funzione lo riaccendeva a ogni fotogramma, e le acque erano due)
func sfoltisci() -> void:
	var versano_gli_effetti := Effetti.attivo != null and not Preferenze.calmo()
	for n: Node3D in _riposo:
		if n is MeshInstance3D and n.name != &"og_piatto":
			n.visible = n.scale.x > 0.004 and (n.name != &"og_legnetto" or not n.position.is_equal_approx(_riposo[n][0]))
			if n.name == &"og_getto" and versano_gli_effetti:
				n.visible = false
			# (nella ciotola ci sono già le rondelle di zucchina: va via anche lei)
			if sul != &"" and (String(n.name).begins_with("og_zucchina") or String(n.name).begins_with("og_fetta") or n.name == &"og_ciotola"):
				n.visible = false


## Dietro un salto tutto torna com'era
func scorda() -> void:
	_lasciati.clear()


## Il passo della ricetta è un taglio: che cosa mettere sul tagliere. «», «zucchina» o «ortaggio» (il testo non lo
## dice) = le zucchine del modello
func sul_tagliere(cibo: StringName) -> void:
	sul = &"" if cibo in [&"zucchina", &"ortaggio"] else cibo
	var zucchina: Node3D = _nodi.get("og_zucchina")
	if sul != &"" and not _mucchio and zucchina and _riposo.has(zucchina):
		_mucchio = _fai_mucchio(zucchina.get_parent(), _riposo[zucchina][0])
	if _mucchio:
		_mucchio.visible = sul != &""
		if sul != &"":
			(_mucchio.material_override as StandardMaterial3D).albedo_color = COLORI.get(sul, CHIARO)


## pezzetti sparsi dove stava la zucchina («picciolo» è la sua punta; si allunga verso −x)
static func _fai_mucchio(padre: Node, picciolo: Vector3) -> MultiMeshInstance3D:
	var pezzo := SphereMesh.new()
	pezzo.radius = 0.016
	pezzo.height = 0.032
	pezzo.radial_segments = 6
	pezzo.rings = 3
	var tanti := MultiMesh.new()
	tanti.transform_format = MultiMesh.TRANSFORM_3D
	tanti.mesh = pezzo
	tanti.instance_count = PEZZI
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	for i in PEZZI:
		var raggio := sqrt(caso.randf())
		var giro := caso.randf() * TAU
		var dove := picciolo + Vector3(-0.09 + cos(giro) * raggio * 0.1, -0.012 + (1.0 - raggio) * 0.022, sin(giro) * raggio * 0.055)
		var forma := Basis.from_euler(Vector3(caso.randf_range(-0.4, 0.4), caso.randf() * TAU, caso.randf_range(-0.4, 0.4)))
		tanti.set_instance_transform(i, Transform3D(forma.scaled_local(Vector3(1.0, 0.55, 0.7)), dove))
	var m := MultiMeshInstance3D.new()
	m.name = "mucchietto"
	m.multimesh = tanti
	var pelle := StandardMaterial3D.new()
	pelle.roughness = 0.75
	m.material_override = pelle
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(m)
	return m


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
	fune = Fune.new()
	fune.prepara(g, _nodi.og_corda_s, _nodi.og_corda_a, _nodi.og_corda_b, _nodi.og_corda_v, _nodi.get("og_matassa"))


func ritendi_corda() -> void:
	if fune:
		fune.ritendi()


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
