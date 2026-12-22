extends RefCounted
## Che cosa c'è sotto i piedi nella masseria, letto dalle stesse immagini dello shader del suolo (reparto terra):
## la miscela (R terra rossa, G prato, B chianche; il resto è sterrato) e il canale B della mappa (sentieri battuti).

const MISCELA := "res://modelli/tex/suolo-miscela.webp"
const MAPPA := "res://materiali/terreno/mappa.png"
const MAPPA_R := Rect2(-45.75, -64.5, 99.5, 101.0) ## m: la pianta coperta da mappa.png

var _miscela := _immagine(MISCELA)
var _mappa := _immagine(MAPPA)


static func _immagine(percorso: String) -> Image:
	if not ResourceLoader.exists(percorso):
		return null
	var img := (load(percorso) as Texture2D).get_image()
	if img and img.is_compressed():
		img.decompress()
	return img


static func _leggi(img: Image, r: Rect2, x: float, z: float) -> Color:
	var u := clampf((x - r.position.x) / r.size.x, 0.0, 0.999)
	var v := clampf((z - r.position.y) / r.size.y, 0.0, 0.999)
	return img.get_pixel(int(u * img.get_width()), int(v * img.get_height()))


## (quanto è prato, quanto è terra o sterrato, quanto è duro: chianche o sentiero). Senza immagini: tutto prato.
func in_punto(x: float, z: float) -> Vector3:
	if _miscela == null:
		return Vector3(1, 0, 0)
	var m := _leggi(_miscela, Quote.PLASTICO, x, z)
	var sentiero := _leggi(_mappa, MAPPA_R, x, z).b if _mappa else 0.0
	var duro := maxf(m.b, sentiero)
	# lo sterrato pieno (i vialetti disegnati) conta come duro a metà
	var sterrato := clampf(1.0 - m.r - m.g - m.b, 0.0, 1.0)
	return Vector3(m.g, m.r + sterrato * 0.5, maxf(duro, sterrato - 0.45))
