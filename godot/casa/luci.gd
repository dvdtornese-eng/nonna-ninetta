class_name LuciCasa
extends Node3D
## Le luci di casa (al massimo quattro accese insieme) e l'ambiente, secondo l'ora e il tempo.
## Cucina: fuoco, lampada, porta. Sala: lampada e finestra. Cantina: lampada e finestrella.
## Una stanza che non si vede ha le sue luci spente.

var fuoco: OmniLight3D
var porta: OmniLight3D
var lampade: Dictionary = {}  ## stanza -> OmniLight3D
var finestre: Dictionary = {}  ## stanza -> OmniLight3D
var ambiente: Environment
var viso: OmniLight3D  ## un chiarore davanti al volto della nonna, la sera
const SOLO_LEI := 1 << 9  ## lo strato di disegno delle maglie della nonna, per il chiarore che è solo suo
const SOTTO_TERRA := -100.0  ## la casa sta molto sotto il mondo: chi è lì sotto è dentro
const RIEMPIE_VISO := 0.4  ## quanto in più dà il chiarore sul viso, in casa di sera
const TUTTI := 0xFFFFF
var _vestita: Node3D  ## la nonna che ha già quello strato
var aria := Color(0.4, 0.3, 0.22)  ## la luce diffusa, per gli shader
var giorno_col := Color.WHITE  ## la luce che entra da porta e finestre
var giorno_forza := 1.0


## Niente ombre dalle lampade: in WebGL2 ogni ombra di un punto luce ridisegna la stanza sei volte
## (380 mila triangoli misurati, contro i 95 mila del tetto): il contatto a terra è cotto nelle tessiture.
func _init(env: Environment) -> void:
	name = "Luci"
	ambiente = env
	fuoco = _luce(Vector3(0.05, 0.85, -1.95), Color(1.0, 0.5, 0.18), 5.5, 1.4)
	porta = _luce(Vector3(-0.4, 1.9, 2.15), Color.WHITE, 6.5, 1.2)
	lampade[StanzeCasa.CUCINA] = _luce(Vector3(0.0, 2.45, 0.35), Color(1.0, 0.76, 0.5), 6.5, 1.1)
	lampade[StanzeCasa.SALA] = _luce(Vector3(6.7, 2.35, -0.3), Color(1.0, 0.72, 0.42), 6.0, 1.1)
	lampade[StanzeCasa.CANTINA] = _luce(Vector3(-6.3, 2.3, 0.0), Color(1.0, 0.76, 0.56), 5.5, 1.0)
	finestre[StanzeCasa.SALA] = _luce(Vector3(6.7, 1.8, 2.1), Color.WHITE, 5.5, 1.2)
	finestre[StanzeCasa.CANTINA] = _luce(Vector3(-6.3, 1.9, 2.1), Color.WHITE, 4.5, 1.2)
	viso = _luce(Vector3.ZERO, Color(1.0, 0.82, 0.62), 1.7, 1.0)
	viso.light_specular = 0.1
	viso.visible = false


func _luce(dove: Vector3, colore: Color, raggio: float, calo: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = dove
	l.light_color = colore
	l.omni_range = raggio
	l.omni_attenuation = calo
	l.light_specular = 0.35
	add_child(l)
	return l


## Il chiarore segue la nonna: poco davanti e sopra il viso, forte solo quando le lampade sono accese
func viso_su(nonna: Node3D) -> void:
	_fuoco_addosso(nonna)
	viso.visible = nonna != null
	if nonna == null:
		return
	var dove := nonna.global_position + nonna.global_basis.z.normalized() * 0.7 + Vector3(0.0, 1.75, 0.0)
	# al focolare di notte lei volta le spalle a chi guarda: il chiarore passa dalla parte della camera e si fa più
	# chiaro, così il vestito e la pelle tengono i loro colori invece di diventare bruni
	var accanto := Ambiente.lampade_k * (1.0 - _lontana(nonna))
	var cam := nonna.get_viewport().get_camera_3d() if nonna.is_inside_tree() else null
	# di sera il chiarore passa dalla parte di chi guarda, ad altezza del viso: in casa la lampada in alto scavava
	# mezzo viso e le orbite, fuori il lato verso la camera restava al solo blu della notte e lei pareva un fantasma
	var riempie := Ambiente.lampade_k
	var dentro := 1.0 if nonna.global_position.y < SOTTO_TERRA else 0.0
	if cam != null and maxf(accanto, riempie) > 0.0:
		var verso := cam.global_position - nonna.global_position
		verso.y = 0.0
		dove = dove.lerp(nonna.global_position + verso.normalized() * 0.85 + Vector3(0.0, 1.6, 0.0), accanto)
		dove = dove.lerp(nonna.global_position + verso.normalized() * 0.9 + Vector3(0.0, 1.45, 0.0), riempie * (1.0 - accanto))
	viso.global_position = dove
	viso.light_color = Color(1.0, 0.82, 0.62).lerp(Color(0.96, 0.87, 0.8), maxf(accanto, riempie * dentro * 0.6))
	viso.light_energy = 0.1 + Ambiente.lampade_k * 0.65 + accanto * 0.15 + riempie * dentro * RIEMPIE_VISO
	viso.omni_range = 1.7 + maxf(accanto, riempie) * 0.5
	# di sera il chiarore vale solo per lei: sennò sbiancava lo stipite, il tavolo e il muro
	if maxf(accanto, riempie) > 0.01:
		if nonna != _vestita:
			_vestita = nonna
			for m: VisualInstance3D in nonna.find_children("*", "MeshInstance3D", true, false):
				m.layers |= SOLO_LEI
		viso.light_cull_mask = SOLO_LEI
	else:
		viso.light_cull_mask = TUTTI


## Quanto è lontana dal fuoco: 0 ai fornelli, 1 dal passo e mezzo in su
func _lontana(nonna: Node3D) -> float:
	if nonna == null:
		return 1.0
	return smoothstep(0.7, 1.7, fuoco.global_position.distance_to(nonna.global_position + Vector3.UP * 0.9))


## Al focolare il grembiule sta a mezzo metro dal fuoco e usciva bianco pieno. Più lei è vicina, più la luce si
## ritira nel camino e cala meno con la distanza: addosso arriva un quarto. Calando meno andrebbe anche più lontano
## (di notte tutta la cucina diventava arancione): perciò insieme si accorcia il raggio.
func _fuoco_addosso(nonna: Node3D) -> void:
	var k := _lontana(nonna)
	fuoco.omni_attenuation = lerpf(0.4, 1.4, k)
	fuoco.omni_range = lerpf(minf(3.0, fuoco.omni_range), fuoco.omni_range, k)
	fuoco.light_energy *= lerpf(0.5, 1.0, k)
	fuoco.position.z = lerpf(-2.15, fuoco.position.z, k)


## Il colore del sole secondo la stagione: freddo d'inverno, fresco in primavera, dorato d'estate, ramato d'autunno
static func tinta_stagione(stagione: StringName) -> Color:
	match stagione:
		&"inverno":
			return Color(0.9, 0.95, 1.06)
		&"primavera":
			return Color(0.99, 1.02, 0.97)
		&"autunno":
			return Color(1.09, 0.96, 0.84)
		_:
			return Color(1.07, 1.01, 0.9)


## Quanta luce del cielo passa: tutta col sereno, meno con le nuvole, ancora meno con la pioggia
static func limpido(tempo: StringName) -> float:
	return 0.45 if tempo == &"pioggia" else (0.7 if tempo == &"nuvoloso" else 1.0)


## Quanto è forte la luce diffusa: piena di giorno, poco più di un terzo a lampade accese, sennò la notte in casa
## era uguale al giorno. Il buio resta caldo e le chiazze le fanno fuoco, lampade e la luna sulla porta.
static func forza_diffusa(g: float, lk: float) -> float:
	return lerpf(0.78, 0.6, g) * lerpf(1.0, 0.33, lk)


## La luce diffusa: chiara di giorno, la sera appena calda (l'arancio è del fuoco e delle lampade); la notte resta
## leggibile (mai pareti nere).
## Il grigio delle nuvole vale solo quanto c'è giorno `g`: sennò la notte di pioggia la casa diventava buia pesta.
static func diffusa(g: float, cr: float, coperto: float) -> Color:
	var c := Color(0.37, 0.31, 0.3).lerp(Color(0.63, 0.62, 0.6), g).lerp(Color(0.58, 0.35, 0.23), cr * 0.6)
	return c.lerp(Color(0.5, 0.52, 0.56), (1.0 - coperto) * g)


## `tremolio` è la fiamma (circa 0,8…1,15), `intensita` quanto è acceso il focolare (0…1)
func aggiorna(tremolio: float, intensita: float, visibili: Array[StringName]) -> void:
	var g := Ambiente.giorno_k
	var cr := Ambiente.crepuscolo_k
	var coperto := limpido(Ambiente.tempo)
	var lk := Ambiente.lampade_k
	# fuori: azzurro profondo di notte, oro al tramonto, bianco caldo di giorno
	# di giorno dalle aperture entra il cielo, azzurro: fa contrasto col fuoco e la lampada
	giorno_col = Color(0.34, 0.56, 0.95).lerp(Color(0.8, 0.88, 1.0) * tinta_stagione(Ambiente.stagione), g).lerp(Color(1.0, 0.55, 0.26), cr * 0.75)
	giorno_forza = lerpf(0.16, 1.0, g) * coperto + cr * 0.25 * coperto
	var cucina := visibili.has(StanzeCasa.CUCINA)
	fuoco.visible = cucina and intensita > 0.01
	# la sera il focolare comanda attorno a sé, non tutta la stanza: raggio più corto e fiamma meno rossa,
	# così il fondo della cucina resta in penombra e non si tinge d'arancio
	fuoco.light_energy = 1.5 * (1.0 - 0.45 * g + lk * 0.45) * tremolio * intensita
	fuoco.omni_range = lerpf(lerpf(5.5, 4.0, g), 4.4, lk)  # di giorno l'arancio resta attorno al camino
	fuoco.light_color = Color(1.0, 0.5, 0.18).lerp(Color(1.0, 0.6, 0.32), lk)
	fuoco.position = Vector3(0.05 + sin(Ambiente.secondi * 9.0) * 0.015, 0.85 + (tremolio - 1.0) * 0.08, -1.95 + 0.25 * lk)
	porta.visible = cucina
	porta.light_color = giorno_col
	porta.light_energy = lerpf(lerpf(2.6, 1.8, g) * giorno_forza, 0.95 * coperto, lk * (1.0 - cr))  # di notte la luna, azzurra
	porta.omni_range = lerpf(6.5, 4.2, lk * (1.0 - cr))  # che resti presso la porta: mescolata al caldo faceva viola
	for stanza: StringName in lampade:
		var l: OmniLight3D = lampade[stanza]
		l.visible = visibili.has(stanza)
		var base := 0.42 - 0.15 * g + lk * 0.65 + (1.0 - coperto) * 0.3 * g
		l.light_energy = base * (0.96 + 0.04 * tremolio) * (2.3 if stanza == StanzeCasa.CANTINA else 1.0)
		# accese, fanno una chiazza: raggio più corto e calo più ripido, gli angoli restano in penombra
		l.omni_range = lerpf(6.5, 5.4, lk)
		l.omni_attenuation = lerpf(1.1, 1.6, lk)
	# la sala ha una finestra sola e il lato lontano restava buio: di giorno la lampada di mezzo fa da luce riflessa,
	# chiara come il cielo
	var sala: OmniLight3D = lampade[StanzeCasa.SALA]
	sala.light_energy += 0.55 * g * coperto
	sala.light_color = Color(1.0, 0.72, 0.42).lerp(Color(0.94, 0.93, 0.9), g)
	# in cucina di sera l'arancio lo fa già il fuoco: la lampada è più chiara
	lampade[StanzeCasa.CUCINA].light_color = Color(1.0, 0.76, 0.5).lerp(Color(0.95, 0.93, 0.88), g).lerp(Color(1.0, 0.83, 0.66), lk)
	for stanza: StringName in finestre:
		var l: OmniLight3D = finestre[stanza]
		l.visible = visibili.has(stanza)
		l.light_color = giorno_col
		l.light_energy = lerpf(2.2, 1.1, g) * giorno_forza
	var forza := forza_diffusa(g, lk)
	ambiente.ambient_light_color = diffusa(g, cr, coperto)
	ambiente.ambient_light_energy = forza
	# gli shader (rimbalzo e riflessi) si abbassano insieme alla luce diffusa
	aria = ambiente.ambient_light_color * (forza / lerpf(0.78, 0.6, g))
	ambiente.tonemap_exposure = lerpf(1.12, 1.08, g)
