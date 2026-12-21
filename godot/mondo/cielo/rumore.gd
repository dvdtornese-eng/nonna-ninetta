class_name RumoreCielo
extends RefCounted
## Le immagini di rumore di cielo e mare: fatte all'avvio (poche decine di millisecondi), niente file da scaricare.

static var _nubi: ImageTexture
static var _onde: ImageTexture


## Rumore frattale senza cuciture, 256×256: nuvole, Via Lattea, macchie della luna, schiuma
static func nubi() -> ImageTexture:
	if _nubi == null:
		var img := _immagine(7, 0.018, 5)
		img.generate_mipmaps()
		_nubi = ImageTexture.create_from_image(img)
	return _nubi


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
