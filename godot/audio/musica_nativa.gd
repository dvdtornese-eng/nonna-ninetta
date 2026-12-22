extends Node
## La musica fuori dal browser (prove e computer): due lettori di Godot che si passano il brano in dissolvenza.

signal finito()

var _lettori: Array[AudioStreamPlayer] = []
var _attivo := 0
var _giro := 0
var _volumi: Array[Tween] = [null, null]


func _ready() -> void:
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = &"Musica"  # acceso e volume li fa il bus
		add_child(p)
		p.finished.connect(func() -> void:
			if i == _attivo:
				finito.emit())
		_lettori.append(p)


func suona(indirizzo: String, ripeti: bool, dissolvi: float, _volume: float) -> void:
	_giro += 1
	var giro := _giro
	var http := HTTPRequest.new()
	http.accept_gzip = false
	add_child(http)
	var dati := PackedByteArray()
	if http.request(indirizzo) == OK:
		var r: Array = await http.request_completed
		if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200:
			dati = r[3]
	http.queue_free()
	if giro != _giro or dati.is_empty():
		return
	var brano := AudioStreamMP3.new()
	brano.data = dati
	brano.loop = ripeti
	_sfuma(_attivo, -60.0, dissolvi, true)
	_attivo = 1 - _attivo
	_lettori[_attivo].stream = brano
	_lettori[_attivo].volume_db = -40.0
	_lettori[_attivo].play()
	_sfuma(_attivo, 0.0, dissolvi, false)


func ripeti(si: bool) -> void:
	var brano := _lettori[_attivo].stream as AudioStreamMP3
	if brano:
		brano.loop = si


func ferma(dissolvi: float) -> void:
	_giro += 1
	_sfuma(_attivo, -60.0, dissolvi, true)


func volume(_v: float) -> void:
	pass


func pausa(si: bool) -> void:
	for p in _lettori:
		p.stream_paused = si


func _sfuma(i: int, db: float, secondi: float, poi_ferma: bool) -> void:
	if _volumi[i]:
		_volumi[i].kill()
	_volumi[i] = create_tween()
	_volumi[i].tween_property(_lettori[i], "volume_db", db, secondi)
	if poi_ferma:
		_volumi[i].tween_callback(_lettori[i].stop)
