extends GutTest
## L'aspetto della nonna senza schermo: capelli grigi, niente puntini sul viso, normali lisce (senza, con la luce
## radente tornano le «cuciture») e immagini compresse non più pesanti di quelle di prima. Se qualcuno riconverte i
## modelli e non rilancia `nonna/invecchia.py`, qui si vede.

const MODELLO := "res://modelli/nonna-ninetta.glb"
const TESSITURE := "res://modelli/tex/"
## per qualità: file dell'elenco, lato del colore, lato delle normali, peso massimo (quello delle immagini di prima)
const QUALITA := [["nonna-ninetta.json", 1024, 512, 170_000], ["nonna-ninetta-hd.json", 2048, 1024, 606_000]]


func _materiale(elenco: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://modelli/" + elenco)).materiali.Material_0


func _immagine(nome: String) -> Image:
	var img := (load(TESSITURE + nome) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	return img


func _maglia() -> Array:
	var scena := (load(MODELLO) as PackedScene).instantiate()
	var maglia := scena.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var dati := maglia.mesh.surface_get_arrays(0)
	scena.free()
	return dati


func _sul_viso(p: Vector3) -> bool:
	return p.y > 1.45 and p.y < 1.60 and p.z > 0.05 and absf(p.x) < 0.06


func test_immagini_compresse_e_non_piu_pesanti() -> void:
	for q: Array in QUALITA:
		var m := _materiale(q[0])
		var colore := load(TESSITURE + String(m.colore)) as Texture2D
		assert_eq(colore.get_width(), q[1], "colore in %s" % q[0])
		assert_true(colore.get_image().is_compressed(), "compressa per la scheda grafica: %s" % m.colore)
		assert_between(FileAccess.open(TESSITURE + String(m.colore), FileAccess.READ).get_length(), 1, q[3], "peso di %s" % m.colore)
		var normali := load(TESSITURE + String(m.normali)) as Texture2D
		assert_eq(normali.get_width(), q[2], "normali in %s" % q[0])
		assert_true(normali.get_image().is_compressed(), "compressa: %s" % m.normali)


func test_capelli_grigi() -> void:
	var dati := _maglia()
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = dati[Mesh.ARRAY_TEX_UV]
	for q: Array in QUALITA:
		var img := _immagine(_materiale(q[0]).colore)
		var chiaro := 0.0
		var colorato := 0.0
		var quanti := 0
		for i in punti.size():
			if punti[i].y < 1.64:  # la cima della testa: solo capelli
				continue
			var c := img.get_pixelv(Vector2i(uv[i] * float(img.get_width() - 1)))
			chiaro += c.get_luminance()
			colorato += c.s
			quanti += 1
		assert_gt(quanti, 100, "punti in cima alla testa")
		assert_gt(chiaro / quanti, 0.45, "capelli chiari (neri davano 0,1) in %s" % q[0])
		assert_lt(colorato / quanti, 0.2, "grigi, non tinti, in %s" % q[0])


func test_niente_puntini_bianchi_sul_viso() -> void:
	var dati := _maglia()
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = dati[Mesh.ARRAY_TEX_UV]
	var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
	var img := _immagine(_materiale("nonna-ninetta-hd.json").colore)
	var massimo := 0.0
	for t in range(0, indici.size(), 3):
		var a := indici[t]
		var b := indici[t + 1]
		var c := indici[t + 2]
		if not _sul_viso((punti[a] + punti[b] + punti[c]) / 3.0):
			continue
		# una griglia dentro il triangolo, bordi compresi: le schegge pescavano il bianco del grembiule accanto
		for i in 9:
			for j in 9 - i:
				var p := uv[a].lerp(uv[b], i / 8.0) + (uv[c] - uv[a]) * (j / 8.0)
				massimo = maxf(massimo, img.get_pixelv(Vector2i(p * float(img.get_width())).mini(img.get_width() - 1)).get_luminance())
	assert_lt(massimo, 0.8, "il punto più chiaro del viso (i puntini stavano a 0,9)")


func test_viso_senza_sfaccettature() -> void:
	var dati := _maglia()
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var normali: PackedVector3Array = dati[Mesh.ARRAY_NORMAL]
	var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
	var somma := 0.0
	var quanti := 0
	for t in range(0, indici.size(), 3):
		if not (_sul_viso(punti[indici[t]]) and _sul_viso(punti[indici[t + 1]]) and _sul_viso(punti[indici[t + 2]])):
			continue
		for k in 3:
			somma += normali[indici[t + k]].angle_to(normali[indici[t + (k + 1) % 3]])
			quanti += 1
	assert_gt(quanti, 500, "lati dei triangoli del viso")
	assert_lt(rad_to_deg(somma / quanti), 12.0, "gradi medi fra normali vicine (17 con quelle di Meshy)")
