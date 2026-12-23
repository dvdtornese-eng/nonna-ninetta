class_name Moto
extends RefCounted
## I piccoli movimenti dell'interfaccia: il tasto che si schiaccia, la pagina che entra scivolando, le carte in cascata.
## Si muove solo il disegno (offset_transform del motore): le misure non cambiano, i contenitori non rimettono a posto
## a metà corsa, il dito tocca dove toccava e a riposo non resta acceso niente. Con Preferenze.calmo() tutto sta fermo.

const PREMUTO := 0.97
const ALZATO := -2.0  ## col mouse sopra, il tasto si stacca di due punti
const TASTO := 0.12  ## secondi
const RILASCIO := 0.16
const PAGINA := 0.2
const SPINTA := 24.0  ## punti di cui scivola la pagina nuova
const CARTA := 0.18
const SALITA := 10.0  ## punti di cui sale una carta entrando
const PASSO := 0.035  ## fra una carta e l'altra
const CODA := 0.24  ## mai più tardi di così: dopo le prime arrivano insieme
const _CORSA := &"moto_corsa"
const _LUCE := &"moto_luce"


## Lo collega Pezzi.bottone a ogni tasto. Il tasto trasparente sopra una carta muove la carta intera
static func tasto(b: Button) -> void:
	b.button_down.connect(func() -> void: _posa(b, PREMUTO, 0.0, TASTO))
	b.button_up.connect(func() -> void: _posa(b, 1.0, _alzata(b, b.is_hovered()), RILASCIO))
	b.mouse_entered.connect(func() -> void: _posa(b, 1.0, _alzata(b, true), TASTO))
	b.mouse_exited.connect(func() -> void: _posa(b, 1.0, 0.0, TASTO))


## La pagina nuova compare e arriva di lato: `verso` 1 da destra, -1 da sinistra, 0 solo dissolvenza
static func scivola(pagina: Control, verso: float) -> void:
	if Preferenze.calmo() or not pagina.is_inside_tree():
		return
	_accendi(pagina, PAGINA, 0.0)
	if verso != 0.0:
		_arriva(pagina, Vector2(verso * SPINTA, 0.0), PAGINA, 0.0)


## Le carte (o le parti di una pagina) entrano una dopo l'altra, salendo appena
static func cascata(pezzi: Array) -> void:
	if Preferenze.calmo():
		return
	var i := 0
	for p: Control in pezzi:
		if p.is_inside_tree():
			var ritardo := minf(PASSO * i, CODA)
			_accendi(p, CARTA, ritardo)
			_arriva(p, Vector2(0.0, SALITA), CARTA, ritardo)
			i += 1


static func _accendi(c: Control, durata: float, ritardo: float) -> void:
	c.modulate.a = 0.0
	_nuova(c, _LUCE).tween_property(c, ^"modulate:a", 1.0, durata).set_delay(ritardo)


static func _arriva(c: Control, da: Vector2, durata: float, ritardo: float) -> void:
	c.offset_transform_enabled = true
	c.offset_transform_position = da
	var t := _nuova(c, _CORSA)
	t.tween_property(c, ^"offset_transform_position", Vector2.ZERO, durata).set_delay(ritardo) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_callback(_ferma.bind(c))


static func _alzata(b: Button, sopra: bool) -> float:
	# le schede stanno sul loro indicatore e un collegamento è solo testo: non si alzano
	if not sopra or Preferenze.tocco or b.disabled or b.theme_type_variation in [&"Scheda", &"Link"]:
		return 0.0
	return ALZATO


static func _posa(b: Button, scala: float, su: float, durata: float) -> void:
	var c: Control = b
	if b.theme_type_variation == &"SopraCarta" and b.get_parent() is Control:
		c = b.get_parent()
	if Preferenze.calmo() or not c.is_inside_tree():
		_ferma(c)
		return
	var a_posto := scala == 1.0 and su == 0.0
	if a_posto and not c.offset_transform_enabled:
		return
	c.offset_transform_enabled = true
	var t := _nuova(c, _CORSA).set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(c, ^"offset_transform_scale", Vector2(scala, scala), durata)
	t.tween_property(c, ^"offset_transform_position", Vector2(0.0, su), durata)
	if a_posto:
		t.chain().tween_callback(_ferma.bind(c))


## Un Tween al posto di quello di prima sulla stessa cosa (nato dal nodo: se il nodo se ne va, finisce con lui)
static func _nuova(c: Control, quale: StringName) -> Tween:
	if c.has_meta(quale):
		(c.get_meta(quale) as Tween).kill()
	var t := c.create_tween()
	c.set_meta(quale, t)
	return t


static func _ferma(c: Control) -> void:
	c.offset_transform_enabled = false
	c.offset_transform_position = Vector2.ZERO
	c.offset_transform_scale = Vector2.ONE
