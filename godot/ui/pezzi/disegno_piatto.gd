class_name DisegnoPiatto
extends DisegnoForno
## Il piatto disegnato delle schede senza foto. Forma del piatto dalla categoria e dal nome; dentro e accanto gli
## ingredienti veri della scheda (disegno_cose.gd), così ogni ricetta si riconosce. Il contorno a matita e la scritta
## «DISEGNO» dicono che non è una foto.

const PASTE := ["orecchiett", "sagne", "gnocch", "maccheron", "pasta", "tria", "minchiareddh", "cavatell", "lasagn", "spaghett"]
const DOLCI := ["dolc", "pasticciott", "torta", "crostat", "biscott", "zeppol", "cartellat", "purcedd", "mustacc", "cotognata", "crema"]
const TOVAGLIE := {&"zuppa": "8d9a5b", &"pasta": "2f6f96", &"pesce": "2b8c96", &"teglia": "8c4a3a", &"verdura": "d9c9a0",
	&"dolce": "b5607a", &"pane": "c59a5e", &"frisa": "5d7f8a", &"pitta": "7d8a52", &"fritto": "41688a", &"conserva": "6d7f4a",
	&"pure": "a8623f", &"frittata": "4f7a68"}


## Che forma ha il piatto: frisa, conserva, frittata, dolce, pane, pitta, fritto, pure, zuppa, pasta, teglia, pesce, verdura
static func genere(r: Dictionary) -> StringName:
	var cat := str(r.get("categoria", ""))
	var dette := DisegnoCose.parole(str(r.get("titolo", "")) + " " + str(r.get("slug", "")).replace("-", " "))
	var cose := DisegnoCose.di(r)
	var si := func(inizi: Array) -> bool: return DisegnoCose.nomina(dette, inizi)
	if si.call(["frisa", "frise", "frisell"]):
		return &"frisa"
	if cat == "conserve" or si.call(["marmellat", "conserva", "confettur", "sottolio", "sottaceto"]):
		return &"conserva"
	if si.call(["frittata"]):
		return &"frittata"
	var dolce_dentro := false
	for i: Variant in r.get("ingredienti", []):
		var n := str((i as Dictionary).get("nome", "")).to_lower()
		dolce_dentro = dolce_dentro or n.begins_with("zucchero") or n.begins_with("miele")
	if cat == "dolci" or si.call(DOLCI) or (cat == "feste" and dolce_dentro):
		return &"dolce"
	if si.call(["pitta", "rustico", "focaccia", "calzone", "pizza"]):
		return &"pitta"
	var in_brodo: bool = si.call(["zuppa", "minestra", "pignat", "brodo"])
	# a parole, il pane non vince sulla pentola: la «pignata… con pane fritto» è una zuppa
	if cat == "pane" or cat == "feste" or cat == "" and not in_brodo and si.call(["puccia", "pane"]):
		return &"pane"
	if cat == "fritti":
		return &"fritto"
	if si.call(["fave"]) and si.call(["cicor", "cicur", "verdur"]):
		return &"pure"
	if cat in ["legumi", "minestre"] or in_brodo:
		return &"zuppa"
	if si.call(["pittul", "frittell", "fritt", "polpett"]):
		return &"fritto"
	if cat == "pasta" or si.call(PASTE):
		return &"pasta"
	if si.call(["forno", "teglia", "taieddh", "parmigian", "ripien", "arragan", "gratin"]):
		return &"teglia"
	var mare: Array[StringName] = [&"pesce", &"cozze", &"polpo", &"seppia", &"gambero"]
	if mare.any(func(m: StringName) -> bool: return cose.has(m)):
		return &"pesce"
	return &"teglia" if cat == "secondi" or cose.has(&"carne") else &"verdura"


## Riempie la maglia per un riquadro `misura` con il contorno `bordo`
func componi(misura: Vector2, bordo: PackedVector2Array, ricetta: Dictionary, colori: Array) -> void:
	_colori = colori
	_seme = absi(str(ricetta.get("slug", "")).hash())
	_cose = DisegnoCose.di(ricetta)
	_nome = DisegnoCose.parole(str(ricetta.get("titolo", "")))
	var g := genere(ricetta)
	_tovaglia(misura, bordo, Color(str(TOVAGLIE[g])))
	var c := misura / 2.0 + Vector2(0, misura.y * 0.03)
	# con gli ingredienti ai lati il piatto si stringe un poco
	var r := minf(misura.x * (0.38 if _cose.is_empty() else 0.33), misura.y * 0.5)
	match g:
		&"zuppa": _ciotola(c, r)
		&"pasta": _pasta(c, r)
		&"pesce": _pesce(c, r)
		&"teglia": _teglia(c, r)
		&"verdura": _verdura(c, r)
		&"dolce": _dolce(c, r)
		&"pane": _cesto(c, r, false)
		&"frisa": _frise(c, r)
		&"pitta": _pitta(c, r)
		&"fritto": _cesto(c, r, true)
		&"conserva": _barattolo(c, r)
		&"pure": _pure(c, r)
		&"frittata": _frittata(c, r)
	_accanto(misura, r, g)
	if misura.x >= 100.0 and misura.y >= 80.0:
		_firma(misura)


## Gli ingredienti principali posati sulla tovaglia negli angoli, grandi abbastanza da riconoscerli
func _accanto(misura: Vector2, r: float, g: StringName) -> void:
	var s := r * 0.27
	if s < 8.0:
		return
	var via: Array = [&"pane"] if g in [&"pane", &"frisa"] else []
	var scelte := _cose.filter(func(x: StringName) -> bool: return not via.has(x))
	# in basso a destra sta la scritta «DISEGNO»
	var posti := [Vector2(s + 6, s + 7), Vector2(misura.x - s - 6, s + 7), Vector2(s + 6, misura.y - s - 6)]
	for i in mini(scelte.size(), posti.size()):
		var p: Vector2 = posti[i]
		ovale(p + Vector2(0, s * 0.7), s * 0.95, s * 0.32, Color(0, 0, 0, 0.18), 0.0, 0.0, 12)
		DisegnoCose.disegna(self, scelte[i], p, s, (i - 1) * 0.25)


## Il coccio fondo con i manici, il brodo e i suoi ingredienti a galla
func _ciotola(c: Vector2, r: float) -> void:
	# coccio rosso o smaltata (verde, crema): due zuppe vicine non sembrano la stessa
	var coccio: Color = [COCCIO, Color("5f7d5a"), Color("d8c49a")][(_seme / 7) % 3]
	_ombra(c + Vector2(0, r * 0.42), r * 1.12, r * 0.36)
	for x: float in [-1.0, 1.0]:
		ovale(c + Vector2(x * r * 1.02, -r * 0.08), r * 0.2, r * 0.13, coccio.darkened(0.1))
	var fianco := PackedVector2Array()
	for i in 17:
		var t := PI * i / 16.0
		fianco.append(c + Vector2(cos(t) * r, -r * 0.1 + sin(t) * r * 0.66))
	forma(fianco, coccio)
	ovale(c + Vector2(0, -r * 0.1), r, r * 0.42, coccio.lightened(0.18))
	ovale(c + Vector2(0, -r * 0.08), r * 0.86, r * 0.33, _colore(0, "#d8b36a"))
	var i := 0
	var interi := _cose.has(&"polpo")  # il polpo si riconosce intero, non a pezzettini
	if interi:
		DisegnoCose.disegna(self, &"polpo", c + Vector2(0, -r * 0.14), r * 0.36)
	for p in sparsi(c + Vector2(0, -r * 0.09), r * 0.66, r * 0.21, 0 if interi else 9):
		DisegnoCose.disegna(self, _cosa(i, &"ceci", [&"pane", &"aglio"]), p, r * 0.13, p.x)
		i += 1
	if _nome.has("tria"):  # la tria: strisce di pasta, una parte fritta
		for k in 4:
			var q := c + Vector2(-0.45 + k * 0.3, -0.12 + 0.07 * (k % 2)) * r
			var arco: Array = []
			for j in 6:
				arco.append(q + Vector2((j - 2.5) * 0.05, sin(j * 1.4 + k) * 0.05) * r)
			linea(arco, maxf(3.0, r * 0.075) + 1.6, Color(INCHIOSTRO, 0.55))
			linea(arco, maxf(3.0, r * 0.075), Color("e9a93a") if k % 2 == 0 else Color("f7dc90"))
	for x: float in [-0.25, 0.2]:  # il vapore
		var s: Array = []
		for k in 7:
			s.append(c + Vector2(x * r + sin(k * 1.3) * r * 0.07, -r * 0.48 - k * r * 0.085))
		linea(s, 2.0, Color(1, 1, 1, 0.55))


## Piatto largo con la pasta nel suo formato, il sugo e il condimento
func _pasta(c: Vector2, r: float) -> void:
	_piatto_tondo(c, r, Color("2f6f96"))
	var pasta := Color("f1d27a")
	ovale(c, r * 0.66, r * 0.34, pasta.darkened(0.12), 0.0)
	if DisegnoCose.nomina(_nome, ["orecchiett", "cavatell"]):
		for p in sparsi(c, r * 0.54, r * 0.27, 14):
			ovale(p, r * 0.13, r * 0.085, pasta, 1.2, p.x, 10)
			ovale(p, r * 0.05, r * 0.03, pasta.darkened(0.2), 0.0, p.x, 8)
	elif DisegnoCose.nomina(_nome, ["gnocch"]):
		for p in sparsi(c, r * 0.52, r * 0.26, 13):
			ovale(p, r * 0.12, r * 0.09, pasta.lightened(0.1), 1.3, p.y * 0.1, 12)
			for k: float in [-0.03, 0.03]:
				linea([p + Vector2(k - 0.02, -0.05) * r, p + Vector2(k + 0.02, 0.05) * r], 1.0, pasta.darkened(0.35))
	elif DisegnoCose.nomina(_nome, ["sagne", "ncannulat"]):  # nastri attorcigliati, uno per uno
		var i := 0
		for p in sparsi(c, r * 0.46, r * 0.21, 10):
			i += 1
			var lungo := Vector2.from_angle(i * 1.9) * Vector2(r * 0.2, r * 0.12)
			linea([p - lungo, p + lungo], maxf(4.0, r * 0.11) + 1.8, Color(INCHIOSTRO, 0.6))
			linea([p - lungo, p + lungo], maxf(4.0, r * 0.11), pasta.lightened(0.08 * (i % 2)))
			for k: float in [-0.55, 0.0, 0.55]:
				var giro := p + lungo * k
				var mezzo := lungo.normalized().rotated(0.8) * maxf(2.0, r * 0.06)
				linea([giro - mezzo, giro + mezzo], 1.3, pasta.darkened(0.3))
	else:
		var i := 0
		for p in sparsi(c, r * 0.4, r * 0.18, 11):
			i += 1
			var arco: Array = []
			for k in 9:
				var t := i * 1.7 + k * 0.45
				arco.append(p + Vector2(cos(t) * r * 0.24, sin(t) * r * 0.12))
			linea(arco, maxf(3.0, r * 0.07) + 1.6, Color(INCHIOSTRO, 0.4))
			linea(arco, maxf(3.0, r * 0.07), pasta)
	var condimenti := _cose.filter(func(x: StringName) -> bool: return not x in [&"grano", &"aglio", &"uovo", &"cipolla"])
	if condimenti.is_empty() or condimenti.has(&"pomodoro") or condimenti.has(&"carne"):
		for p in sparsi(c + Vector2(0, -r * 0.04), r * 0.4, r * 0.18, 7):
			ovale(p, r * 0.08, r * 0.06, Color("c8402f") if not condimenti.has(&"carne") else Color("8a3b2c"), 1.0, 0.0, 10)
	var k := 0
	for p in sparsi(c + Vector2(0, -r * 0.03), r * 0.3, r * 0.14, 3):
		if not condimenti.is_empty():
			DisegnoCose.disegna(self, condimenti[k % condimenti.size()], p, r * 0.12, k * 0.8)
		k += 1


## Vassoio ovale con quello che viene dal mare (pesce, cozze, polpo…) e le fette di limone
func _pesce(c: Vector2, r: float) -> void:
	_ombra(c + Vector2(0, r * 0.1), r * 1.3, r * 0.62)
	ovale(c, r * 1.26, r * 0.6, CREMA, 1.6, 0.0, 36)
	ovale(c, r * 1.1, r * 0.48, Color("cfe0df"), 0.0, 0.0, 36)
	var che: StringName = &"pesce"
	for m: StringName in [&"cozze", &"polpo", &"seppia", &"gambero", &"pesce"]:
		if _cose.has(m):
			che = m
			break
	match che:
		&"cozze":
			var i := 0
			for p in sparsi(c, r * 0.72, r * 0.3, 8):
				DisegnoCose.disegna(self, &"cozze", p, r * 0.25, i * 0.9)
				i += 1
		&"polpo": DisegnoCose.disegna(self, &"polpo", c + Vector2(0, -r * 0.05), r * 0.52)
		&"seppia":
			for x: float in [-0.4, 0.4]:
				DisegnoCose.disegna(self, &"seppia", c + Vector2(x * r, 0), r * 0.38)
		&"gambero":
			var i := 0
			for p in sparsi(c, r * 0.66, r * 0.26, 5):
				DisegnoCose.disegna(self, &"gambero", p, r * 0.3, i * 1.2)
				i += 1
		_:
			# le alici e le sarde sono tante e piccole, gli altri pesci uno o due
			var piccoli := DisegnoCose.nomina(_nome, ["alic", "sard", "acciug", "scapece"])
			var posti: Array = [Vector2(-0.4, -0.13), Vector2(0.34, -0.14), Vector2(-0.1, 0.12), Vector2(0.54, 0.1)] if piccoli else [Vector2.ZERO]
			for q: Vector2 in posti:
				DisegnoCose.disegna(self, &"pesce", c + q * r, r * (0.3 if piccoli else 0.66), 0.08 if _seme % 2 == 0 else -0.08)
	var contorno := _cose.filter(func(x: StringName) -> bool: return not x in [&"pesce", &"cozze", &"polpo", &"seppia", &"gambero", &"aglio"])
	for i in mini(2, contorno.size()):
		DisegnoCose.disegna(self, contorno[i], c + Vector2(-0.82 if i == 0 else 0.8, 0.24) * r, r * 0.16)


## Teglia di coccio con i suoi pezzi (carne, patate, verdure) a filari
func _teglia(c: Vector2, r: float) -> void:
	_ombra(c + Vector2(0, r * 0.14), r * 1.24, r * 0.64)
	ovale(c, r * 1.18, r * 0.62, COCCIO, 1.6, 0.0, 32)
	var fondo := _colore(1, "#c98a3a").darkened(0.15) if _cose.has(&"riso") else COCCIO.darkened(0.3)
	ovale(c, r * 1.02, r * 0.5, fondo, 0.0, 0.0, 32)
	if _cose.has(&"riso"):
		for p in sparsi(c, r * 0.94, r * 0.45, 40):
			ovale(p, r * 0.05, r * 0.028, Color("fdf6dc"), 0.0, p.x, 6)
	var i := 0
	for p in sparsi(c, r * 0.72, r * 0.3, 7):
		DisegnoCose.disegna(self, _cosa(i, &"erbe", [&"riso"]), p, r * 0.2, p.y)
		i += 1
	if DisegnoCose.nomina(_nome, ["parmigian", "gratin", "arragan", "ripien"]):  # la crosta dorata
		for p in sparsi(c, r * 0.8, r * 0.36, 14):
			ovale(p, r * 0.07, r * 0.035, Color("f0c25a", 0.85), 0.0, p.y, 8)


## Piatto tondo con gli ingredienti a pezzi
func _verdura(c: Vector2, r: float) -> void:
	_piatto_tondo(c, r, Color("6f8a4a"))
	var i := 0
	var solo_verde := _cose.all(func(x: StringName) -> bool: return x in [&"verdura", &"erbe", &"aglio", &"peperoncino"])
	for p in sparsi(c, r * 0.56, r * 0.27, 13 if solo_verde else 8):
		if _cose.is_empty() or solo_verde and i % 5 != 4:  # le foglie grandi, ammucchiate
			foglia(p, r * 0.3, i * 1.1, _colore(0, "#4f7a3a").lightened(0.08 * (i % 3)))
		else:
			DisegnoCose.disegna(self, _cose[i % mini(_cose.size(), 4)], p, r * 0.19, p.x)
		i += 1


## Metà purè di fave, metà cicorie, con il filo d'olio
func _pure(c: Vector2, r: float) -> void:
	_piatto_tondo(c, r, Color("a8623f"))
	var fave := Color("e9d584")
	ovale(c + Vector2(-0.28, 0.0) * r, r * 0.52, r * 0.36, fave)
	ovale(c + Vector2(-0.32, -0.04) * r, r * 0.34, r * 0.21, fave.lightened(0.22), 0.0)
	var giro: Array = []
	for i in 16:
		giro.append(c + Vector2(-0.3, -0.03) * r + Vector2.from_angle(i * 0.55) * Vector2(r * (0.3 - i * 0.016), r * (0.17 - i * 0.009)))
	linea(giro, maxf(1.6, r * 0.035), Color("b9b12c"))
	var i := 0
	for p in sparsi(c + Vector2(0.36, -0.01) * r, r * 0.34, r * 0.27, 12):
		foglia(p, r * 0.19, i * 1.3, Color("3f6b2f").lightened(0.07 * (i % 3)))
		i += 1
