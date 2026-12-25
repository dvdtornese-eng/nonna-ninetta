extends RefCounted
## Il saluto quando la si tocca (mondo.js saluta()). Sceglie da sé: camminando o senza gesto alza il braccio dalla parte
## di chi gioca (SalutoD/S, sopra le gambe che continuano); nel gesto di un luogo a mani libere lascia il lavoro, si
## volta e saluta con tutto il corpo (SalutoT); con le mani occupate saluta col capo da sopra la spalla (Cenno).
## Non saluta sempre allo stesso modo: a turno (o come suggerisce la frase) ride, si spaventa o fa «vieni».

const Percorso := preload("res://nonna/percorso.gd")

const PESO := 0.97
const VOLTA_PASSI := 50.0 * PI / 180.0
## a turno; «» è la mano alzata, che resta la più frequente
const REAZIONI: Array[StringName] = [&"", &"Ride", &"", &"Vieni", &"", &"Spavento"]
## i saluti di tutto il corpo (lascia il lavoro e si volta)
const INTERI: Array[StringName] = [&"SalutoT", &"RideT", &"SpaventoT", &"VieniT", &"FestaT"]

## {nome, t, dur, tutto, base (voce della pila fermata), h0, giri [{da, dur, ang}], fasi [{clip, da, a}]}
var in_corso: Dictionary = {}
var _volta := 0


## Quale reazione adesso: se la frase ne chiede una quella, se no a turno
func reazione(frase: String) -> StringName:
	if frase.contains("spaventare"):
		return &"Spavento"
	if frase.begins_with("Mena") or frase.contains("Vieni"):
		return &"Vieni"
	var r := REAZIONI[_volta % REAZIONI.size()]
	_volta += 1
	return r


func attivo() -> bool:
	return not in_corso.is_empty()


func liscio(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


func comincia(anim: RefCounted, piano: Percorso, nome: StringName, base: Dictionary) -> void:
	in_corso = {"nome": nome, "t": 0.0, "dur": anim.durata(nome) - 0.04, "tutto": INTERI.has(nome), "base": base, "giri": [],
		"fasi": [{"clip": nome, "da": 0.0, "a": anim.durata(nome)}], "h0": 0.0}


## Il saluto intero si volta verso chi gioca e poi torna al lavoro, senza ruotare sui piedi fermi: di poco gira mentre
## la clip fa i suoi passettini; di molto, giro a passi, saluto, giro per tornare. Rende fino a quando guardare.
func prepara_volta(anim: RefCounted, piano: Percorso, h0: float, verso: float, faccia: float) -> float:
	var s := in_corso
	var a := Percorso.avvolgi(verso - h0)
	var dS: float = s.dur
	s.h0 = h0
	if absf(a) >= VOLTA_PASSI:
		var g1 := piano.gira(a, true)
		var g2 := piano.gira(Percorso.avvolgi(faccia - h0 - g1.ang), true)
		if g1.clip != &"" and g2.clip != &"":
			var t1: float = g1.dur
			var t2 := t1 + dS
			s.dur = t2 + float(g2.dur)
			s.giri = [{"da": 0.0, "dur": g1.dur, "ang": g1.ang}, {"da": t2, "dur": g2.dur, "ang": g2.ang}]
			s.fasi = [{"clip": g1.clip, "da": 0.0, "a": t1}, {"clip": s.nome, "da": t1, "a": t2}, {"clip": g2.clip, "da": t2, "a": s.dur}]
			return t2
	s.giri = [{"da": 0.04, "dur": 0.6, "ang": a}, {"da": dS - 0.75, "dur": 0.6, "ang": Percorso.avvolgi(faccia - h0 - a)}]
	return dS - 0.75


func direzione() -> float:
	var h: float = in_corso.h0
	for r: Dictionary in in_corso.giri:
		h += float(r.ang) * Percorso.profilo_giro((float(in_corso.t) - float(r.da)) / float(r.dur))
	return h


## Si volta un momento verso chi guarda, senza salutare: ci si gira, sta, torna (chi cucina di spalle)
func volta(anim: RefCounted, piano: Percorso, base: Dictionary, secondi: float, h0: float, verso: float, faccia: float) -> float:
	in_corso = {"nome": &"Idle", "t": 0.0, "dur": secondi, "tutto": true, "base": base, "giri": [],
		"fasi": [{"clip": &"Idle", "da": 0.0, "a": secondi}], "h0": 0.0}
	return prepara_volta(anim, piano, h0, verso, faccia)


## Voltata senza salutare: torna subito al lavoro, girandosi (tagliare la sosta, non il giro: sennò scatta)
func rientra() -> void:
	if not attivo() or in_corso.nome != &"Idle":
		return
	var giri: Array = in_corso.giri
	var taglio := float(giri[1].da) - maxf(float(in_corso.t), float(giri[0].da) + float(giri[0].dur))
	if taglio <= 0.0:
		return
	giri[1].da -= taglio
	in_corso.dur -= taglio
	var fasi: Array = in_corso.fasi
	if fasi.size() == 1:
		fasi[0].a -= taglio
	else:
		fasi[1].a -= taglio
		fasi[2].da -= taglio
		fasi[2].a -= taglio


func interrompi() -> void:
	if attivo() and in_corso.nome == &"Idle":
		rientra()
		return
	if attivo() and in_corso.tutto:
		in_corso.t = maxf(in_corso.t, float(in_corso.dur) - 0.45)
	if attivo() and not in_corso.base.is_empty():
		in_corso.base.vel = 1.0
		in_corso.base = {}


## Aggiorna gli strati del miscelatore: il peso sale e scende morbido; intanto il gesto del luogo si ferma (gli oggetti
## restano dove sono) e poi riprende
func avanza(dt: float, anim: RefCounted) -> void:
	anim.strati.clear()
	if not attivo():
		return
	var s := in_corso
	s.t += dt
	var w: float = PESO * minf(liscio(s.t / (0.45 if s.tutto else 0.3)), liscio((float(s.dur) - float(s.t)) / 0.45))
	var n: int = s.fasi.size()
	var scelta := {}
	for i in n:
		var f: Dictionary = s.fasi[i]
		var q: float = minf(liscio((float(s.t) - float(f.da) + 0.15) / 0.3) if i else 1.0, liscio((float(f.a) - float(s.t) + 0.15) / 0.3) if i < n - 1 else 1.0)
		if not scelta.has(f.clip) or q > scelta[f.clip].q:
			scelta[f.clip] = {"q": q, "t": clampf(float(s.t) - float(f.da), 0.0, anim.durata(f.clip))}
	for c: StringName in scelta:
		if scelta[c].q > 0.0:
			anim.strati.append({"nome": c, "t": scelta[c].t, "peso": w * float(scelta[c].q), "alto": not s.tutto})
	if not s.base.is_empty():
		s.base.vel = 1.0 - minf(liscio(s.t / 0.3), liscio((float(s.dur) - float(s.t)) / 0.3))
	if s.t >= s.dur:
		if not s.base.is_empty():
			s.base.vel = 1.0
		in_corso = {}
		anim.strati.clear()
