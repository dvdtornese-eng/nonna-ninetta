class_name Atlante
extends RefCounted
## Una sola immagine per tutto ciò che nell'interfaccia è piatto: icone, angoli tondi, bordi, ombre e tinta unita.
## Il motore mette insieme in una chiamata di disegno i rettangoli di una stessa immagine: riquadri e icone di fila
## costano così una chiamata sola, invece di una per riquadro e una per icona.
## Si riempie man mano (solo ciò che serve) e si rimanda alla scheda grafica a fine fotogramma.

const LATO := Vector2i(1024, 768)
const PASSO := 16  ## le celle cominciano a multipli di questo: le mipmap non pescano da quella accanto
const PUNTI_ICONA := 20.0  ## le icone si tengono grandi quanto si vedono (20 punti): più nitide, meno posto
const PUNTI_LUOGO := 26.0  ## quelle dei luoghi si vedono più grandi
const NITIDEZZA := 1.3  ## contrasto sull'orlo delle icone ristrette
const RAGGIO_DISCO := 64.0  ## pixel dell'angolo tondo, ristretto poi al raggio che serve
## Tratto dritto oltre l'angolo: da lì si stirano lati e centro. Lungo abbastanza perché le mipmap non arrivino al
## vuoto: di più per il disco, che si vede anche molto ristretto
const CODA_DISCO := 32
const CODA := 12
const DENSITA_ORLO := 2.0  ## pixel dell'immagine per punto
const DENSITA_OMBRA := 1.0  ## l'ombra è sfumata: ingrandita non si vede
const DENSITA_CODA_FUMETTO := 2.0

static var _immagine: Image
static var _tessuto: ImageTexture
static var _celle := {}  ## chiave → Vector3i: angolo in alto a sinistra e lunghezza della coda
static var _icone := {}
static var _penna := Vector2i.ZERO  ## si riempie a ripiani
static var _ripiano := 0  ## altezza del ripiano in corso
static var _da_mandare := false


## Per le prove: si ricomincia da capo (ciò che è già disegnato va ridisegnato)
static func azzera() -> void:
	_immagine = null
	_tessuto = null
	_celle.clear()
	_icone.clear()
	_penna = Vector2i.ZERO
	_ripiano = 0


static func tessuto() -> Texture2D:
	if _tessuto == null:
		_immagine = Image.create(LATO.x, LATO.y, false, Image.FORMAT_RGBA8)
		_immagine.fill(Color(1, 1, 1, 0))  # bianco trasparente: le mipmap non scuriscono gli orli
		var copia := _immagine.duplicate() as Image
		copia.generate_mipmaps()
		_tessuto = ImageTexture.create_from_image(copia)
	return _tessuto


## L'icona di res://ui/icone/<nome>.svg come pezzo dell'atlante (null se non c'è). A immagine piena resta da sé
static func icona(nome: StringName) -> Texture2D:
	if _icone.has(nome):
		return _icone[nome]
	var percorso := "res://ui/icone/%s.svg" % nome
	if not ResourceLoader.exists(percorso):
		return null
	var sorgente := load(percorso) as Texture2D
	var img := sorgente.get_image()
	var punti := PUNTI_LUOGO if String(nome).begins_with("luogo-") else PUNTI_ICONA
	# l'autoload si cerca per nome: genera_tema.gd si lancia con -s, dove il nome «Preferenze» non compila
	var preferenze := (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"Preferenze")
	var lato := clampi(roundi(punti * (float(preferenze.get(&"densita")) if preferenze else 1.0)), 20, 78)
	var dove := Vector2i(-1, -1)
	if img:
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(lato, lato, Image.INTERPOLATE_LANCZOS)
		img = _netta(img)
		dove = _posto(Vector2i(lato, lato))
	if dove.x < 0:
		_icone[nome] = sorgente
		return sorgente
	tessuto()
	_immagine.blit_rect(img, Rect2i(0, 0, lato, lato), dove)
	_sporca()
	var a := AtlasTexture.new()
	a.atlas = _tessuto
	a.region = Rect2(dove, Vector2(lato, lato))
	_icone[nome] = a
	return a


## Ristretti, i tratti bianchi sbiadiscono: un filo di contrasto sull'orlo li rende netti come prima
static func _netta(img: Image) -> Image:
	var dati := img.get_data()
	for i in range(3, dati.size(), 4):
		dati[i] = clampi(int((dati[i] - 108) * NITIDEZZA) + 128, 0, 255)
	return Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, dati)


# --- disegno: tutto con rettangoli dello stesso tessuto

## Un rettangolo di tinta unita (al posto di draw_rect, che userebbe un'altra immagine)
static func rettangolo(ci: RID, r: Rect2, colore: Color) -> void:
	var disco := _disco()
	_pezzo(ci, r, Rect2(Vector2(disco.x, disco.y) + Vector2.ONE * (RAGGIO_DISCO + disco.z / 2.0 - 2.0), Vector2(4, 4)), colore)


## Un riquadro pieno con gli angoli tondi
static func pieno(ci: RID, r: Rect2, raggio: float, colore: Color) -> void:
	var t := minf(raggio, minf(r.size.x, r.size.y) / 2.0)
	if t < 0.5:
		rettangolo(ci, r, colore)
		return
	_nove(ci, r, t, _disco(), RAGGIO_DISCO, colore, true)


## Un cerchio pieno (la pallina dell'interruttore, il punto del fregio)
static func cerchio(ci: RID, centro: Vector2, raggio: float, colore: Color) -> void:
	pieno(ci, Rect2(centro - Vector2.ONE * raggio, Vector2.ONE * raggio * 2.0), raggio, colore)


## Il solo orlo di un riquadro tondo, spesso «spessore» punti verso dentro
static func orlo(ci: RID, r: Rect2, raggio: float, spessore: float, colore: Color) -> void:
	var t := minf(raggio, minf(r.size.x, r.size.y) / 2.0)
	t = maxf(t, spessore)
	var rp := roundf(t)
	var chiave := "o%d-%d" % [int(rp), int(roundf(spessore))]
	var lato := ceili(rp * DENSITA_ORLO)
	if not _celle.has(chiave):
		_fai(chiave, lato, rp * DENSITA_ORLO, func(d: float) -> float:
			return clampf(0.5 - d, 0.0, 1.0) - clampf(0.5 - (d + spessore * DENSITA_ORLO), 0.0, 1.0))
	if _celle.has(chiave):
		_nove(ci, r, t, _celle[chiave], lato, colore, false)


## L'ombra di un riquadro: piena dentro, svanisce in «sporge» punti (come quella di StyleBoxFlat)
static func ombra(ci: RID, r: Rect2, raggio: float, sporge: float, colore: Color) -> void:
	var rp := roundf(minf(raggio, minf(r.size.x, r.size.y) / 2.0))
	var sp := roundf(sporge)
	var chiave := "s%d-%d" % [int(rp), int(sp)]
	var fuori := (rp + sp) * DENSITA_OMBRA
	var lato := ceili(fuori)
	if not _celle.has(chiave):
		_fai(chiave, lato, fuori, func(d: float) -> float:
			return clampf(1.0 - (d + sp * DENSITA_OMBRA) / (sp * DENSITA_OMBRA), 0.0, 1.0))
	if _celle.has(chiave):
		var g := r.grow(sporge)
		_nove(ci, g, minf(rp + sp, minf(g.size.x, g.size.y) / 2.0), _celle[chiave], lato, colore, true)


## La sfumatura dall'alto (trasparente) al basso: «medio» è quanto è opaca a «dove» (0…1) dell'altezza
static func sfuma(ci: RID, r: Rect2, colore: Color, dove: float = 0.55, medio: float = 0.75) -> void:
	const ALTA := 64
	const LARGA := 8
	if not _celle.has("sfuma"):
		var p := _posto(Vector2i(LARGA, ALTA))
		if p.x < 0:
			return
		tessuto()
		for y in ALTA:
			var u := y / float(ALTA - 1)
			var a := medio * u / dove if u < dove else lerpf(medio, 1.0, (u - dove) / (1.0 - dove))
			_immagine.fill_rect(Rect2i(p.x, p.y + y, LARGA, 1), Color(1, 1, 1, a))
		_celle["sfuma"] = Vector3i(p.x, p.y, 0)
		_sporca()
	var o: Vector3i = _celle["sfuma"]
	_pezzo(ci, r, Rect2(o.x + 2, o.y + 0.5, LARGA - 4, ALTA - 1), colore)


## La coda del fumetto, larga 22 e alta 11 punti, con l'orlo sui due lati; «cima» è il mezzo del lato in alto
static func punta(ci: RID, cima: Vector2, colore: Color, bordo: Color) -> void:
	const LARGA := 24.0  # con un punto di margine per parte
	const ALTA := 13.0
	var misura := Vector2i(int(LARGA * DENSITA_CODA_FUMETTO), int(ALTA * DENSITA_CODA_FUMETTO))
	if not _celle.has("punta0"):
		for k in 2:  # 0 il fondo, 1 l'orlo
			var p := _posto(misura)
			if p.x < 0:
				return
			tessuto()
			for y in misura.y:
				for x in misura.x:
					var q := Vector2(x + 0.5, y + 0.5) / DENSITA_CODA_FUMETTO - Vector2(LARGA / 2.0, 0.0)
					var fuori := (absf(q.x) + q.y - 11.0) / sqrt(2.0)  # distanza dal lato obliquo
					var a := clampf(0.5 - fuori * DENSITA_CODA_FUMETTO, 0.0, 1.0)
					if k == 1:
						a = clampf(1.0 - absf(fuori) * DENSITA_CODA_FUMETTO + 0.5, 0.0, 1.0) * float(q.y < 11.5)
					_immagine.set_pixel(p.x + x, p.y + y, Color(1, 1, 1, a))
			_celle["punta%d" % k] = Vector3i(p.x, p.y, 0)
		_sporca()
	var r := Rect2(cima - Vector2(LARGA / 2.0, 0.0), Vector2(LARGA, ALTA))
	var fondo: Vector3i = _celle["punta0"]
	var orlo_coda: Vector3i = _celle["punta1"]
	_pezzo(ci, r, Rect2(Vector2(fondo.x, fondo.y), Vector2(misura)), colore)
	_pezzo(ci, r, Rect2(Vector2(orlo_coda.x, orlo_coda.y), Vector2(misura)), bordo)


static func _disco() -> Vector3i:
	if not _celle.has("disco"):
		_fai("disco", int(RAGGIO_DISCO), RAGGIO_DISCO, func(d: float) -> float: return clampf(0.5 - d, 0.0, 1.0), CODA_DISCO)
	return _celle.get("disco", Vector3i.ZERO)


## Una cella: un quarto di forma (l'angolo in alto a sinistra) più la coda dritta. «alfa» riceve la distanza
## in pixel dal bordo del riquadro tondo di raggio «raggio» (negativa dentro)
static func _fai(chiave: String, lato: int, raggio: float, alfa: Callable, coda: int = CODA) -> void:
	var n := lato + coda
	var p := _posto(Vector2i(n, n))
	if p.x < 0:
		push_warning("Atlante pieno: " + chiave)
		return
	var dati := PackedByteArray()
	dati.resize(n * n * 4)
	dati.fill(255)
	for y in n:
		for x in n:
			var q := Vector2(raggio - x - 0.5, raggio - y - 0.5)
			var d := q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - raggio
			dati[(y * n + x) * 4 + 3] = int(roundf(float(alfa.call(d)) * 255.0))
	tessuto()
	_immagine.blit_rect(Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, dati), Rect2i(0, 0, n, n), p)
	_celle[chiave] = Vector3i(p.x, p.y, coda)
	_sporca()


## Nove pezzi da un quarto di forma: angoli specchiati, lati stirati dalla coda, centro pieno
static func _nove(ci: RID, r: Rect2, t: float, o: Vector3i, lato: float, colore: Color, centro: bool) -> void:
	var c := Vector2(o.x, o.y)
	var mezzo := o.z / 2.0 - 2.0  # si pesca in mezzo al tratto dritto
	var angolo := Rect2(c, Vector2(lato, lato))
	var x0 := r.position.x
	var y0 := r.position.y
	var x1 := r.end.x - t
	var y1 := r.end.y - t
	var w := r.size.x - t * 2.0
	var h := r.size.y - t * 2.0
	# una larghezza negativa specchia il pezzo, che resta dove dice la posizione
	_pezzo(ci, Rect2(x0, y0, t, t), angolo, colore)
	_pezzo(ci, Rect2(x1, y0, -t, t), angolo, colore)
	_pezzo(ci, Rect2(x0, y1, t, -t), angolo, colore)
	_pezzo(ci, Rect2(x1, y1, -t, -t), angolo, colore)
	var sopra := Rect2(c.x + lato + mezzo, c.y, 4, lato)
	var fianco := Rect2(c.x, c.y + lato + mezzo, lato, 4)
	if w > 0.01:
		_pezzo(ci, Rect2(x0 + t, y0, w, t), sopra, colore)
		_pezzo(ci, Rect2(x0 + t, y1, w, -t), sopra, colore)
	if h > 0.01:
		_pezzo(ci, Rect2(x0, y0 + t, t, h), fianco, colore)
		_pezzo(ci, Rect2(x1, y0 + t, -t, h), fianco, colore)
	if centro and w > 0.01 and h > 0.01:
		rettangolo(ci, Rect2(x0 + t, y0 + t, w, h), colore)


static func _pezzo(ci: RID, r: Rect2, da: Rect2, colore: Color) -> void:
	RenderingServer.canvas_item_add_texture_rect_region(ci, r, tessuto().get_rid(), da, colore)


## Un posto libero (−1, −1 se l'atlante è pieno)
static func _posto(misura: Vector2i) -> Vector2i:
	var passo := Vector2i(snappedi(misura.x + PASSO - 1 + 8, PASSO), snappedi(misura.y + PASSO - 1 + 8, PASSO))
	if _penna.x + passo.x > LATO.x:
		_penna = Vector2i(0, _penna.y + _ripiano)
		_ripiano = 0
	if _penna.y + passo.y > LATO.y:
		return Vector2i(-1, -1)
	var p := _penna
	_penna.x += passo.x
	_ripiano = maxi(_ripiano, passo.y)
	return p


static func _sporca() -> void:
	if not _da_mandare:
		_da_mandare = true
		_manda.call_deferred()


## Le celle nuove vanno alla scheda grafica tutte insieme, prima che il fotogramma si disegni
static func _manda() -> void:
	_da_mandare = false
	if _immagine == null:
		return
	var copia := _immagine.duplicate() as Image
	copia.generate_mipmaps()
	_tessuto.update(copia)
