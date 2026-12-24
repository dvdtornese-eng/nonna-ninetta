extends GutTest
## L'aspetto della nonna senza schermo: è il modello di Davide (capelli scuri, immagini di Meshy) e le immagini sono
## compresse per la scheda grafica, non più pesanti di quelle del gioco.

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


## È il modello di Davide: capelli scuri e le immagini di Meshy, non ritoccate (23/12/2026). Di riempito c'è solo il nero
## fra un pezzo e l'altro (nonna/riempi_pelle.py)
func test_e_il_modello_di_davide() -> void:
	assert_string_starts_with(String(_materiale("nonna-ninetta.json").colore), "Image_0-", "l'immagine del suo GLB")
	assert_string_starts_with(String(_materiale("nonna-ninetta-hd.json").colore), "colore_2048-", "l'immagine del suo GLB")
	var dati := _maglia()
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = dati[Mesh.ARRAY_TEX_UV]
	for q: Array in QUALITA:
		var img := _immagine(_materiale(q[0]).colore)
		var chiaro := 0.0
		var quanti := 0
		for i in punti.size():
			if punti[i].y < 1.64:  # la cima della testa: solo capelli
				continue
			chiaro += img.get_pixelv(Vector2i(uv[i] * float(img.get_width() - 1))).get_luminance()
			quanti += 1
		assert_gt(quanti, 100, "punti in cima alla testa")
		assert_lt(chiaro / quanti, 0.3, "capelli scuri in %s" % q[0])


## Nelle copie piccole il nero di fondo entrava nella pelle e faceva righe sul viso (collaudo iPhone, 24/12).
## Dopo converti.mjs si rilancia nonna/riempi_pelle.py
func test_niente_nero_fra_i_pezzi() -> void:
	for q: Array in QUALITA:
		var img := _immagine(_materiale(q[0]).colore)
		img.resize(256, 256, Image.INTERPOLATE_NEAREST)
		var neri := 0
		for y in 256:
			for x in 256:
				var c := img.get_pixel(x, y)
				if maxf(c.r, maxf(c.g, c.b)) < 8.0 / 255.0:
					neri += 1
		assert_lt(neri / 65536.0, 0.03, "nero di fondo in %s" % q[0])
