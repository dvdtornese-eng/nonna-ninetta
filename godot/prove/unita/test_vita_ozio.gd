extends GutTest
## «Troppa roba in idle»: di giorno, quanta parte del tempo ogni animale sta lì senza fare niente. Si guarda il corpo,
## non lo stato: in un secondo, testa, coda, zampe e posto non si sono mossi abbastanza da vedersi = fermo.

const PASSO := 1.0 / 30.0
const DURATA := 420.0  ## s di giorno
## m in un secondo sotto cui il movimento non si nota (a misura d'animale)
const SOGLIA := {&"asino": 0.05, &"cane": 0.03, &"gatto": 0.02, &"gallina": 0.02, &"gallo": 0.025, &"pulcino": 0.008}
## tetto della frazione di tempo da statua, per specie (il gatto è un gatto: dorme)
const TETTO := {&"asino": 0.25, &"cane": 0.2, &"gatto": 0.35, &"gallina": 0.2, &"gallo": 0.2, &"pulcino": 0.3}
const TRATTO := {&"asino": 9.0, &"cane": 8.0, &"gatto": 14.0, &"gallina": 6.0, &"gallo": 6.0, &"pulcino": 8.0}

var animali: Node3D
var nonna: Nonna
var _ora_prima: float


func before_all() -> void:
	_ora_prima = Ambiente.ora
	Ambiente.fermo = true


func after_all() -> void:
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
	seed(11)


## i punti del corpo che si vedono muovere
func _punti(b: Bestia) -> PackedVector3Array:
	var fuori := PackedVector3Array()
	var q: Variant = b.get("corpo")
	if q:
		var c: Quadrupede = q
		for i in c.gambe.size():
			fuori.append(c.punta_zampa(i))
		for osso: String in ["testa", c._cfg.coda[-1], c._cfg.schiena[0]]:
			fuori.append(c.posizione_osso(StringName(osso)))
		# il muso: davanti all'osso della testa, così si vede anche quando la testa solo si gira o si piega
		var t: int = c._nomi[StringName(c._cfg.testa)]
		fuori.append(c.global_transform * (c._p[t] + c._delta[t] * Vector3(0, -0.2, 0.9) * c._cfg.corpo_h * 0.4))
	else:
		var p := b as Pennuto
		var sk: Skeleton3D = p._sk
		for i in [p._testa]:
			var x := sk.global_transform * sk.get_bone_global_pose(i)
			fuori.append(x.origin)
			fuori.append(x.origin + x.basis.y.normalized() * 0.06 * p.scala)
			fuori.append(x.origin + x.basis.z.normalized() * 0.06 * p.scala)
		fuori.append(p._modello.global_transform * Vector3(0, 0.2, -0.15))
		if p.zampette:
			fuori.append(p.zampette.caviglia(0))
			fuori.append(p.zampette.caviglia(1))
	fuori.append(b.global_position)
	return fuori


func test_di_giorno_si_danno_da_fare() -> void:
	var fermi := {}
	var tutti := {}
	var lungo := {}  # il tratto più lungo da statua (s)
	var ora := {}
	var prima := {}
	var mosso := {}
	for b: Bestia in animali.bestie:
		prima[b] = _punti(b)
		fermi[b] = 0
		tutti[b] = 0
		lungo[b] = 0
		ora[b] = 0
		mosso[b] = 0.0
	for k in int(DURATA / PASSO):
		# la casa si guarda da dentro metà del tempo: il gatto rosso vive lì
		animali.get_node("%Dentro").visible = true
		animali.passo(PASSO)
		# cinque sguardi al secondo: uno solo a fine secondo cadeva sempre sullo stesso punto delle clip da 1 s
		if k % 6 != 5:
			continue
		var fine := k % 30 == 29
		for b: Bestia in animali.bestie:
			var p := _punti(b)
			for i in p.size():
				mosso[b] = maxf(mosso[b], p[i].distance_to(prima[b][i]))
			if not fine:
				continue
			prima[b] = p
			tutti[b] += 1
			if mosso[b] < SOGLIA[b.specie]:
				fermi[b] += 1
				ora[b] += 1
				lungo[b] = maxi(lungo[b], ora[b])
			else:
				ora[b] = 0
			mosso[b] = 0.0
	var per_specie := {}
	for b: Bestia in animali.bestie:
		if not per_specie.has(b.specie):
			per_specie[b.specie] = [0.0, 0, 0]
		per_specie[b.specie][0] += float(fermi[b]) / tutti[b]
		per_specie[b.specie][1] += 1
		per_specie[b.specie][2] = maxi(per_specie[b.specie][2], lungo[b])
	for s: StringName in per_specie:
		var f: float = per_specie[s][0] / per_specie[s][1]
		gut.p("%s: fermo il %.0f%% del tempo, al massimo %d s di fila" % [s, f * 100.0, per_specie[s][2]])
		assert_lt(f, TETTO[s], "%s sta troppo lì senza fare niente" % s)
		assert_lt(float(per_specie[s][2]), TRATTO[s], "%s: una statua troppo a lungo" % s)
