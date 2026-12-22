class_name DisegnoForno
extends DisegnoTratti
## Ciò che esce dal forno e dalla friggitrice e va in vaso: dolci, pane, frise, torte salate, frittata, conserve.

## L'alzata con i dolci: ogni specialità con la sua forma
func _dolce(c: Vector2, r: float) -> void:
	_ombra(c + Vector2(0, r * 0.66), r * 0.62, r * 0.16)
	forma(PackedVector2Array([c + Vector2(-r * 0.14, r * 0.2), c + Vector2(r * 0.14, r * 0.2), c + Vector2(r * 0.4, r * 0.66), c + Vector2(-r * 0.4, r * 0.66)]), CREMA.darkened(0.06))
	ovale(c + Vector2(0, r * 0.2), r * 1.15, r * 0.34, CREMA, 1.6, 0.0, 36)
	var dove := [Vector2(-0.52, 0.04), Vector2(0.02, -0.06), Vector2(0.56, 0.05), Vector2(-0.24, 0.2), Vector2(0.3, 0.2)]
	if DisegnoCose.nomina(_nome, ["pasticciott"]):
		var frolla := Color("d89a3e")
		for d: Vector2 in dove:
			var q := c + d * r
			ovale(q + Vector2(0, r * 0.04), r * 0.26, r * 0.15, frolla.darkened(0.2))
			ovale(q - Vector2(0, r * 0.03), r * 0.25, r * 0.13, frolla)
			ovale(q - Vector2(r * 0.07, r * 0.07), r * 0.09, r * 0.03, Color(1, 0.96, 0.8, 0.75), 0.0, -0.3, 10)
	elif DisegnoCose.nomina(_nome, ["purcedd", "struffol", "pittul"]):  # pallette col miele e i confettini
		var n := 0
		for p in sparsi(c + Vector2(0, -r * 0.04), r * 0.7, r * 0.25, 22):
			ovale(p, r * 0.12, r * 0.11, Color("d89634"), 1.0, 0.0, 10)
			ovale(p + Vector2(-r * 0.03, -r * 0.04), r * 0.03, r * 0.02, [Color("fff5f0"), Color("d9486a"), Color("5a9ac0")][n % 3], 0.0, 0.0, 6)
			n += 1
	elif DisegnoCose.nomina(_nome, ["cartellat"]):  # rosette a spirale col miele
		for d: Vector2 in dove:
			var q := c + d * r
			ovale(q, r * 0.27, r * 0.17, Color("e3a648"), 1.3, 0.0, 9)
			var giro: Array = []
			for i in 20:
				giro.append(q + Vector2.from_angle(i * 0.62) * Vector2(r * (0.22 - i * 0.01), r * (0.13 - i * 0.006)))
			linea(giro, maxf(1.6, r * 0.032), Color("8a4a1e"))
	elif DisegnoCose.nomina(_nome, ["mustacc"]):  # rombi scuri con la glassa
		for d: Vector2 in dove:
			var q := c + d * r
			forma(PackedVector2Array([q + Vector2(-0.3, 0) * r, q + Vector2(0, -0.15) * r, q + Vector2(0.3, 0) * r, q + Vector2(0, 0.15) * r]), Color("4a2a1c"))
			linea([q + Vector2(-0.17, -0.02) * r, q + Vector2(0, -0.1) * r, q + Vector2(0.1, -0.06) * r], maxf(1.5, r * 0.035), Color(1, 0.9, 0.8, 0.7))
	elif DisegnoCose.nomina(_nome, ["zeppol"]):  # ciambelle con la crema e l'amarena
		for d: Vector2 in dove:
			var q := c + d * r
			ovale(q, r * 0.27, r * 0.18, Color("d9973c"))
			ovale(q - Vector2(0, r * 0.05), r * 0.19, r * 0.11, Color("f8e08a"), 1.0)
			ovale(q - Vector2(0, r * 0.09), r * 0.07, r * 0.06, Color("a8182a"), 0.8, 0.0, 10)
	elif DisegnoCose.nomina(_nome, ["cotognat"]):  # pani di cotognata lucidi
		for d: Vector2 in dove:
			var q := c + d * r
			forma(PackedVector2Array([q + Vector2(-0.24, -0.08) * r, q + Vector2(0.14, -0.12) * r, q + Vector2(0.24, -0.02) * r, q + Vector2(0.22, 0.1) * r, q + Vector2(-0.22, 0.12) * r]), Color("d9641e"))
			linea([q + Vector2(-0.16, -0.04) * r, q + Vector2(0.1, -0.06) * r], maxf(1.5, r * 0.035), Color(1, 0.85, 0.6, 0.8))
	else:  # una torta con la fetta, decorata con ciò che ha dentro
		var pasta := Color("d9a055")
		ovale(c + Vector2(0, r * 0.08), r * 0.72, r * 0.26, pasta.darkened(0.25))
		forma(PackedVector2Array([c + Vector2(-0.72, -0.18) * r, c + Vector2(0.72, -0.18) * r, c + Vector2(0.72, 0.08) * r, c + Vector2(-0.72, 0.08) * r]), pasta, 0.0)
		ovale(c + Vector2(0, -r * 0.18), r * 0.72, r * 0.26, pasta.lightened(0.2), 1.4, 0.0, 30)
		var sopra := _cose.filter(func(x: StringName) -> bool: return x != &"uovo")
		var i := 0
		for p in sparsi(c + Vector2(0, -r * 0.18), r * 0.52, r * 0.18, 0 if sopra.is_empty() else 6):
			DisegnoCose.disegna(self, sopra[i % sopra.size()], p, r * 0.11, i * 0.9)
			i += 1


## Il cesto intrecciato con il tovagliolo: pagnotte, o frittelle dorate
func _cesto(c: Vector2, r: float, fritto: bool) -> void:
	_ombra(c + Vector2(0, r * 0.48), r * 1.14, r * 0.3)
	ovale(c, r * 1.1, r * 0.34, Color("7d5326"))
	ovale(c, r * 0.98, r * 0.28, CREMA)
	var pane := _colore(0, "#d9a05b")
	if fritto:
		var i := 0
		for p in sparsi(c + Vector2(0, -r * 0.16), r * 0.72, r * 0.24, 11):
			i += 1
			ovale(p, r * 0.2, r * 0.17, pane.darkened(0.04 * (i % 3)), 1.3, i, 9)
			ovale(p - Vector2(r * 0.06, r * 0.06), r * 0.06, r * 0.03, Color(1, 0.93, 0.7, 0.7), 0.0, -0.4, 8)
		# che cosa è fritto si vede a pezzetti dentro e sopra
		if not _cose.is_empty():
			var k := 0
			for p in sparsi(c + Vector2(0, -r * 0.2), r * 0.5, r * 0.16, 3):
				DisegnoCose.disegna(self, _cose[k % _cose.size()], p, r * 0.12, k * 1.3)
				k += 1
	else:
		for d: Vector2 in [Vector2(-0.45, -0.14), Vector2(0.45, -0.12), Vector2(0.0, -0.22)]:
			var q := c + d * r
			ovale(q, r * 0.42, r * 0.27, pane.darkened(0.1))
			ovale(q - Vector2(0, r * 0.04), r * 0.35, r * 0.2, pane.lightened(0.1), 0.0)
			for k: float in [-0.14, 0.04, 0.2]:
				linea([q + Vector2(k - 0.06, -0.13) * r, q + Vector2(k + 0.06, 0.02) * r], 2.5, pane.darkened(0.3))
			if _cose.has(&"olive"):  # la puccia con le olive
				for v in sparsi(q - Vector2(0, r * 0.04), r * 0.28, r * 0.15, 5):
					ovale(v, r * 0.045, r * 0.038, Color("2f2a26"), 0.0, 0.0, 8)
	var sponda := PackedVector2Array()
	for i in 13:
		var t := PI * i / 12.0
		sponda.append(c + Vector2(cos(t) * r * 1.1, sin(t) * r * 0.34))
	for i in range(12, -1, -1):
		var t := PI * i / 12.0
		sponda.append(c + Vector2(cos(t) * r * 0.92, r * 0.34 + sin(t) * r * 0.24))
	for i in 12:  # la sponda non è convessa: si riempie a spicchi
		forma(PackedVector2Array([sponda[i], sponda[i + 1], sponda[24 - i], sponda[25 - i]]), Color("b07c3c").darkened(0.14 * (i % 2)), 1.0)


## Il barattolo di vetro col tappo di stoffa e l'etichetta
func _barattolo(c: Vector2, r: float) -> void:
	_ombra(c + Vector2(0, r * 0.68), r * 0.78, r * 0.18)
	var vetro := PackedVector2Array()
	for v: Vector2 in [Vector2(-0.46, -0.56), Vector2(0.46, -0.56), Vector2(0.62, -0.38), Vector2(0.62, 0.56), Vector2(0.48, 0.68), Vector2(-0.48, 0.68), Vector2(-0.62, 0.56), Vector2(-0.62, -0.38)]:
		vetro.append(c + v * r)
	forma(vetro, Color(0.85, 0.94, 0.9, 0.75), 1.6)
	var i := 0
	for p in sparsi(c + Vector2(0, r * 0.14), r * 0.5, r * 0.46, 18 if _cose.is_empty() else 9):
		i += 1
		if _cose.is_empty():
			ovale(p, r * 0.12, r * (0.09 if i % 3 else 0.17), _colore(i % 2, "#c8402f" if i % 2 else "#5b7a2a"), 1.0, i * 0.8, 10)
		else:
			DisegnoCose.disegna(self, _cose[i % mini(_cose.size(), 3)], p, r * 0.17, i * 0.8)
	linea([c + Vector2(-0.48, -0.3) * r, c + Vector2(-0.48, 0.45) * r], 3.0, Color(1, 1, 1, 0.55))
	forma(PackedVector2Array([c + Vector2(-0.3, 0.06) * r, c + Vector2(0.3, 0.06) * r, c + Vector2(0.3, 0.38) * r, c + Vector2(-0.3, 0.38) * r]), CREMA)
	linea([c + Vector2(-0.18, 0.22) * r, c + Vector2(0.18, 0.22) * r], 2.0, Color(INCHIOSTRO, 0.6))
	forma(PackedVector2Array([c + Vector2(-0.44, -0.8) * r, c + Vector2(0.44, -0.8) * r, c + Vector2(0.64, -0.5) * r, c + Vector2(-0.64, -0.5) * r]), Color("c8402f"))
	for x: float in [-0.3, 0.0, 0.3]:
		linea([c + Vector2(x * 0.8, -0.78) * r, c + Vector2(x * 1.25, -0.52) * r], 2.0, Color(1, 1, 1, 0.6))


## Due frise col buco, coi pomodorini, l'origano e l'olio
func _frise(c: Vector2, r: float) -> void:
	_piatto_tondo(c, r * 1.02, Color("c8402f"))
	var pane := Color("c98f45")
	var k := 0
	for q: Vector2 in [Vector2(-0.34, -0.07), Vector2(0.36, 0.07)]:
		var p := c + q * r
		ovale(p + Vector2(0, r * 0.05), r * 0.46, r * 0.29, pane.darkened(0.25))
		ovale(p, r * 0.46, r * 0.28, pane)
		for v in sparsi(p, r * 0.4, r * 0.23, 16):
			ovale(v, r * 0.022, r * 0.018, pane.darkened(0.28), 0.0, 0.0, 6)
		ovale(p, r * 0.13, r * 0.075, CREMA.darkened(0.04), 1.2, 0.0, 14)
		for a in 5:
			var v := p + Vector2(cos(a * 1.25 + k) * r * 0.27, sin(a * 1.25 + k) * r * 0.16 - r * 0.03)
			ovale(v, r * 0.085, r * 0.07, Color("d23c2a"), 1.0, a, 10)
			ovale(v - Vector2(r * 0.025, r * 0.025), r * 0.022, r * 0.016, Color(1, 0.85, 0.75, 0.9), 0.0, 0.0, 6)
		k += 2
	for v in sparsi(c, r * 0.6, r * 0.26, 12):
		ovale(v, r * 0.028, r * 0.018, Color("4f7a3a"), 0.0, v.x, 6)


## La torta salata dorata con una fetta tagliata che mostra il ripieno
func _pitta(c: Vector2, r: float) -> void:
	_piatto_tondo(c, r, Color("8a5a3a"))
	var crosta := Color("d59a44")
	ovale(c + Vector2(0, r * 0.03), r * 0.74, r * 0.4, crosta.darkened(0.28))
	ovale(c - Vector2(0, r * 0.07), r * 0.74, r * 0.39, crosta, 1.4, 0.0, 30)
	for k in range(-2, 3):
		linea([c + Vector2(k * 0.24 - 0.1, -0.3) * r, c + Vector2(k * 0.24 + 0.1, 0.16) * r], 1.4, crosta.darkened(0.22))
	var punta := c + Vector2(0, -r * 0.07)
	var a := punta + Vector2(0.5, 0.29) * r
	var b := punta + Vector2(0.02, 0.4) * r
	forma(PackedVector2Array([punta, a, b]), Color("f6dfa0"), 1.4)
	var i := 0
	for p in sparsi((punta + a + b) / 3.0, r * 0.14, r * 0.1, 4):
		ovale(p, r * 0.05, r * 0.038, Color("c8402f") if i % 2 == 0 else Color("4f7a3a"), 0.8, 0.0, 8)
		i += 1


## La frittata dorata, tonda, con uno spicchio spostato
func _frittata(c: Vector2, r: float) -> void:
	_piatto_tondo(c, r, Color("2f6f96"))
	var giallo := Color("eeb738")
	ovale(c + Vector2(0, r * 0.02), r * 0.72, r * 0.39, giallo.darkened(0.28))
	ovale(c - Vector2(0, r * 0.03), r * 0.72, r * 0.38, giallo, 1.4, 0.0, 30)
	for p in sparsi(c - Vector2(0, r * 0.03), r * 0.6, r * 0.3, 9):
		ovale(p, r * 0.09, r * 0.05, Color("b9771f", 0.7), 0.0, p.x, 8)
	var i := 0
	for p in sparsi(c - Vector2(0, r * 0.03), r * 0.46, r * 0.22, 5):
		DisegnoCose.disegna(self, _cosa(i, &"erbe", [&"uovo"]), p, r * 0.12, i * 1.1)
		i += 1
	linea([c + Vector2(0, -0.03) * r, c + Vector2(0.68, -0.14) * r], 2.0, Color(INCHIOSTRO, 0.6))
	linea([c + Vector2(0, -0.03) * r, c + Vector2(0.5, 0.24) * r], 2.0, Color(INCHIOSTRO, 0.6))
