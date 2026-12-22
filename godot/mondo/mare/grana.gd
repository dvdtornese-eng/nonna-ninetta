class_name GranaMare
extends RefCounted
## L'immagine di rumori del mare, fatta all'avvio (niente file da scaricare): tre rumori morbidi nei canali R, G, B
## (macchie del fondale, schiuma, scogli) e in A una rete di celle, nera sui bordi (luce sul fondo, merletto di schiuma).

const LATO := 256

static var _tex: ImageTexture


static func tessitura() -> ImageTexture:
	if _tex != null:
		return _tex
	var canali: Array[PackedByteArray] = [_morbido(11, 0.018), _morbido(23, 0.022), _morbido(47, 0.022), _celle()]
	var byte := PackedByteArray()
	byte.resize(LATO * LATO * 4)
	for c in 4:
		var da := canali[c]
		for i in LATO * LATO:
			byte[i * 4 + c] = da[i]
	var img := Image.create_from_data(LATO, LATO, false, Image.FORMAT_RGBA8, byte)
	img.generate_mipmaps()
	_tex = ImageTexture.create_from_image(img)
	return _tex


static func _morbido(seme: int, frequenza: float) -> PackedByteArray:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed = seme
	n.frequency = frequenza
	n.fractal_octaves = 4
	return n.get_seamless_image(LATO, LATO).get_data()


static func _celle() -> PackedByteArray:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.seed = 5
	n.frequency = 0.034
	n.fractal_type = FastNoiseLite.FRACTAL_NONE
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	n.domain_warp_enabled = true
	n.domain_warp_amplitude = 9.0
	n.domain_warp_frequency = 0.03
	return n.get_seamless_image(LATO, LATO).get_data()
