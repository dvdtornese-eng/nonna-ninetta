extends Node3D
## Le cose che fanno vivere la masseria: giare, panche, legnaie, attrezzi, sedie fuori dalla porta, il bucato steso,
## la raccolta delle olive. Tutto costruito da `oggetti.gd` e unito per zona: poche chiamate di disegno.
## Regole dei posti: niente sulle strade della nonna (lo controlla test_terra_arredi.gd) né in mezzo ai recinti degli
## animali; contro i muri, il davanti (-Z dell'oggetto) guarda fuori.

const F := preload("res://mondo/terra/forme.gd")
const O := preload("res://mondo/terra/oggetti.gd")
const V := preload("res://mondo/terra/vasellame.gd")
const Panni := preload("res://mondo/terra/panni.gd")

const SU := PI  ## spalle a un muro che guarda a sud (il davanti verso il mare)
const OV := PI / 2.0  ## spalle a est: il davanti guarda a ovest

## Dove sta ogni cosa: [zona, che cosa, x, z, giro, {extra}]. Le zone «raccolto» ed «estate» cambiano con la stagione.
const POSTI := [
	# --- la facciata sud dell'ala est, quella che si vede arrivando al pozzo
	["est", &"giara", 21.0, -3.45, OV, {"smaltata": true}],
	["est", &"vaso", 21.12, -4.15, OV, {}],
	["est", &"scopa", 21.35, -4.8, OV, {}],
	["est", &"appeso", 21.4, -3.95, OV, {"che": &"peperoni", "h": 2.3}],
	["est", &"giara", 22.55, -2.37, SU, {"alta": 0.92}],
	["est", &"giara", 23.3, -2.42, SU, {"alta": 0.68, "smaltata": true}],
	["est", &"appeso", 22.5, -2.8, SU, {"che": &"pomodori", "h": 2.35}],
	["est", &"appeso", 23.05, -2.8, SU, {"che": &"aglio", "h": 2.2}],
	["est", &"panca", 25.6, -2.53, SU, {}],
	["est", &"vaso", 24.45, -2.5, SU, {}],
	["est", &"cesto", 25.95, -2.53, SU, {"dentro": &"arance", "h": 0.48, "r": 0.17}],
	["est", &"scala", 27.3, -1.9, SU, {}],
	["est", &"appeso", 28.35, -2.8, SU, {"che": &"pomodori", "h": 2.4}],
	["est", &"legnaia", 29.95, -2.48, SU, {"lunga": 2.2, "file": 5}],
	# --- ai lati del portale: sedile, giare, vasi, le sedie fuori dalla porta, la legnaia, gli attrezzi
	# (stessa zona dell'ala est: si vedono insieme, e sono una maglia sola)
	["est", &"panca", 9.05, -6.8, SU, {}],
	["est", &"vaso", 10.72, -7.02, SU, {"r": 0.22}],
	["est", &"vaso", 15.3, -7.02, SU, {"r": 0.22}],
	["est", &"giara", 16.4, -6.66, SU, {"alta": 0.92, "smaltata": true}],
	["est", &"giara", 17.2, -6.72, SU, {"alta": 0.66}],
	["est", &"sedia", 6.45, -7.03, SU - 0.2, {}],
	["est", &"sedia", 7.4, -6.95, SU + 0.45, {}],
	["est", &"cesto", 6.93, -6.86, SU, {"dentro": &"arance", "r": 0.19}],
	["est", &"appeso", 6.9, -7.5, SU, {"che": &"peperoni", "h": 2.35}],
	["est", &"legnaia", 4.85, -7.2, SU, {"lunga": 1.9, "file": 4}],
	["est", &"zappa", 3.45, -7.45, SU, {}],
	["est", &"forcone", 3.75, -7.45, SU, {}],
	# --- il cortile, dentro il portale
	["cortile", &"tavolo", 6.6, -14.0, 0.25, {}],
	["cortile", &"sedia", 5.55, -13.85, -PI / 2.0 + 0.25, {}],
	["cortile", &"sedia", 7.7, -14.2, PI / 2.0 + 0.1, {}],
	["cortile", &"sedia", 6.3, -14.85, 0.15, {}],
	["cortile", &"botte", 2.85, -26.68, SU, {}],
	["cortile", &"botte", 3.6, -26.75, SU, {"alta": 0.82}],
	["cortile", &"cassetta", 7.85, -26.85, SU + 0.1, {}],
	["cortile", &"cassetta", 8.5, -26.8, SU - 0.15, {"olive": false}],
	["cortile", &"giara", 13.05, -26.72, SU, {"alta": 0.95}],
	["cortile", &"giara", 13.85, -26.75, SU, {"alta": 0.78, "smaltata": true}],
	["cortile", &"giara", 14.55, -26.82, SU, {"alta": 0.6}],
	["cortile", &"appeso", 6.45, -27.2, SU, {"che": &"pomodori", "h": 2.7}],
	["cortile", &"appeso", 7.0, -27.2, SU, {"che": &"aglio", "h": 2.6}],
	["cortile", &"appeso", 9.6, -27.2, SU, {"che": &"peperoni", "h": 2.7}],
	["cortile", &"vaso", 3.85, -26.98, SU, {}],
	["cortile", &"vaso", 10.1, -26.95, SU, {"r": 0.22}],
	["cortile", &"carretto", 17.4, -20.0, 0.75, {}],
	["cortile", &"legnaia", 18.7, -26.9, SU, {"lunga": 2.2, "file": 4}],
	# --- l'ala ovest: il sedile sotto la finestra, la bici è accanto
	["ovest", &"panca", -5.0, -9.4, SU, {}],
	["ovest", &"vaso", -6.3, -9.38, SU, {}],
	["ovest", &"vaso", -3.7, -9.38, SU, {"r": 0.22}],
	["ovest", &"annaffiatoio", -2.9, -9.25, 0.9, {}],
	["ovest", &"appeso", -6.9, -9.65, SU, {"che": &"pomodori", "h": 2.35}],
	["ovest", &"appeso", -3.4, -9.65, SU, {"che": &"aglio", "h": 2.3}],
	["ovest", &"appeso", -2.4, -9.65, SU, {"che": &"peperoni", "h": 2.35}],
	["ovest", &"appeso", -1.85, -9.65, SU, {"che": &"aglio", "h": 2.25}],
	["ovest", &"giara", -0.75, -9.22, SU, {"alta": 0.86}],
	["ovest", &"zappa", -9.8, -12.0, -OV, {"piena": true}],
	["ovest", &"forcone", -9.8, -12.4, -OV, {"piena": true}],
	["ovest", &"botte", -10.12, -19.5, -OV, {"piena": true}],
	["ovest", &"cassetta", -10.15, -23.3, -OV, {"olive": false, "piena": true}],
	# --- l'orto: gli attrezzi contro il muretto
	["orto", &"zappa", -12.75, 3.95, 0.0, {}],
	["orto", &"annaffiatoio", -9.6, 3.7, -0.8, {}],
	["orto", &"cesto", -12.7, 3.45, 0.0, {"r": 0.24, "dentro": &"verdure"}],
	# --- il sedile di pietra del belvedere, che guarda il mare
	["costa", &"panca", 3.0, 32.9, PI, {"lunga": 1.7, "spalliera": true}],
	["costa", &"vaso", 3.62, 32.9, PI, {"r": 0.085, "h": 0.47}],
	# i sassi attorno al sedile e lungo il ciglio (bassi: non sono un ostacolo)
	["costa", &"sassi", 2.2, 32.7, 0.0, {"r": 1.1, "quanti": 34}],
	["costa", &"sassi", 4.5, 33.2, 0.0, {"r": 1.3, "quanti": 30}],
	["costa", &"sassi", 6.4, 30.4, 0.0, {"r": 1.2, "quanti": 22}],
	["costa", &"sassi", 2.6, 30.8, 0.0, {"r": 1.3, "quanti": 22}],
	# --- la raccolta delle olive (autunno e inverno)
	["raccolto", &"scala_ulivo", -0.35, 29.35, -OV, {}],
	["raccolto", &"cassetta", 0.75, 30.35, 0.5, {}],
	["raccolto", &"cassetta", 1.0, 30.95, -0.3, {}],
	["raccolto", &"cesto", 0.25, 30.7, 0.0, {"dentro": &"olive", "r": 0.25}],
	["raccolto", &"rete", -1.6, 29.1, 0.0, {"r": 2.3}],
	# --- d'estate sui terrazzi si secca al sole
	["estate", &"graticcio", -4.6, -15.0, 0.1, {"che": &"fichi", "h": 5.55}],
	["estate", &"graticcio", -5.2, -17.0, -0.05, {"che": &"fichi", "h": 5.55}],
	["estate", &"graticcio", 25.8, -9.0, PI / 2.0, {"che": &"pomodori", "h": 6.1}],
	["estate", &"graticcio", 27.6, -9.1, PI / 2.0 + 0.1, {"che": &"pomodori", "h": 6.1}],
]
## Il bucato: [zona, da (x, z), a (x, z)]. Con la pioggia lo si ritira.
const FILI := [
	["est", Vector2(16.5, 2.15), Vector2(20.9, -0.35)],
	["cortile", Vector2(9.2, -17.0), Vector2(15.4, -18.3)],
]
## Quanto posto prende ogni cosa a terra (larga lungo X dell'oggetto, fonda lungo Z), per ombre, prove e animali
const INGOMBRI := {
	&"giara": Vector2(0.74, 0.74), &"vaso": Vector2(0.46, 0.46), &"scopa": Vector2(0.28, 0.4), &"panca": Vector2(1.5, 0.45),
	&"cesto": Vector2(0.46, 0.46), &"scala": Vector2(0.5, 0.9), &"legnaia": Vector2(2.1, 0.6), &"sedia": Vector2(0.48, 0.48),
	&"zappa": Vector2(0.2, 0.45), &"forcone": Vector2(0.28, 0.45), &"tavolo": Vector2(1.45, 0.8), &"botte": Vector2(0.72, 0.72),
	&"cassetta": Vector2(0.6, 0.42), &"carretto": Vector2(1.7, 2.6), &"annaffiatoio": Vector2(0.3, 0.6), &"scala_ulivo": Vector2(0.5, 0.9),
	&"graticcio": Vector2(1.55, 0.85),
}

## Ogni zona si disegna fin dove la si distingue: è il tetto dei triangoli (ARCHITETTURA §4). Le zone che il gioco
## guarda da vicino, al pozzo (ali est e ovest), in qualità piena fanno anche l'ombra vera del sole: con la sola macchia
## di contatto sedie, legnaie e giare parevano incollate al muro. Le altre hanno la macchia e basta.
const CON_OMBRA := ["est", "ovest"]
const CORTILE_LEGGERA := [&"carretto", &"legnaia", &"giara"]
const VISTA := {"est": 52.0, "ovest": 44.0, "cortile": 34.0, "orto": 40.0, "costa": 60.0, "raccolto": 45.0, "estate": 70.0}

## Le macchie di contatto di chi sta fuori di qui (Ape, bici): entrano nella stessa maglia delle altre
var altre_ombre: Array = []
var _zone: Dictionary[String, Node3D] = {}
var _fili: Array[Node3D] = []
var _ombre: MultiMesh
var _ombre_fisse := 0  ## le prime macchie ci sono sempre; quelle dopo sono della raccolta delle olive


func _ready() -> void:
	var leggera := Preferenze.leggera()
	var materiale := load("res://materiali/comune-terra/arredo.tres") as ShaderMaterial
	var forme: Dictionary[String, RefCounted] = {}
	var ombre: Array[Array] = []  ## [zona, x, z, mezza larghezza, mezza fonda, giro]
	for p: Array in POSTI:
		var extra: Dictionary = p[5]
		var zona: String = p[0]
		# nel cortile la nonna non entra: in leggera resta solo ciò che si riconosce da fuori, attraverso l'arco
		if leggera and (extra.get("piena", false) or (zona == "cortile" and not p[1] in CORTILE_LEGGERA)):
			continue
		if not forme.has(zona):
			forme[zona] = F.new()
			forme[zona].grana = 0.6 if leggera else 1.0
		var cosa: StringName = p[1]
		_posa(forme[zona], cosa, Vector2(p[2], p[3]), p[4], extra)
		if INGOMBRI.has(cosa) and not extra.has("h"):
			var mis: Vector2 = INGOMBRI[cosa]
			if extra.has("lunga"):
				mis.x = extra.lunga + 0.15
			var c := Vector2(p[2], p[3])
			# chi sta appoggiato al muro ha il piede spostato in avanti
			if cosa in [&"zappa", &"forcone", &"scopa"]:
				c += Vector2(-sin(p[4]), -cos(p[4])) * 0.22
			ombre.append([zona, c.x, c.y, mis.x * 0.5, mis.y * 0.5, p[4]])
	for zona in forme:
		var nodo := Node3D.new()
		nodo.name = zona.capitalize()
		add_child(nodo)
		_zone[zona] = nodo
	for filo: Array in FILI:
		if leggera and filo[0] == "cortile":
			continue
		var bucato := Panni.new()
		bucato.name = "Bucato"
		_zone[filo[0]].add_child(bucato)
		# pali e corda entrano nella maglia della zona: i panni si vedono fin dove si vedono i pali
		bucato.stendi(filo[1], filo[2], filo[0] == "cortile", forme[filo[0]], VISTA[filo[0]] * (0.72 if leggera else 1.0))
		_fili.append(bucato)
	for zona in forme:
		var m := MeshInstance3D.new()
		m.name = "Cose"
		m.mesh = forme[zona].mesh(materiale)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if not leggera and zona in CON_OMBRA else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = VISTA[zona] * (0.72 if leggera else 1.0)
		_zone[zona].add_child(m)
	_ombre_di_contatto(ombre)
	_reti()
	Eventi.ambiente_cambiato.connect(_stagione)
	_stagione()


## La tela della rete, una maglia a parte (trasparente fra i fili)
func _reti() -> void:
	for p: Array in POSTI:
		if p[1] != &"rete" or not _zone.has(p[0]):
			continue
		var m := MeshInstance3D.new()
		m.name = "Rete"
		m.mesh = O.rete(Vector3(p[2], 0, p[3]), p[5].r, Quote.altezza)
		m.material_override = load("res://materiali/comune-terra/rete.tres")
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = 60.0
		_zone[p[0]].add_child(m)


## La raccolta delle olive si fa in autunno e d'inverno, il graticcio d'estate; con la pioggia il bucato sta dentro
func _stagione() -> void:
	var s := Ambiente.stagione
	if _zone.has("raccolto"):
		_zone["raccolto"].visible = s == &"autunno" or s == &"inverno"
	if _zone.has("estate"):
		_zone["estate"].visible = s == &"estate"
	if _ombre:
		_ombre.visible_instance_count = -1 if s == &"autunno" or s == &"inverno" else _ombre_fisse
	for f in _fili:
		(f as Node3D).call(&"ritira", Ambiente.tempo == &"pioggia")


func _posa(f: RefCounted, cosa: StringName, p: Vector2, giro: float, e: Dictionary) -> void:
	var y := Quote.altezza(p.x, p.y) - 0.01
	if e.has("h"):
		y = e.h if cosa == &"graticcio" else Quote.altezza(p.x, p.y) + e.h - (0.02 if cosa == &"cesto" else 0.0)
	var t := Transform3D(Basis(Vector3.UP, giro), Vector3(p.x, y, p.y))
	match cosa:
		&"giara": V.giara(f, t, e.get("alta", 0.85), e.get("smaltata", false))
		&"vaso": O.vaso(f, t, e.get("r", 0.19))
		&"panca": O.panca_pietra(f, t, e.get("lunga", 1.5), e.get("spalliera", false))
		&"sassi": O.sassi(f, p, e.r, e.quanti, int(p.x * 10.0), Quote.altezza)
		&"sedia": O.sedia(f, t)
		&"tavolo": O.tavolo(f, t)
		&"cesto": O.cesto(f, t, e.get("r", 0.24), e.get("dentro", &""))
		&"cassetta": O.cassetta(f, t, e.get("olive", true))
		&"legnaia": O.legnaia(f, t, e.get("lunga", 1.8), e.get("file", 4))
		&"scala": O.scala(f, t, Vector3(0, 2.75, 0.84))
		&"scala_ulivo": O.scala(f, t, Vector3(0, 1.95, 0.85), 7)
		&"zappa": O.zappa(f, t)
		&"forcone": O.forcone(f, t)
		&"scopa": O.scopa(f, t)
		&"annaffiatoio": O.annaffiatoio(f, t)
		&"botte": O.botte(f, t, e.get("alta", 0.95))
		&"carretto": O.carretto(f, t)
		&"appeso": O.pendola(f, t, e.che)
		&"rete": O.olive_cadute(f, Vector3(p.x, y, p.y), e.r, Quote.altezza)
		&"graticcio": O.graticcio(f, t, e.che)


## Le ombre di contatto: una macchia morbida a terra sotto ogni cosa. Una maglia sola per tutta la masseria (due
## triangoli a macchia: non vale la pena dividerla), con quelle della raccolta in coda, così d'estate si tolgono
func _ombre_di_contatto(quali: Array) -> void:
	const Ombre := preload("res://mondo/terra/ombre.gd")
	var pose: Array = altre_ombre.duplicate()
	for stagionale in 2:
		for o: Array in quali:
			if int(o[0] == "raccolto") == stagionale:
				pose.append(Ombre.posa(o[1], o[2], o[3], o[4], o[5]))
		if stagionale == 0:
			_ombre_fisse = pose.size()
	_ombre = MultiMesh.new()
	_ombre.transform_format = MultiMesh.TRANSFORM_3D
	_ombre.mesh = Ombre.quadro()
	_ombre.instance_count = pose.size()
	for i in pose.size():
		_ombre.set_instance_transform(i, pose[i])
	var m := MultiMeshInstance3D.new()
	m.name = "Ombre"
	m.multimesh = _ombre
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## Le macchie di Ape e bici si vedono solo quando ci sono anche loro
func mostra_altre_ombre(si: bool) -> void:
	for i in altre_ombre.size():
		var posa: Transform3D = altre_ombre[i]
		_ombre.set_instance_transform(i, posa if si else Transform3D(Basis.from_scale(Vector3.ZERO), posa.origin))


## Le impronte a terra di tutto ciò che è arredo, in metri del mondo: le leggono la prova delle strade e chi rifà
## la griglia degli animali
static func impronte() -> Array[Rect2]:
	var fuori: Array[Rect2] = []
	for p: Array in POSTI:
		var cosa: StringName = p[1]
		var e: Dictionary = p[5]
		if not INGOMBRI.has(cosa) or e.has("h") or p[0] == "estate":
			continue
		var mis: Vector2 = INGOMBRI[cosa]
		if e.has("lunga"):
			mis.x = e.lunga + 0.15
		var c := absf(cos(p[4]))
		var s := absf(sin(p[4]))
		var l := Vector2(mis.x * c + mis.y * s, mis.x * s + mis.y * c)
		fuori.append(Rect2(Vector2(p[2], p[3]) - l * 0.5, l))
	return fuori
