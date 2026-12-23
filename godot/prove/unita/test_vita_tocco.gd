extends GutTest
## Chi è toccato si vede: un clic vero arriva sull'animale (anche sulla testa dell'asino, non solo in pancia) e in
## meno di 0,3 s si muove di parecchi centimetri, di giorno e di notte mentre dorme (collaudo sul Mac: «quando ci
## clicchi sopra devono fare qualche movimento perché stimolati»).

const PASSO := 1.0 / 30.0
## m in 0,3 s, al punto del corpo che si muove di più
const SCATTO := {&"asino": 0.3, &"cane": 0.2, &"gatto": 0.2, &"gallina": 0.2, &"gallo": 0.2, &"pulcino": 0.1}
## m in 0,45 s, di tutto il corpo (la media delle ossa): è quello che si vede da lontano
const CORPO := {&"asino": 0.09, &"cane": 0.14, &"gatto": 0.14, &"gallina": 0.16, &"gallo": 0.16, &"pulcino": 0.1}
const SPECIE := [&"asino", &"cane", &"gatto", &"gallina", &"gallo", &"pulcino"]

var animali: Node3D
var nonna: Nonna
var _ora_prima: float
var _finestra: Vector2i


func before_all() -> void:
	_ora_prima = Ambiente.ora
	Ambiente.fermo = true
	_finestra = get_window().size
	get_window().size = Vector2i(1280, 800)  # senza schermo la finestra è di 64 punti: ogni clic prenderebbe


func after_all() -> void:
	get_window().size = _finestra
	Ambiente.fermo = false
	Ambiente.imposta_ora(_ora_prima)


func before_each() -> void:
	Ambiente.imposta_ora(0.45)
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.set_process(false)
	nonna.position = Vector3(-50, 0, 0)
	animali = (load("res://animali/animali.tscn") as PackedScene).instantiate()
	add_child_autofree(animali)
	animali.set_process(false)
	seed(5)


func _b(specie: StringName) -> Bestia:
	return animali.bestie.filter(func(b: Bestia) -> bool: return b.specie == specie)[0]


func _passi(secondi: float) -> void:
	for i in int(secondi / PASSO):
		animali.passo(PASSO)


## testa, coda o ciuffo, e il centro del corpo, dove si vedono davvero (nel mondo, sobbalzo compreso)
func _punti(b: Bestia) -> Array[Vector3]:
	var sk: Skeleton3D = b.find_children("*", "Skeleton3D", true, false)[0]
	var out: Array[Vector3] = [sk.global_position]
	for i in sk.get_bone_count():
		out.append(sk.global_transform * sk.get_bone_global_pose(i).origin)
	return out


func _centro(a: Array[Vector3]) -> Vector3:
	var somma := Vector3.ZERO
	for p in a:
		somma += p
	return somma / a.size()


func _mosso(a: Array[Vector3], b: Array[Vector3]) -> float:
	var m := 0.0
	for i in a.size():
		m = maxf(m, a[i].distance_to(b[i]))
	return m


func _reagiscono(quando: String) -> void:
	var cam := Camera3D.new()
	add_child_autofree(cam)
	cam.current = true
	for specie: StringName in SPECIE:
		var b := _b(specie)
		cam.position = b.global_position + Vector3(3.0, 1.4, 2.0)
		var prima := _punti(b)
		b.reagisci()
		var subito := 0.0
		var poi := 0.0
		var corpo := 0.0
		for i in int(0.9 / PASSO):
			animali.passo(PASSO)
			var ora := _punti(b)
			var m := _mosso(prima, ora)
			if i < int(0.45 / PASSO):
				corpo = maxf(corpo, _centro(prima).distance_to(_centro(ora)))
			poi = maxf(poi, m)
			if i < int(0.3 / PASSO):
				subito = maxf(subito, m)
		gut.p("%s %s: %.0f cm in 0,3 s, %.0f cm in 0,9 s; il corpo %.0f cm" % [specie, quando, subito * 100.0, poi * 100.0, corpo * 100.0])
		assert_gt(corpo, CORPO[specie], "%s %s: si vede anche da lontano" % [specie, quando])
		assert_gt(subito, SCATTO[specie], "%s %s: si muove subito" % [specie, quando])
		_passi(Bestia.DURATA_TOCCO)


func test_di_giorno_scattano() -> void:
	_passi(3.0)
	_reagiscono("di giorno")


func test_di_notte_si_svegliano() -> void:
	Ambiente.imposta_ora(0.95)
	for b: Bestia in animali.bestie:
		b.scegli()
	_passi(30.0)
	_reagiscono("di notte")


## il clic sulla testa, sulla groppa e sulla pancia prende; accanto no
func test_il_bersaglio_e_la_sagoma() -> void:
	_passi(1.0)
	var cam := Camera3D.new()
	add_child_autofree(cam)
	cam.current = true
	for specie: StringName in SPECIE:
		var b := _b(specie)
		var h := b.altezza_corpo()
		var lungo := Ingombro.estremi(b)
		var fianco := Vector3(cos(b.rotation.y), 0.0, -sin(b.rotation.y))
		var centro := b.global_position + Vector3.UP * h * 0.7
		cam.fov = 44.0
		cam.look_at_from_position(centro + fianco * 3.5 + Vector3.UP * 0.8, centro)
		var testa := Vector3(lungo[1].x, b.global_position.y + h * 1.25, lungo[1].y)
		var groppa := Vector3(lungo[0].x, b.global_position.y + h * 0.75, lungo[0].y)
		# il telefono: la stessa vista, ma stretta e alta
		for misura: Vector2i in [Vector2i(1280, 800), Vector2i(390, 844)]:
			get_window().size = misura
			for nome: Array in [["testa", testa], ["groppa", groppa], ["pancia", centro]]:
				animali.toccato = null
				animali.tocca(cam.unproject_position(nome[1]))
				assert_eq(animali.toccato, b, "%s: preso sulla %s a %d" % [specie, nome[0], misura.x])
			assert_false(animali.tocca(cam.unproject_position(centro) + Vector2(0, -330)), "%s: più in su no" % specie)
		get_window().size = Vector2i(1280, 800)


## la strada intera: il clic del mouse va alla camera, che lo passa agli animali (nel gioco vero lo si prova col
## regista: animali/strumenti/prova_tocco.tscn)
func test_il_clic_vero_del_mouse_arriva() -> void:
	nonna.position = Vector3(5.0, 0.0, 31.5)
	var cam := (load("res://camera/camera.tscn") as PackedScene).instantiate() as Camera3D
	add_child_autofree(cam)
	cam.current = true
	await wait_process_frames(2)
	for specie: StringName in [&"asino", &"cane"]:
		var b := _b(specie)
		var centro := b.global_position + Vector3.UP * b.altezza_corpo() * 0.7
		cam.fissa(true, centro + Vector3(3.0, 1.2, 1.5), centro, 40.0)
		await wait_process_frames(2)
		animali.toccato = null
		var p := cam.unproject_position(centro)
		for giu: bool in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = giu
			e.position = p
			e.global_position = p
			cam._unhandled_input(e)
		await wait_process_frames(1)
		assert_eq(animali.toccato, b, "%s: il clic vero arriva" % specie)
