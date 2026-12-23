extends RefCounted
## Il vasellame dell'aia: la giara smaltata, il fiasco impagliato e i bicchieri. Si usa come `oggetti.gd` («t»: origine ai
## piedi dell'oggetto, misure in metri).

const F := preload("res://mondo/terra/forme.gd")

const COCCIO := Color(0.70, 0.52, 0.39)  ## spento: quello carico, al sole caldo, veniva rosso da giocattolo
const COCCIO_CHIARO := Color(0.79, 0.63, 0.48)
const SMALTO := Color(0.30, 0.43, 0.29)  ## il verde delle giare smaltate a metà
const VETRO := Color(0.20, 0.38, 0.20)
const SUGHERO := Color(0.74, 0.58, 0.38)
const PAGLIA := Color(0.80, 0.66, 0.36)  ## la stessa di `oggetti.gd`


## La giara dell'olio: pancia larga, collo stretto e, a volte, lo smalto verde colato sulla metà di sopra
static func giara(f: F, t: Transform3D, alta := 0.85, smaltata := false, lati := 20) -> void:
	f.nuovo()
	var k := alta / 0.87
	var p := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.19, 0.0), Vector2(0.232, 0.04), Vector2(0.275, 0.1), Vector2(0.315, 0.18),
		Vector2(0.348, 0.26), Vector2(0.366, 0.34), Vector2(0.372, 0.42), Vector2(0.366, 0.49), Vector2(0.347, 0.565), Vector2(0.315, 0.635),
		Vector2(0.273, 0.695), Vector2(0.23, 0.74), Vector2(0.188, 0.77), Vector2(0.155, 0.797), Vector2(0.163, 0.825), Vector2(0.2, 0.845),
		Vector2(0.197, 0.868), Vector2(0.135, 0.87), Vector2(0.12, 0.8)])
	if f.grana < 1.0:  # in leggera un punto sì e uno no sulla pancia, e meno spicchi: si vedono da lontano
		lati = 15
		for i: int in [13, 11, 9, 7, 5, 3]:
			p.remove_at(i)
	var tinte := PackedColorArray()
	for i in p.size():
		p[i] *= k
		tinte.append(COCCIO.darkened(0.55) if i == p.size() - 1 else (COCCIO_CHIARO if p[i].y > 0.82 * k else COCCIO))
	f.tornio(t, p, lati, COCCIO, F.COCCIO, tinte)
	if smaltata:
		_smalto(f, t, p, lati, k)


## Lo smalto: una pelle lucida appena sopra il coccio, dall'orlo giù fino a metà pancia, a lingue tutte diverse.
## Ha gli stessi spicchi e le stesse righe del coccio sotto, così non lo buca; sotto il filo della colata le righe
## si raccolgono sul filo.
static func _smalto(f: F, t: Transform3D, profilo: PackedVector2Array, lati: int, k: float) -> void:
	if f.grana < 1.0:
		lati = maxi(6, roundi(lati * f.grana))  # come il tornio
	@warning_ignore("integer_division")
	lati = lati * 3 / 2  # qualche spicchio in più del coccio: le lingue vengono tonde
	var righe := PackedFloat32Array()
	for v in profilo.slice(0, profilo.size() - 2):  # senza l'interno dell'orlo
		if v.y > 0.36 * k:
			righe.append(v.y)
	var punto := func(j: int, i: int) -> Array:
		var a := TAU * (j % lati) / lati
		var onda := sin(a * 2.0 + f.caso * 9.0)
		var lingua := pow(0.5 + 0.5 * sin(a * 4.0 + f.caso * 23.0), 2.0)  # tonda, senza punte
		var filo := (0.53 - 0.035 * onda - 0.095 * lingua) * k
		var y := maxf(righe[i], filo)
		var q := 1
		while q < profilo.size() - 3 and profilo[q + 1].y < y:
			q += 1
		var da := profilo[q]
		var verso := profilo[q + 1] - da
		var r := da.x + verso.x * clampf((y - da.y) / maxf(verso.y, 0.001), 0.0, 1.0) + 0.005
		var fuori := Vector3(cos(a), 0, sin(a))
		var n := (fuori * verso.y - Vector3(0, verso.x, 0)).normalized()
		# sul filo lo smalto si addensa e scurisce
		return [t * (fuori * r + Vector3(0, y, 0)), (t.basis * n).normalized(), SMALTO.darkened(0.35) if y <= filo else SMALTO]
	for j in lati:
		for i in righe.size() - 1:
			var base := f.punti.size()
			for q: Array in [punto.call(j + 1, i), punto.call(j + 1, i + 1), punto.call(j, i + 1), punto.call(j, i)]:
				f.punti.append(q[0])
				f.normali.append(q[1])
				f.colori.append(q[2])
				f.dati.append(Vector2(F.VERDURA, f.caso))  # la materia lucida
			f.indici.append_array([base, base + 1, base + 2, base, base + 2, base + 3])


## Il fiasco impagliato (le misure di quello di casa): corpo di paglia con due legature rosse, collo di vetro, sughero
static func fiasco(f: F, t: Transform3D) -> void:
	f.nuovo()
	f.tornio(t, PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.06, 0.012), Vector2(0.054, 0.022), Vector2(0.069, 0.045),
		Vector2(0.076, 0.075), Vector2(0.072, 0.11), Vector2(0.062, 0.14), Vector2(0.05, 0.16)]), 16, PAGLIA, F.PAGLIA)
	for y: float in [0.022, 0.15]:
		var r := 0.056 if y < 0.1 else 0.057
		f.tornio(t, PackedVector2Array([Vector2(r, y), Vector2(r + 0.006, y + 0.006), Vector2(r - 0.001, y + 0.012)]), 16, Color(0.55, 0.14, 0.09), F.CORDA)
	f.tornio(t, PackedVector2Array([Vector2(0.05, 0.16), Vector2(0.04, 0.178), Vector2(0.026, 0.198), Vector2(0.015, 0.218), Vector2(0.013, 0.285),
		Vector2(0.017, 0.29), Vector2(0.016, 0.296)]), 12, VETRO, F.VERDURA)
	f.tornio(t, PackedVector2Array([Vector2(0.013, 0.294), Vector2(0.012, 0.314), Vector2(0.0, 0.316)]), 8, SUGHERO, F.LEGNO)


## Un bicchiere da osteria: vetro spesso al piede, il vino quasi fino all'orlo, e dentro si vede il suo specchio
static func bicchiere(f: F, t: Transform3D) -> void:
	f.nuovo()
	var vino := Color(0.42, 0.06, 0.09)
	var vetro := Color(0.55, 0.64, 0.63)
	f.tornio(t, PackedVector2Array([Vector2(0, 0), Vector2(0.025, 0), Vector2(0.027, 0.012), Vector2(0.0275, 0.014), Vector2(0.0325, 0.07),
		Vector2(0.0328, 0.072), Vector2(0.035, 0.092), Vector2(0.0322, 0.092), Vector2(0.0303, 0.072), Vector2(0, 0.072)]), 14, vetro, F.VERDURA,
		PackedColorArray([vetro, vetro, vetro, vino, vino, vetro, vetro.lightened(0.25), vetro.lightened(0.25), vino, vino.darkened(0.2)]))
