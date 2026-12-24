extends RefCounted
## L'inquadratura ravvicinata sulle mani di chi gioca (cucina): dalla vista di adesso a quella chiesta, in un tempo
## chiesto, con partenza e arrivo morbidi.

var attive := false
var campo := 0.0  ## gradi di adesso
var _da := Transform3D.IDENTITY
var _a := Transform3D.IDENTITY
var _t := 1.0  ## s trascorsi
var _durata := 1.0
var _campo_da := 0.0
var _campo_meta := 0.0
var _nascosta := false  ## l'ha tolta la camera: si vedeva solo un pezzo di lei


func inizia(da: Transform3D, a: Transform3D, campo_da: float, campo_meta: float, durata: float) -> void:
	_da = da
	_a = a.orthonormalized()
	_campo_da = campo_da
	_campo_meta = campo_meta
	_durata = maxf(0.01, durata)
	_t = 0.0
	campo = campo_da
	attive = true


## Quasi arrivata sul lavoro (o non in cammino)
func arrivata() -> bool:
	return not attive or _t >= _durata * 0.85


## Un fotogramma: rende la trasformazione di adesso (nel mondo); il campo visivo sta in «campo»
func passo(dt: float) -> Transform3D:
	_t = minf(_durata, _t + dt)
	var u := _t / _durata
	u = u * u * u * (u * (u * 6.0 - 15.0) + 10.0)
	campo = lerpf(_campo_da, _campo_meta, u)
	return _da.interpolate_with(_a, u)


## Sulle mani lei sta di fianco al lavoro: se la testa resta fuori dall'inquadratura si vedrebbe solo un pezzo di
## braccio dentro il tavolo, e allora si toglie finché si cucina
func togli_monconi(camera: CameraNonna) -> void:
	var nonna := Gioco.nonna
	if _nascosta or not nonna.visible:
		return
	var testa := nonna.testa()
	if camera.is_position_behind(testa) or not camera.riquadro_libero().has_point(camera.unproject_position(testa)):
		nonna.visible = false
		_nascosta = true


## rimette in scena chi era stata tolta
func rimetti() -> void:
	if _nascosta and Gioco.nonna:
		Gioco.nonna.visible = true
	_nascosta = false
