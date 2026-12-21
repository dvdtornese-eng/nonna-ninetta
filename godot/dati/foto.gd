class_name FotoRicette
extends Node
## Le foto dei piatti: scaricate solo quando servono, al massimo tre insieme, le ultime usate restano in memoria.

const INSIEME := 3
const TETTO_MINI := 48  ## miniature 400 px: ~0,4 MB l'una, quindi ~20 MB al massimo
const TETTO_GRANDI := 3
const LARGHEZZA_MAX := 960  ## px: oltre si rimpicciolisce (la memoria video ha un tetto)

var rete: RicettarioRete
var _cache: Dictionary = {}  ## chiave → ImageTexture, in ordine d'uso
var _attese: Dictionary = {}  ## chiave → [richiamate]
var _coda: Array = []  ## [chiave, url]
var _in_corso := 0


## `fatto(texture)` arriva subito se è in memoria, altrimenti quando è pronta; con null se non c'è
func chiedi(id: int, mini: bool, fatto: Callable) -> void:
	var chiave := "%d%s" % [id, "m" if mini else ""]
	if _cache.has(chiave):
		var t: Variant = _cache[chiave]
		_cache.erase(chiave)
		_cache[chiave] = t
		fatto.call(t)
		return
	if _attese.has(chiave):
		_attese[chiave].append(fatto)
		return
	_attese[chiave] = [fatto]
	_coda.append([chiave, Rete.gioco("ricettario.php?azione=media&id=%d%s" % [id, "&m=1" if mini else ""])])
	_avanti()


func _avanti() -> void:
	while _in_corso < INSIEME and not _coda.is_empty():
		var voce: Array = _coda.pop_back()  # l'ultima chiesta è quella che si sta guardando
		# chi aspettava è sparito (si è scorsa la lista): non si scarica
		if not _attese[voce[0]].any(func(c: Callable) -> bool: return c.is_valid()):
			_attese.erase(voce[0])
			continue
		_in_corso += 1
		_prendi(voce[0], voce[1])


func _prendi(chiave: String, url: String) -> void:
	var byte := await rete.scarica(url)
	var t := texture(byte)
	_in_corso -= 1
	if t != null:
		_cache[chiave] = t
		_sfoltisci(chiave.ends_with("m"))
	for c: Callable in _attese.get(chiave, []):
		if c.is_valid():
			c.call(t)
	_attese.erase(chiave)
	_avanti()


func _sfoltisci(mini: bool) -> void:
	var dello_stesso := _cache.keys().filter(func(k: String) -> bool: return k.ends_with("m") == mini)
	for i in dello_stesso.size() - (TETTO_MINI if mini else TETTO_GRANDI):
		_cache.erase(dello_stesso[i])


## JPEG, PNG o WebP riconosciuti dai primi byte; null se non è un'immagine
static func texture(byte: PackedByteArray) -> ImageTexture:
	if byte.size() < 12:
		return null
	var img := Image.new()
	var esito := ERR_FILE_UNRECOGNIZED
	if byte[0] == 0xFF and byte[1] == 0xD8:
		esito = img.load_jpg_from_buffer(byte)
	elif byte[0] == 0x89 and byte[1] == 0x50:
		esito = img.load_png_from_buffer(byte)
	elif byte.slice(8, 12).get_string_from_ascii() == "WEBP":
		esito = img.load_webp_from_buffer(byte)
	if esito != OK:
		return null
	if img.get_width() > LARGHEZZA_MAX:
		@warning_ignore("integer_division")
		img.resize(LARGHEZZA_MAX, img.get_height() * LARGHEZZA_MAX / img.get_width(), Image.INTERPOLATE_BILINEAR)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## La foto da mostrare: quelle vere vincono sulle illustrazioni (licenza «Illustrazione…»), poi la principale
static func scelta(r: Dictionary) -> Dictionary:
	var foto: Array = (r.get("media", []) as Array).filter(func(m: Dictionary) -> bool: return m.get("tipo") == "foto")
	var principale: Variant = r.get("immagine_id")
	var vere := foto.filter(func(m: Dictionary) -> bool: return not illustrazione(m))
	for gruppo: Array in [vere, foto]:
		if gruppo.is_empty():
			continue
		for m: Dictionary in gruppo:
			if principale != null and int(m.id) == int(float(principale)):
				return m
		return gruppo[0]
	return {}


static func illustrazione(m: Dictionary) -> bool:
	return str(m.get("licenza", "")).to_lower().begins_with("illustrazione")
