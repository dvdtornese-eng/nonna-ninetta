class_name Andatura
extends RefCounted
## Il passo di chi ha le zampe (quadrupedi e pennuti): ogni piede resta piantato nel mondo finché non tocca a lui,
## poi vola fin dove il corpo lo vorrà. Si regola sulla velocità di ogni «casa» del piede e non su quella del corpo:
## così vale anche girando sul posto, frenando o quando qualcuno spinge la bestia.

const DI_CORSA := 1.4  ## m/s delle zampe: da qui in su è una corsa

## {fine: Vector3 (la casa del piede nello spazio del corpo; y = altezza della punta), fase: 0..1,
##  pianta, da, prima: Vector3, vel: Vector3, in_volo, preso: bool, s, volo: float}
var piedi: Array[Dictionary] = []
var quota := func(x: float, z: float) -> float: return Quote.altezza(x, z)
var passo_lungo := 0.8  ## m percorsi in un ciclo
var alza := 0.1
var appoggio := 0.68  ## frazione del ciclo in cui il piede resta piantato
var durata_min := 0.45  ## s per ciclo, di corsa
var durata_max := 1.4  ## s per ciclo, pianissimo
var fase := 0.0
var durata := 1.0
var pronta := false  ## false dopo uno spostamento improvviso: i piedi si rimettono giù dove si è


func aggiungi(fine: Vector3, f: float, piede: Dictionary = {}) -> Dictionary:
	piede.merge({"fine": fine, "fase": f, "pianta": Vector3.ZERO, "da": Vector3.ZERO, "prima": Vector3.ZERO,
		"vel": Vector3.ZERO, "in_volo": false, "urgente": false, "preso": false, "s": 0.0, "volo": 0.3}, true)
	piedi.append(piede)
	return piede


## Dove il corpo vorrebbe il piede adesso, a terra
func casa(p: Dictionary, xf: Transform3D) -> Vector3:
	var fine: Vector3 = p.fine
	var w := xf * Vector3(fine.x, 0.0, fine.z)
	w.y = quota.call(w.x, w.z)
	return w


func pianta(xf: Transform3D) -> void:
	for p in piedi:
		var c := casa(p, xf)
		p.pianta = c
		p.prima = c
		p.vel = Vector3.ZERO
		p.in_volo = false
		p.preso = false
	pronta = true


func in_volo() -> int:
	var n := 0
	for p in piedi:
		if p.in_volo:
			n += 1
	return n


func avanza(dt: float, xf: Transform3D) -> void:
	if not pronta:
		pianta(xf)
	if dt <= 0.0:
		return
	var veloce := 0.0
	var fuori := false
	var liscio := 1.0 - exp(-14.0 * dt)
	for p in piedi:
		var c := casa(p, xf)
		var v: Vector3 = (c - (p.prima as Vector3)) / dt
		v.y = 0.0
		p.vel = (p.vel as Vector3).lerp(v.limit_length(3.0), liscio)
		p.prima = c
		veloce = maxf(veloce, (p.vel as Vector3).length())
		if _piano(p.pianta, c) > passo_lungo * 0.14:
			fuori = true
	var muove := veloce > 0.03
	var aria := in_volo()
	# chi ha quattro zampe, di corsa, può averle tutte in aria: con due al massimo, scattando da fermo, quella che non
	# era di turno restava piantata indietro di mezzo metro
	var insieme := piedi.size() if veloce > DI_CORSA and piedi.size() > 2 else maxi(1, piedi.size() / 2)
	if muove or fuori or aria > 0:
		durata = clampf(passo_lungo / maxf(veloce, 0.001), durata_min, durata_max)
		fase = fposmod(fase + dt / durata, 1.0)
	# le zampe tirate che aspettano: hanno la precedenza su quelle di turno, o girando svelto restavano in aria tre
	# zampe e la quarta, al limite, strisciava per terra
	var attesa := 0
	for p in piedi:
		if not p.in_volo and p.urgente:
			attesa += 1
	for p in piedi:
		var f := fposmod(fase + float(p.fase), 1.0)
		if f < appoggio:
			p.preso = false
		var c: Vector3 = p.prima
		if not p.in_volo:
			var d := _piano(p.pianta, c)
			var suo_turno: bool = f >= appoggio and not p.preso and (muove or d > passo_lungo * 0.1) \
				and (attesa == 0 or p.urgente or aria + attesa < maxi(1, piedi.size() - 1))
			# rimasto troppo indietro (curva stretta, spinta) o zampa tirata: si alza subito
			# (partendo da fermo con due zampe già in aria, la terza aspettava fino a 29 cm dietro al cane: a mezzo passo va)
			var urgente: bool = (d > passo_lungo * 0.4 and aria < insieme) \
				or ((p.urgente or d > passo_lungo * 0.5) and aria < maxi(1, piedi.size() - 1))
			if suo_turno or urgente:
				p.in_volo = true
				p.urgente = false
				p.preso = true
				p.da = p.pianta
				p.s = 0.0
				p.volo = durata * (1.0 - appoggio)
				if urgente and not suo_turno:
					p.volo = minf(p.volo, 0.16)
				aria += 1
		if p.in_volo:
			p.s = minf(1.0, float(p.s) + dt / maxf(float(p.volo), 0.02))
			var s: float = p.s
			# dove sarà la casa quando atterra, più mezzo appoggio in avanti
			var avanti: Vector3 = (p.vel as Vector3) * (float(p.volo) * (1.0 - s) + (durata * appoggio * 0.5 if muove else 0.0))
			var meta := c + avanti.limit_length(passo_lungo * 0.42)
			meta.y = quota.call(meta.x, meta.z)
			var qui := (p.da as Vector3).lerp(meta, s * s * (3.0 - 2.0 * s))
			qui.y += sin(PI * s) * alza * (1.0 if muove else 0.5)
			p.pianta = qui
			if s >= 1.0:
				p.in_volo = false
				p.pianta = meta


static func _piano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
