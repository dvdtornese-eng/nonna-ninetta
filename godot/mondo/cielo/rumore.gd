class_name RumoreCielo
extends RefCounted
## Le immagini di rumore di cielo e mare: fatte all'avvio (poche decine di millisecondi), niente file da scaricare.

static var _nubi: ImageTexture
static var _onde: ImageTexture
static var _cumuli: ImageTexture


## Rumore frattale senza cuciture, 256×256: Via Lattea, macchie della luna, veli di pioggia, schiuma del mare
static func nubi() -> ImageTexture:
	if _nubi == null:
		var img := _immagine(7, 0.018, 5)
		img.generate_mipmaps()
		_nubi = ImageTexture.create_from_image(img)
	return _nubi


## Le nuvole, tre immagini in una (256×256 RGB senza cuciture): R forme larghe, G gobbe tonde a cavolfiore
## (rumore a celle rovesciato), B trama fine che sfrangia gli orli
static func cumuli() -> ImageTexture:
	if _cumuli == null:
		var larghe := _immagine(11, 0.016, 4).get_data()
		var gobbe := _celle(23, 0.04).get_data()
		var fini := _immagine(41, 0.055, 3).get_data()
		var tutto := PackedByteArray()
		tutto.resize(larghe.size() * 3)
		for i in larghe.size():
			tutto[i * 3] = larghe[i]
			tutto[i * 3 + 1] = gobbe[i]
			tutto[i * 3 + 2] = fini[i]
		var img := Image.create_from_data(256, 256, false, Image.FORMAT_RGB8, tutto)
		img.generate_mipmaps()
		_cumuli = ImageTexture.create_from_image(img)
	return _cumuli


## La stessa cosa come mappa delle normali, per le increspature dell'acqua
static func onde() -> ImageTexture:
	if _onde == null:
		var img := _immagine(31, 0.03, 4)
		img.convert(Image.FORMAT_RF)
		img.convert(Image.FORMAT_RGBA8)
		img.bump_map_to_normal_map(6.0)
		img.generate_mipmaps(true)
		_onde = ImageTexture.create_from_image(img)
	return _onde


static func _immagine(seme: int, frequenza: float, ottave: int) -> Image:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed = seme
	n.frequency = frequenza
	n.fractal_octaves = ottave
	return n.get_seamless_image(256, 256)


static func _celle(seme: int, frequenza: float) -> Image:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.seed = seme
	n.frequency = frequenza
	n.fractal_octaves = 3
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	# rovesciato: chiaro nel cuore della cella, così vengono gobbe e non buchi
	return n.get_seamless_image(256, 256, true)
