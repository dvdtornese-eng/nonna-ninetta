extends GutTest
## Il viso senza schermo: battiti, sguardo, bocca, espressioni e le immagini cotte che lo shader si aspetta.

const Viso := preload("res://nonna/viso.gd")
const Mappa := preload("res://nonna/mappa_viso.gd")
const DT := 1.0 / 60.0

var viso: RefCounted


func before_each() -> void:
	seed(11)
	viso = Viso.new()


func _nonna() -> Nonna:
	Gioco.in_cucina = false
	var n := (load("res://nonna/nonna.tscn") as PackedScene).instantiate() as Nonna
	add_child_autofree(n)
	n.set_process(false)
	n.giro(false)
	return n


func _avanti(n: Nonna, secondi: float) -> void:
	for i in int(secondi / DT):
		n.passo_mondo(DT)


func test_batte_le_palpebre_fino_in_fondo() -> void:
	var battiti := 0
	var massimo := 0.0
	var aperti := true
	for i in int(30.0 / DT):
		viso.avanza(DT, 0.0, false)
		massimo = maxf(massimo, viso.palpebre)
		if aperti and viso.palpebre > 0.5:
			battiti += 1
		aperti = viso.palpebre <= 0.5
	assert_between(battiti, 5, 20, "battiti in 30 s")
	assert_gt(massimo, 0.95, "le palpebre si chiudono")


func test_gli_occhi_vanno_dalla_parte_giusta_e_non_escono() -> void:
	assert_gt(Viso.verso_occhi(Vector3(0.5, 0.0, 1.0)).x, 0.002, "alla sua sinistra (+X)")
	assert_lt(Viso.verso_occhi(Vector3(-0.5, 0.0, 1.0)).x, -0.002, "alla sua destra")
	assert_lt(Viso.verso_occhi(Vector3(0.0, -0.5, 1.0)).y, -0.0005, "in basso")
	assert_eq(Viso.verso_occhi(Vector3(0.2, 0.0, -1.0)), Vector2.ZERO, "alle spalle restano dritti")
	var largo := Viso.verso_occhi(Vector3(1.0, 0.8, 0.6))
	assert_true(absf(largo.x) <= Viso.IRIDE_MAX.x and absf(largo.y) <= Viso.IRIDE_MAX.y, "dentro le palpebre")


## in su l'iride sale poco, il resto lo fa la testa: di più restava il bianco sotto (collaudo, giro 19)
func test_in_su_non_rivolta_gli_occhi() -> void:
	for alza: float in [0.05, 0.1, 0.15, 0.2, 0.25, 0.3]:
		assert_lte(Viso.verso_occhi(Vector3(0.0, tan(alza), 1.0)).y, Viso.IRIDE_SU + 0.00001, "a %.2f rad" % alza)


func test_a_testa_china_non_guarda_da_sotto_in_su() -> void:
	assert_gt(Viso.verso_occhi(Vector3(0.0, 0.15, 1.0)).y, 0.0005, "poco più su: li alza")
	assert_lt(Viso.verso_occhi(Vector3(0.0, 0.6, 1.0)).y, 0.0, "molto più su (testa china): restano sul lavoro")
	assert_eq(Viso.quanto_china(Vector3(0.0, 0.1, 1.0)), 0.0)
	assert_eq(Viso.quanto_china(Vector3(0.0, 0.8, 1.0)), 1.0)
	viso.umore(&"sorriso")
	viso._china_meta = 1.0
	for i in 120:
		viso.avanza(DT, 0.0, false)
	assert_lt(viso.sorriso, 0.05, "e niente ghigno")


func test_gli_occhi_seguono_chi_gioca_sulla_nonna_vera() -> void:
	var n := _nonna()
	var sk: Skeleton3D = n._scheletro
	var testa := n.testa()
	var faccia := Basis(Vector3.UP, n.direzione())
	var mira := {}
	for lato: float in [1.0, -1.0]:
		n.viso.segui(sk, n._testa, testa + faccia * Vector3(0.5 * lato, 0.05, 1.0))
		mira[lato] = n.viso._mira.x
	assert_gt(mira[1.0] - mira[-1.0], 0.003, "da un lato all'altro l'iride si sposta di più di 3 mm (%s)" % [mira])


func test_la_bocca_cambia_forma_con_le_sillabe() -> void:
	var forme := {}
	var aperta := 0.0
	for i in int(6.0 / DT):
		var t := i * DT
		viso.avanza(DT, 0.8 if fmod(t, 0.3) < 0.18 else 0.05, false)
		aperta = maxf(aperta, viso.bocca)
		if viso.bocca > 0.3:
			forme[roundi(viso.forma * 2.0)] = true
	assert_gt(aperta, 0.7)
	assert_gt(forme.size(), 2, "tonda, aperta e stirata: %s" % [forme.keys()])
	for i in 60:
		viso.avanza(DT, 0.0, false)
	assert_eq(viso.bocca, 0.0, "finita la voce si chiude")


func test_movimento_ridotto_fermo() -> void:
	viso._mira = Vector2(0.004, 0.0)
	for i in 120:
		viso.avanza(DT, 0.8, true)
	assert_eq(viso.bocca, 0.0)
	assert_eq(viso.occhi, Vector2.ZERO)


func test_espressioni_arrivano_e_passano() -> void:
	viso.umore(&"sorriso")
	viso.espressione(&"sorpresa", 0.5)
	for i in 24:
		viso.avanza(DT, 0.0, false)
	assert_gt(viso.stupore, 0.5, "toccata spalanca gli occhi")
	assert_gt(viso.sopracciglia, 0.7)
	for i in 120:
		viso.avanza(DT, 0.0, false)
	assert_lt(viso.stupore, 0.05)
	assert_gt(viso.sorriso, 0.9, "poi resta il sorriso di fondo")


func test_la_faccia_segue_quello_che_fa() -> void:
	var n := _nonna()
	n.salta(&"pozzo", &"water")
	_avanti(n, 2.0)
	assert_eq(n.viso.espressione_corrente(), &"concentrata", "al pozzo lavora")
	n.salta(&"belvedere", &"wait")
	_avanti(n, 2.0)
	assert_eq(n.viso.espressione_corrente(), &"", "al belvedere non aggrotta la fronte")
	n.tocco()
	_avanti(n, 0.2)
	assert_eq(n.viso.espressione_corrente(), &"sorpresa")
	_avanti(n, 1.0)
	assert_true(n.viso.espressione_corrente() in [&"sorriso", &"cordiale"], "poi sorride: %s" % n.viso.espressione_corrente())


func test_immagini_cotte_coprono_occhi_e_bocca() -> void:
	var codice := FileAccess.get_file_as_string("res://nonna/viso.gdshader")
	assert_string_contains(codice, "ORIGINE = vec2(%.2f, %.3f)" % [Mappa.ORIGINE.x, Mappa.ORIGINE.y])
	assert_string_contains(codice, "AMPIEZZA = vec2(%.2f, %.2f)" % [Mappa.AMPIEZZA.x, Mappa.AMPIEZZA.y])
	var img := (load(Viso.MAPPA) as Texture2D).get_image()
	var mete := {"occhio sinistro": Vector2(-0.0348, 1.5704), "occhio destro": Vector2(0.0320, 1.5703), "bocca": Vector2(-0.0005, 1.497)}
	var vicino := {}
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.b < 0.99:
				continue
			var p := Mappa.ORIGINE + Vector2(c.r, c.g) * Mappa.AMPIEZZA
			for nome: String in mete:
				vicino[nome] = minf(vicino.get(nome, 1.0), p.distance_to(mete[nome]))
	for nome: String in mete:
		assert_lt(vicino.get(nome, 1.0), 0.0015, "%s: sull'immagine c'è il suo punto" % nome)
	var fronte := (load(Viso.FRONTE) as Texture2D).get_image()
	assert_eq(fronte.get_size(), Mappa.FRONTE)
