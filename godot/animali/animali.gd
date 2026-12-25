extends Node3D
## Gli animali della masseria: asino, cane, gatti, galline, gallo, pulcini e le bestie in aria. Quelli all'aperto
## si spengono quando la nonna è in casa (e viceversa per il gatto del focolare).
## `tocca(pos_schermo)`: la camera chiede se sotto il dito c'è un animale; lui reagisce ed emette `Eventi.gesto`.

const GALLINE := Rect2(2.6, -3.9, 9.0, 7.6)
const RIPARO := Vector2(10.4, -3.2)  ## l'angolo accanto al portale dove passano la notte
## raggio (in punti dell'interfaccia) attorno all'animale sullo schermo che vale come tocco
const TOCCO_PUNTI := 34.0

var bestie: Array[Bestia] = []
var volanti: Node3D
## la bestia appena toccata, finché resta ferma a farsi guardare (la camera può inquadrarla); null dopo
var toccato: Bestia
var _lei := Vector3.INF

## larghezza e lunghezza della macchia d'ombra ai piedi
const MACCHIE := {&"asino": Vector2(0.75, 1.5), &"cane": Vector2(0.5, 0.85), &"gatto": Vector2(0.34, 0.5),
	&"gallina": Vector2(0.4, 0.5), &"gallo": Vector2(0.42, 0.55), &"pulcino": Vector2(0.16, 0.18)}

var _macchie: MultiMeshInstance3D
var _con_macchia: Array[Bestia] = []

@onready var _fuori: Node3D = %Fuori
@onready var _dentro: Node3D = %Dentro


func _ready() -> void:
	_dentro.position.y = Quote.INTERNI_Y
	_dentro.visible = false
	Eventi.dentro_fuori.connect(_dentro_fuori)
	Eventi.fase_cambiata.connect(_fase)
	Preferenze.cambiate.connect(_preferenze)
	Eventi.gesto.connect(_gesto_nonna)
	Bestia.nonna_ferma_da = 0.0
	Bestia.nonna_va = Vector2.ZERO
	seed(Ambiente.data.get("day", 1) * 31 + 7)
	_popola()
	randomize()
	_preferenze()
	_dentro_fuori(Gioco.nonna != null and Gioco.nonna.dentro)


func _popola() -> void:
	var leggera := Preferenze.leggera()
	var asino := Asino.new()
	_aggiungi(asino, _fuori)
	asino.prepara()
	var cane := Cane.new()
	_aggiungi(cane, _fuori)
	cane.prepara()
	# gatto nero in cima al muretto della vigna, gatto rosso davanti al focolare (coordinate della casa)
	var nero := Gatto.new()
	_aggiungi(nero, _fuori)
	nero.sopra = 1.52 - Quote.altezza(-3.9, 4.8)  # la cima delle pietre del muretto lì
	nero.position = Vector3(-3.9, 1.52, 4.8)
	nero.rotation.y = PI * 0.5
	nero._yaw = PI * 0.5
	# nero con pettorina, muso, pancia e calzini bianchi e gli occhi gialli che si vedono anche di sera: tutto nero
	# sul muretto era una macchia senza forma
	nero.prepara(Color(0.235, 0.195, 0.165), Color(0.1, 0.082, 0.07), Color(0.9, 0.87, 0.81), Color(0.93, 0.85, 0.22), 0.3)
	# passeggia sulla cima del muretto (le pietre di adesso: 1,47-1,58 m; dove si ferma 1,50-1,52, sennò ci affondava)
	nero.posti = PackedVector3Array([Vector3(-3.9, 1.52, 4.8), Vector3(-6.0, 1.51, 4.8)])
	var rosso := Gatto.new()
	rosso.nel_mondo = false
	_aggiungi(rosso, _dentro)
	# la casa non trova questo gatto (sta qui, non fra i suoi nodi): l'ombra di contatto gliela diamo noi, sennò pare sospeso
	_dentro.add_child(OmbraContatto.new(rosso, 0.3, _dentro.global_position.y))
	rosso.position = Vector3(1.75, 0.0, -1.45)
	rosso.rotation.y = -0.9
	rosso._yaw = -0.9
	rosso.prepara(Color(0.82, 0.52, 0.2), Color(0.52, 0.24, 0.06), Color(0.93, 0.85, 0.72))
	# dal suo posto al caldo, accanto al focolare, e ritorno: a destra dello sgabello (sta fra x 0,6 e 1,4: lì sotto
	# spariva) e a nord della corsia che lei fa per andare al focolare (z -0,75), dove lo trovava sempre in mezzo
	rosso.posti = PackedVector3Array([Vector3(1.75, 0.0, -1.45), Vector3(2.3, 0.0, -1.45)])

	# il raggio gonfia muri e cose: sotto i 25 cm (una casella) non gonfierebbe niente
	var recinto := Recinto.new(GALLINE, 0.26)
	var piccoli := Recinto.new(GALLINE, 0.26)
	var manti := [[Color(0.93, 0.9, 0.82), Color(0.9, 0.87, 0.78)], [Color(0.62, 0.34, 0.16), Color(0.3, 0.15, 0.08)],
		[Color(0.83, 0.68, 0.46), Color(0.55, 0.38, 0.22)], [Color(0.26, 0.19, 0.16), Color(0.08, 0.09, 0.08)]]
	var posti := [Vector2(5.0, 0.2), Vector2(7.6, 2.0), Vector2(6.2, -2.2), Vector2(8.8, -0.8)]
	var galline: Array[Pennuto] = []
	for i in (3 if leggera else 4):
		var g := Pennuto.new()
		_aggiungi(g, _fuori)
		g.recinto = recinto
		g.largo = 0.2
		g.prepara(&"gallina", Modelli.snellisci(Modelli.gallina(manti[i][0], manti[i][1]), "gallina%d" % i, 1400), 0.95 + i * 0.03)
		g.riparo = recinto.vicino(RIPARO + Vector2(-0.45 * i, 0.35 * (i % 2)))
		g.metti(posti[i].x, posti[i].y, randf() * TAU)
		g.scegli()
		galline.append(g)
	var gallo := Pennuto.new()
	_aggiungi(gallo, _fuori)
	gallo.recinto = recinto
	gallo.largo = 0.2
	gallo.prepara(&"gallo", Modelli.snellisci(Modelli.scena("gallo"), "gallo", 1800), 0.88)
	gallo.riparo = recinto.vicino(RIPARO + Vector2(0.65, -0.4))  # la coda lunga non deve spingere i pulcini
	gallo.metti(8.0, 1.0, 2.2)
	gallo.scegli()
	for i in (3 if leggera else 5):
		var madre := galline[0] if i < 3 else galline[1]
		var p := Pennuto.new()
		_aggiungi(p, _fuori)
		p.recinto = piccoli
		p.largo = 0.08
		p.chioccia = madre
		p.posto = Vector2((i % 3 - 1) * 0.2, -0.3 - 0.1 * (i % 2))
		p.prepara(&"pulcino", Modelli.snellisci(Modelli.scena("pulcino"), "pulcino", 600), 1.0)
		var dove := madre.piano() + p.posto
		p.metti(dove.x, dove.y, madre.rotation.y)
		p.scegli()
	if Ambiente.notte_k > 0.5:
		_subito_notte()
	_ombre_tonde(leggera)
	var tutte: Array = bestie.duplicate()
	for b in bestie:
		b.altri = tutte
	volanti = preload("res://animali/volanti.gd").new()
	_fuori.add_child(volanti)


## Chi apre il gioco di notte, o esce di casa a notte fatta, li trova già a dormire: le galline al riparo, il cane alla
## cuccia (se ci andava adesso passava in mezzo alle galline addormentate e le spingeva), l'asino fermo
func _subito_notte() -> void:
	for b in bestie:
		if b.fermo_per > 0.0:
			continue
		if b is Pennuto:
			_a_dormire(b)
		elif b is Cane or b is Asino:
			if b is Cane:
				b.metti(Cane.CUCCIA.x, Cane.CUCCIA.y, 0.3)
				b.velocita = 0.0
			b.scegli()
			for i in 50:
				b.anima(0.1)


## Al riparo e giù, di colpo (quando nessuno guarda); le chiocce vengono prima dei loro pulcini nell'elenco
func _a_dormire(p: Pennuto) -> void:
	var dove := p.riparo if p.chioccia == null else p.chioccia.piano() + p.posto.rotated(-p.chioccia.rotation.y) * 0.35
	# tutti col becco verso l'aia: di fianco l'uno all'altro non si toccano e nessuno deve spostarsi
	p.metti(dove.x, dove.y, 0.0 if p.chioccia == null else p.chioccia.rotation.y)
	p.velocita = 0.0  # se stava camminando muoveva ancora i passi, da ferma
	p.cambia(&"dorme", randf_range(15.0, 30.0))
	p.accovaccia()


## Le ombre vere costano un disegno in più per animale: restano ad asino, cane e gallo (in `leggera` a nessuno);
## gli altri hanno una macchia morbida ai piedi, tutte in un disegno solo
func _ombre_tonde(leggera: bool) -> void:
	for b in bestie:
		if b.nel_mondo and not (leggera or b is Gatto or (b is Pennuto and b.specie != &"gallo")):
			continue
		for m: GeometryInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if b.nel_mondo:
			_con_macchia.append(b)
	var sfuma := Gradient.new()
	sfuma.set_color(0, Color(0.07, 0.05, 0.03, 0.55))
	sfuma.set_color(1, Color(0.07, 0.05, 0.03, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = sfuma
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 32
	t.height = 32
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = t
	var piano := PlaneMesh.new()
	piano.size = Vector2.ONE
	piano.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = piano
	mm.instance_count = _con_macchia.size()
	_macchie = MultiMeshInstance3D.new()
	_macchie.multimesh = mm
	_macchie.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_macchie.custom_aabb = AABB(Vector3(-40, -2, -55), Vector3(80, 12, 100))
	_fuori.add_child(_macchie)
	_posa_macchie()


func _posa_macchie() -> void:
	for i in _con_macchia.size():
		var b := _con_macchia[i]
		var misura: Vector2 = MACCHIE[b.specie]
		var base := Basis(Vector3.UP, b.rotation.y) * Basis.from_scale(Vector3(misura.x, 1.0, misura.y))
		_macchie.multimesh.set_instance_transform(i, Transform3D(base, b.position + Vector3(0, 0.015, 0)))


func _aggiungi(b: Bestia, dove: Node3D) -> void:
	dove.add_child(b)
	bestie.append(b)


func _preferenze() -> void:
	for b in bestie:
		b.calmo = Preferenze.calmo()
		if b.calmo:
			b.fermati()


func _dentro_fuori(dentro: bool) -> void:
	_dentro.visible = dentro
	_fuori.visible = not dentro
	# mentre è in casa fuori sono tutti fermi: se intanto è scesa la notte, uscendo li trova già a dormire
	# (sennò li vedeva rientrare alle due, partendo da dove li aveva lasciati di giorno)
	if not dentro and Ambiente.notte_k > 0.5:
		_subito_notte()


func _fase(fase: StringName) -> void:
	for b in bestie:
		if b.specie == &"gallo" and fase == &"alba":
			b.cambia(&"canta", 2.5)
			Eventi.gesto.emit(&"gallo", b.global_position + Vector3.UP * 0.5)
		elif b.nel_mondo and b.fermo_per <= 0.0 and not (b is Gatto) and not (b is Pennuto and (b as Pennuto).chioccia):
			# al calare della sera vanno al riparo subito, all'alba si rimettono in piedi
			b.fermati()
			b.scegli()


func _process(delta: float) -> void:
	passo(minf(delta, 0.05))


## Un passo di simulazione (le prove lo chiamano a ritmo fisso)
func passo(dt: float) -> void:
	_osserva_nonna(dt)
	for b in bestie:
		if b.is_visible_in_tree():
			b.aggiorna(dt)
	Ingombro.separa(bestie, dt)
	if toccato and toccato.fermo_per <= 0.0:
		toccato = null
	if _macchie and _macchie.is_visible_in_tree():
		_posa_macchie()


## Come si muove la nonna e da quanto sta ferma: chi le sta davanti si toglie di lato; le galline accorrono e il gatto
## si struscia solo se si ferma
func _osserva_nonna(dt: float) -> void:
	var n := Gioco.nonna
	if n == null or not is_instance_valid(n) or dt <= 0.0:
		return
	var p := n.global_position
	var mossa := _lei == Vector3.INF or p.distance_to(_lei) > 0.15 * dt
	var va := Vector2.ZERO if _lei == Vector3.INF else Vector2(p.x - _lei.x, p.z - _lei.z) / dt
	Bestia.nonna_va = va if va.length() < 4.0 else Vector2.ZERO  # più svelta è un salto di luogo, non un passo
	Bestia.nonna_ferma_da = 0.0 if mossa else Bestia.nonna_ferma_da + dt
	_lei = p


## Quando la nonna semina (becchime, per le galline) accorrono tutte quelle a portata
func _gesto_nonna(nome: StringName, posizione: Vector3) -> void:
	if nome != &"semina" or not _fuori.visible:
		return
	for b in bestie:
		if b is Pennuto and (b as Pennuto).chioccia == null and b.piano().distance_to(Vector2(posizione.x, posizione.z)) < 9.0:
			(b as Pennuto).accorri(Vector2(posizione.x, posizione.z))


func _enter_tree() -> void:
	add_to_group(&"animali")


## Il tocco di chi gioca, in punti dell'interfaccia: true se c'era un animale
func tocca(pos_schermo: Vector2) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var meglio: Bestia = null
	var voto := 1.0
	for b in bestie:
		if not b.is_visible_in_tree():
			continue
		var v := _quanto_sopra(cam, b, pos_schermo)
		if v < voto:
			voto = v
			meglio = b
	if meglio:
		toccato = meglio  # prima della reazione: chi ascolta `Eventi.gesto` sa che è stato un tocco
		meglio.reagisci()
	return meglio != null


## Quanto il punto è sull'animale: 0 = in pieno, sotto 1 = preso. Il bersaglio è la sua sagoma sullo schermo (dalla
## coda al muso, testa compresa), non un cerchio in mezzo alla pancia: all'asino si clicca il muso
func _quanto_sopra(cam: Camera3D, b: Bestia, punto: Vector2) -> float:
	var h := b.altezza_corpo()
	var piedi := b.global_position
	var centro := piedi + Vector3.UP * h * 0.7
	if cam.is_position_behind(centro):
		return INF
	var p := cam.unproject_position(centro)
	var mezzo := cam.unproject_position(centro + cam.global_basis.x * maxf(0.15, h * 0.6))
	var voto := p.distance_to(punto) / maxf(TOCCO_PUNTI, p.distance_to(mezzo))
	var e := Ingombro.estremi(b)
	var coda := Vector3(e[0].x, piedi.y + h * 0.7, e[0].y)
	var muso := Vector3(e[1].x, piedi.y + h * 0.7, e[1].y)
	var largo_b := maxf(Ingombro.raggio(b) * 1.3, h * 0.3)
	var raggio := maxf(TOCCO_PUNTI * 0.7, p.distance_to(cam.unproject_position(centro + cam.global_basis.x * largo_b)))
	for tratto: Array in [[coda, muso], [muso, muso + Vector3.UP * h * 0.6], [centro, piedi + Vector3.UP * h * 0.2]]:
		if cam.is_position_behind(tratto[0]) or cam.is_position_behind(tratto[1]):
			continue
		var q := Geometry2D.get_closest_point_to_segment(punto, cam.unproject_position(tratto[0]), cam.unproject_position(tratto[1]))
		voto = minf(voto, q.distance_to(punto) / raggio)
	return voto
