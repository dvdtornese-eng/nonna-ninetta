class_name DisegnoCose
extends RefCounted
## Gli ingredienti disegnati dal piatto delle schede senza foto: quali ci sono in una ricetta (dal nome e dagli
## ingredienti della scheda, mai inventati) e com'è fatto ciascuno. `s` è il mezzo lato della figurina, in punti.

## [cosa, inizi di parola che la nominano]. L'ordine conta: «peperoncino» prima di «peperone»
const PAROLE := [
	[&"ceci", ["ceci", "ciceri"]], [&"fave", ["fave", "fava"]], [&"fagioli", ["fagiol"]], [&"piselli", ["pisell"]],
	[&"grano", ["grano", "farro", "orzo"]], [&"riso", ["riso"]],
	[&"pomodoro", ["pomodor", "passata", "sugo"]], [&"peperoncino", ["peperoncin", "diavolicchi"]], [&"peperone", ["peperon", "peperonata"]],
	[&"melanzana", ["melanzan"]], [&"zucchina", ["zucchin", "zucchett"]], [&"carciofo", ["carciof"]], [&"cipolla", ["cipoll", "lampascion"]],
	[&"aglio", ["aglio"]], [&"patata", ["patat"]], [&"carota", ["carot"]], [&"sedano", ["sedano"]], [&"fungo", ["fung", "cardoncell"]],
	[&"verdura", ["cicor", "cicur", "rape", "rapa", "bietol", "verdur", "rucola", "spinac", "cavol", "lattug"]],
	[&"erbe", ["prezzemol", "basilic", "rosmarin", "alloro", "finocch", "origan", "menta", "salvia", "timo"]],
	[&"limone", ["limon"]], [&"olive", ["oliva", "olive"]], [&"uovo", ["uova", "uovo", "tuorl", "frittata"]],
	[&"formaggio", ["formagg", "pecorin", "cacio", "ricotta", "mozzarell", "caciott", "scamorz", "parmigian"]],
	[&"carne", ["carne", "agnell", "caprett", "conigli", "maiale", "cavall", "pollo", "manzo", "vitell", "ventresca", "salsicc", "pancett", "pezzett", "turcin", "ragù", "polpett"]],
	[&"pesce", ["pesce", "pesci", "alici", "acciug", "sarde", "triglie", "baccal", "scapece", "tonno", "orata", "merluzz"]],
	[&"cozze", ["cozz"]], [&"polpo", ["polpo", "polpi", "polipo"]], [&"seppia", ["sepp"]], [&"gambero", ["gamber", "scampi"]], [&"lumaca", ["lumac", "municedd"]],
	[&"pane", ["pane", "pangrattato", "crostin", "frise", "frisell", "puccia"]],
	[&"mandorla", ["mandorl"]], [&"fico", ["fico", "fichi"]], [&"noce", ["noce", "noci", "nocciol"]], [&"mela", ["mela", "mele", "cotogn"]],
	[&"miele", ["miele"]], [&"cacao", ["cacao", "cioccolat"]],
]
## ingredienti che non si disegnano: condimenti, farine, liquidi (l'«olio d'oliva» non è un'oliva)
const CREMA_OCCHIO := Color("fbf6ea")
const DA_SALTARE := ["olio", "farina", "semola", "acqua", "sale", "vino", "latte", "zucchero", "lievito", "bicarbonato", "amido", "strutto", "burro", "panna", "aceto", "vaniglia"]


## Le cose da disegnare, le più importanti prima: quelle del nome, poi gli ingredienti (i facoltativi per ultimi)
static func di(r: Dictionary) -> Array[StringName]:
	var esito: Array[StringName] = []
	_aggiungi(esito, str(r.get("titolo", "")) + " " + str(r.get("slug", "")).replace("-", " "))
	var dopo: Array[String] = []
	for x: Variant in r.get("ingredienti", []):
		var nome := str((x as Dictionary).get("nome", "")).to_lower()
		if DA_SALTARE.any(func(s: String) -> bool: return nome == s or nome.begins_with(s + " ")):
			continue
		if (x as Dictionary).get("facoltativo", false):
			dopo.append(nome)
		else:
			_aggiungi(esito, nome)
	for nome in dopo:
		_aggiungi(esito, nome)
	return esito


## Le parole di un testo, minuscole, senza segni
static func parole(testo: String) -> PackedStringArray:
	var t := testo.to_lower()
	for c: String in ["'", "’", ",", ".", "(", ")", "-", "/"]:
		t = t.replace(c, " ")
	return t.split(" ", false)


## C'è una parola che comincia con uno di questi inizi?
static func nomina(dette: PackedStringArray, inizi: Array) -> bool:
	for p in dette:
		for i: String in inizi:
			if p.begins_with(i):
				return true
	return false


static func _aggiungi(esito: Array[StringName], testo: String) -> void:
	var dette := parole(testo)
	# si scorre il testo, non la tabella: «fave e cicorie» mette prima le fave
	for p in dette:
		for voce: Array in PAROLE:
			if nomina(PackedStringArray([p]), voce[1]):
				if not esito.has(voce[0]):
					esito.append(voce[0])
				break


static func disegna(d: DisegnoTratti, cosa: StringName, c: Vector2, s: float, a: float = 0.0) -> void:
	match cosa:
		&"ceci":
			for q: Vector2 in [Vector2(-0.45, 0.2), Vector2(0.45, 0.25), Vector2(0.0, -0.4)]:
				var p := c + q.rotated(a) * s
				d.ovale(p, s * 0.48, s * 0.46, Color("e8c67c"), 1.0, 0.0, 10)
				d.ovale(p + Vector2(0.1, -0.42).rotated(a) * s, s * 0.13, s * 0.13, Color("c99a4e"), 0.0, 0.0, 6)
		&"fave":
			for q: Vector2 in [Vector2(-0.3, -0.3), Vector2(0.3, 0.3)]:
				var p := c + q.rotated(a) * s
				d.ovale(p, s * 0.68, s * 0.42, Color("c6d487"), 1.1, a - 0.5, 12)
				d.linea([p + Vector2(-0.58, 0.06).rotated(a - 0.5) * s, p + Vector2(-0.3, 0.2).rotated(a - 0.5) * s], 1.8, Color("5f6b2f"))
		&"fagioli":
			for q: Vector2 in [Vector2(-0.42, 0.25), Vector2(0.42, 0.2), Vector2(0.02, -0.38)]:
				var p := c + q.rotated(a) * s
				d.ovale(p, s * 0.52, s * 0.34, Color("9a4530"), 1.0, a + q.x, 10)
				d.linea([p + Vector2(-0.12, 0).rotated(a + q.x) * s, p + Vector2(0.14, 0).rotated(a + q.x) * s], 1.4, Color("f0d8c0"))
		&"piselli":
			d.ovale(c, s, s * 0.46, Color("5c8f33"), 1.1, a - 0.35, 14)
			for k: float in [-0.56, 0.0, 0.56]:
				d.ovale(c + Vector2(k, 0).rotated(a - 0.35) * s, s * 0.26, s * 0.26, Color("a6cf55"), 0.8, 0.0, 9)
		&"grano":
			d.linea([c + Vector2(0, s).rotated(a), c + Vector2(0, -s * 0.8).rotated(a)], 1.5, Color("a8792c"))
			for k in 4:
				for lato: float in [-1.0, 1.0]:
					d.ovale(c + Vector2(lato * 0.22, -0.75 + k * 0.34).rotated(a) * s, s * 0.14, s * 0.27, Color("e6b84e"), 0.8, a + lato * 0.45, 8)
		&"riso":
			for p in d.sparsi(c, s * 0.85, s * 0.6, 12):
				d.ovale(p, s * 0.22, s * 0.11, Color("fdfaf0"), 0.8, p.x + p.y, 8)
		&"pomodoro":
			d.ovale(c, s * 0.82, s * 0.74, Color("d23c2a"), 1.2, 0.0, 16)
			d.ovale(c + Vector2(-0.34, -0.26) * s, s * 0.18, s * 0.11, Color(1, 0.8, 0.72, 0.85), 0.0, -0.6, 8)
			for k in 5:
				d.linea([c + Vector2(0, -0.6) * s, c + Vector2(0, -0.6) * s + Vector2.from_angle(TAU * k / 5.0 - 1.2) * s * 0.38], maxf(1.5, s * 0.13), Color("3f6b2f"))
		&"peperoncino":
			_nastro(d, [c + Vector2(-0.6, -0.55).rotated(a) * s, c + Vector2(-0.2, 0.1).rotated(a) * s, c + Vector2(0.3, 0.45).rotated(a) * s, c + Vector2(0.9, 0.5).rotated(a) * s], [s * 0.27, s * 0.23, s * 0.15, s * 0.02], Color("cc2a1e"))
			d.linea([c + Vector2(-0.62, -0.58).rotated(a) * s, c + Vector2(-0.9, -0.95).rotated(a) * s], maxf(1.8, s * 0.17), Color("4f7a3a"))
		&"peperone":
			for x: float in [-0.4, 0.4, 0.0]:
				d.ovale(c + Vector2(x, 0.08).rotated(a) * s, s * 0.46, s * 0.74, Color("d5392a").lightened(0.12 if x == 0.0 else 0.0), 1.1, a, 14)
			d.linea([c + Vector2(0, -0.66).rotated(a) * s, c + Vector2(0.16, -1.0).rotated(a) * s], maxf(2.0, s * 0.2), Color("4f7a3a"))
		&"melanzana":
			_nastro(d, [c + Vector2(-0.45, -0.55).rotated(a) * s, c + Vector2(-0.12, -0.15).rotated(a) * s, c + Vector2(0.28, 0.3).rotated(a) * s, c + Vector2(0.55, 0.62).rotated(a) * s], [s * 0.22, s * 0.3, s * 0.48, s * 0.2], Color("5d2a66"))
			d.ovale(c + Vector2(0.14, 0.18).rotated(a) * s, s * 0.08, s * 0.26, Color(1, 0.9, 1, 0.45), 0.0, a - 0.75, 8)
			for k: float in [-0.9, -0.1, 0.7]:
				d.foglia(c + Vector2(-0.45, -0.55).rotated(a) * s + Vector2.from_angle(a + k) * s * 0.22, s * 0.24, a + k, Color("5c8f33"))
			d.linea([c + Vector2(-0.5, -0.62).rotated(a) * s, c + Vector2(-0.78, -0.92).rotated(a) * s], maxf(1.8, s * 0.16), Color("4f7a3a"))
		&"zucchina":
			_nastro(d, [c + Vector2(-0.95, -0.3).rotated(a) * s, c + Vector2(0.0, -0.05).rotated(a) * s, c + Vector2(0.75, 0.1).rotated(a) * s], [s * 0.2, s * 0.27, s * 0.28], Color("4f7f2e"))
			d.linea([c + Vector2(-0.8, -0.3).rotated(a) * s, c + Vector2(0.55, 0.0).rotated(a) * s], 1.4, Color("8fb85a"))
			d.ovale(c + Vector2(0.45, 0.5).rotated(a) * s, s * 0.34, s * 0.32, Color("e6eeb4"), 1.6, 0.0, 12)
		&"carciofo":
			d.linea([c + Vector2(0, 0.5) * s, c + Vector2(0.12, 1.0) * s], maxf(3.0, s * 0.3), Color("7d955a"))
			d.ovale(c + Vector2(0, 0.14) * s, s * 0.66, s * 0.56, Color("6f8a4a"), 1.2, 0.0, 16)
			for q: Vector2 in [Vector2(-0.42, -0.2), Vector2(0.42, -0.2), Vector2(0.0, -0.34), Vector2(-0.22, 0.14), Vector2(0.22, 0.14)]:
				var p := c + q * s
				d.forma(PackedVector2Array([p + Vector2(-0.27, 0.22) * s, p + Vector2(0, -0.55) * s, p + Vector2(0.27, 0.22) * s, p + Vector2(0, 0.34) * s]), Color("8aa05c") if q.y < 0.0 else Color("9db06a"), 1.0)
				d.ovale(p + Vector2(0, -0.38) * s, s * 0.06, s * 0.12, Color("7a4a6a"), 0.0, 0.0, 6)
		&"cipolla":
			d.forma(PackedVector2Array([c + Vector2(-0.28, -0.4) * s, c + Vector2(0.06, -1.0) * s, c + Vector2(0.28, -0.4) * s]), Color("d99a5a"), 1.0)
			d.ovale(c + Vector2(0, 0.12) * s, s * 0.72, s * 0.66, Color("dda263"), 1.2, 0.0, 16)
			for x: float in [-0.36, 0.0, 0.36]:
				d.linea([c + Vector2(x * 0.25, -0.46) * s, c + Vector2(x, 0.12) * s, c + Vector2(x * 0.4, 0.72) * s], 1.1, Color("9a5f2e"))
			for x: float in [-0.18, 0.0, 0.18]:
				d.linea([c + Vector2(x, 0.76) * s, c + Vector2(x * 1.7, 0.98) * s], 1.0, Color("b08a5a"))
		&"aglio":
			d.forma(PackedVector2Array([c + Vector2(-0.22, -0.4) * s, c + Vector2(0.02, -0.95) * s, c + Vector2(0.22, -0.4) * s]), Color("f3eee0"), 1.0)
			d.ovale(c + Vector2(0, 0.1) * s, s * 0.64, s * 0.55, Color("f7f2e6"), 1.2, 0.0, 16)
			for x: float in [-0.3, 0.3]:
				d.linea([c + Vector2(x * 0.2, -0.42) * s, c + Vector2(x, 0.1) * s, c + Vector2(x * 0.3, 0.62) * s], 1.1, Color("b9a58a"))
		&"patata":
			d.ovale(c, s * 0.86, s * 0.6, Color("d6aa68"), 1.2, a - 0.3, 14)
			for q: Vector2 in [Vector2(-0.4, 0.05), Vector2(0.1, -0.22), Vector2(0.34, 0.16)]:
				d.ovale(c + q.rotated(a - 0.3) * s, s * 0.07, s * 0.05, Color("8d6432"), 0.0, 0.0, 6)
		&"carota":
			_nastro(d, [c + Vector2(-0.55, -0.45).rotated(a) * s, c + Vector2(0.1, 0.1).rotated(a) * s, c + Vector2(0.85, 0.7).rotated(a) * s], [s * 0.3, s * 0.2, s * 0.03], Color("e8761f"))
			for k: float in [-0.6, 0.0, 0.6]:
				d.foglia(c + Vector2(-0.68, -0.62).rotated(a) * s, s * 0.32, a - 2.4 + k, Color("4f8a3a"))
		&"sedano":
			for x: float in [-0.3, 0.05, 0.4]:
				d.linea([c + Vector2(x * 0.5, 0.95) * s, c + Vector2(x, -0.4) * s], maxf(2.5, s * 0.2), Color("b6cc7a"))
				d.foglia(c + Vector2(x * 1.15, -0.6) * s, s * 0.32, -1.57 + x, Color("6f9a3a"))
		&"fungo":
			_nastro(d, [c + Vector2(0, -0.05) * s, c + Vector2(0.05, 0.85) * s], [s * 0.24, s * 0.3], Color("ead9b8"))
			var cappello := PackedVector2Array()
			for i in 11:
				var t := PI + PI * i / 10.0
				cappello.append(c + Vector2(cos(t) * 0.85, sin(t) * 0.72) * s)
			d.forma(cappello, Color("a8743e"), 1.2)
		&"verdura":
			for k: float in [-0.75, 0.05, 0.8]:
				d.foglia(c + Vector2.from_angle(a + k - 1.57) * s * 0.3, s * 0.85, a + k - 1.57, Color("3f6b2f").lightened(0.1 if k == 0.05 else 0.0))
		&"erbe":
			d.linea([c + Vector2(-0.6, 0.75).rotated(a) * s, c + Vector2(0.5, -0.7).rotated(a) * s], 1.6, Color("3f6b2f"))
			for k in 3:
				var p := c + Vector2(-0.6, 0.75).lerp(Vector2(0.5, -0.7), 0.35 + k * 0.28).rotated(a) * s
				for lato: float in [-1.0, 1.0]:
					d.foglia(p + Vector2(lato * 0.28, lato * 0.2).rotated(a) * s, s * 0.27, a + 0.6 * lato - 0.3, Color("55913c"))
		&"limone":
			d.ovale(c, s * 0.8, s * 0.68, Color("f3d24a"), 1.2, 0.0, 16)
			d.ovale(c, s * 0.6, s * 0.5, Color("fbeea0"), 0.0, 0.0, 16)
			for k in 6:
				d.linea([c, c + Vector2(cos(k * TAU / 6.0) * 0.6, sin(k * TAU / 6.0) * 0.5) * s], 1.2, Color("fffbe0"))
		&"olive":
			var tinte: Array[Color] = [Color("2f2a26"), Color("6d7f2a")]
			for i in 2:
				var p := c + Vector2(-0.34 + i * 0.68, 0.18 - i * 0.32).rotated(a) * s
				d.ovale(p, s * 0.4, s * 0.52, tinte[i], 1.0, a + 0.5, 12)
				d.ovale(p + Vector2(-0.12, -0.2) * s, s * 0.09, s * 0.06, Color(1, 1, 1, 0.6), 0.0, 0.0, 6)
		&"uovo":
			d.ovale(c, s * 0.9, s * 0.68, Color("fffaf0"), 1.2, a + 0.3, 16)
			d.ovale(c + Vector2(0.08, -0.02) * s, s * 0.34, s * 0.3, Color("f5ac22"), 0.8, 0.0, 12)
		&"formaggio":
			d.forma(PackedVector2Array([c + Vector2(-0.9, 0.05) * s, c + Vector2(0.85, -0.62) * s, c + Vector2(0.85, 0.05) * s]), Color("f8e08a"), 1.2)
			d.forma(PackedVector2Array([c + Vector2(-0.9, 0.05) * s, c + Vector2(0.85, 0.05) * s, c + Vector2(0.85, 0.6) * s, c + Vector2(-0.9, 0.6) * s]), Color("e9c455"), 1.2)
			for q: Vector2 in [Vector2(-0.35, 0.32), Vector2(0.35, 0.24), Vector2(0.45, -0.2)]:
				d.ovale(c + q * s, s * 0.11, s * 0.09, Color("b98e2e"), 0.0, 0.0, 8)
		&"carne":
			d.linea([c + Vector2(0.2, -0.15).rotated(a) * s, c + Vector2(0.85, -0.72).rotated(a) * s], maxf(3.0, s * 0.22), Color("f4ecd8"))
			for q: Vector2 in [Vector2(0.82, -0.86), Vector2(0.98, -0.68)]:
				d.ovale(c + q.rotated(a) * s, s * 0.15, s * 0.15, Color("f4ecd8"), 0.9, 0.0, 8)
			d.ovale(c + Vector2(-0.18, 0.2).rotated(a) * s, s * 0.68, s * 0.55, Color("a4503a"), 1.2, a - 0.6, 14)
			d.ovale(c + Vector2(-0.24, 0.16).rotated(a) * s, s * 0.34, s * 0.24, Color("c87560"), 0.0, a - 0.6, 10)
		&"pesce":
			d.forma(PackedVector2Array([c + Vector2(0.45, 0).rotated(a) * s, c + Vector2(1.05, -0.46).rotated(a) * s, c + Vector2(0.9, 0).rotated(a) * s, c + Vector2(1.05, 0.46).rotated(a) * s]), Color("5f7d96"), 1.0)
			d.ovale(c + Vector2(-0.14, 0).rotated(a) * s, s * 0.78, s * 0.38, Color("8fabc2"), 1.2, a, 16)
			d.ovale(c + Vector2(-0.14, 0.14).rotated(a) * s, s * 0.6, s * 0.17, Color("dbe6ec"), 0.0, a, 12)
			d.ovale(c + Vector2(-0.6, -0.08).rotated(a) * s, s * 0.08, s * 0.08, DisegnoTratti.INCHIOSTRO, 0.0, 0.0, 8)
		&"cozze":
			for q: Vector2 in [Vector2(-0.34, 0.1), Vector2(0.36, -0.08)]:
				var p := c + q.rotated(a) * s
				var ang := a + q.x * 1.6 + 0.9
				_nastro(d, [p + Vector2(-0.68, 0).rotated(ang) * s, p + Vector2(-0.2, 0).rotated(ang) * s, p + Vector2(0.32, 0).rotated(ang) * s, p + Vector2(0.62, 0).rotated(ang) * s], [s * 0.03, s * 0.27, s * 0.34, s * 0.14], Color("2c3550"))
				d.ovale(p + Vector2(0.12, 0.02).rotated(ang) * s, s * 0.34, s * 0.12, Color("f0a04a"), 0.8, ang, 10)
		&"polpo":
			var pelle := Color("b8506a")
			for k in 5:
				var x := -0.7 + k * 0.35
				_nastro(d, [c + Vector2(x * 0.4, 0.0) * s, c + Vector2(x, 0.5) * s, c + Vector2(x * 1.35, 0.85) * s, c + Vector2(x * 1.35 + 0.18, 0.62) * s], [s * 0.17, s * 0.12, s * 0.08, s * 0.03], pelle)
			d.ovale(c + Vector2(0, -0.3) * s, s * 0.52, s * 0.56, pelle, 1.2, 0.0, 16)
			for x: float in [-0.18, 0.18]:
				d.ovale(c + Vector2(x, -0.14) * s, s * 0.11, s * 0.11, CREMA_OCCHIO, 0.8, 0.0, 8)
				d.ovale(c + Vector2(x, -0.13) * s, s * 0.05, s * 0.05, DisegnoTratti.INCHIOSTRO, 0.0, 0.0, 6)
		&"seppia":
			var bianco := Color("eee3d6")
			for x: float in [-0.36, -0.12, 0.12, 0.36]:
				_nastro(d, [c + Vector2(x * 0.7, 0.35) * s, c + Vector2(x, 0.72) * s, c + Vector2(x * 1.5, 0.98) * s], [s * 0.1, s * 0.07, s * 0.03], bianco)
			d.ovale(c + Vector2(0, -0.2) * s, s * 0.62, s * 0.72, Color("c99aa8"), 1.0, 0.0, 16)
			d.ovale(c + Vector2(0, -0.2) * s, s * 0.45, s * 0.62, bianco, 1.0, 0.0, 16)
		&"gambero":
			var arco: Array = []
			for i in 6:
				arco.append(c + Vector2.from_angle(a + 2.6 + i * 0.75) * s * 0.55)
			_nastro(d, arco, [s * 0.08, s * 0.2, s * 0.26, s * 0.27, s * 0.24, s * 0.16], Color("ee7d5c"))
			for i in range(1, 5):
				d.linea([(arco[i] as Vector2).lerp(c, 0.4), (arco[i] as Vector2).lerp(c, -0.4)], 1.0, Color("b8452c"))
		&"lumaca":
			_nastro(d, [c + Vector2(-0.9, 0.5) * s, c + Vector2(0.0, 0.56) * s, c + Vector2(0.75, 0.5) * s], [s * 0.08, s * 0.2, s * 0.14], Color("d8c49a"))
			d.ovale(c + Vector2(0.05, -0.08) * s, s * 0.62, s * 0.56, Color("b8824a"), 1.2, 0.0, 16)
			var giro: Array = []
			for i in 22:
				giro.append(c + Vector2(0.05, -0.08) * s + Vector2.from_angle(i * 0.55) * s * (0.54 - i * 0.022))
			d.linea(giro, 1.3, Color("6a4522"))
		&"pane":
			d.forma(PackedVector2Array([c + Vector2(-0.75, -0.3) * s, c + Vector2(-0.5, -0.68) * s, c + Vector2(0.0, -0.8) * s, c + Vector2(0.5, -0.68) * s, c + Vector2(0.75, -0.3) * s, c + Vector2(0.62, 0.68) * s, c + Vector2(-0.62, 0.68) * s]), Color("b8782f"), 1.2)
			d.forma(PackedVector2Array([c + Vector2(-0.52, -0.3) * s, c + Vector2(-0.3, -0.54) * s, c + Vector2(0.3, -0.54) * s, c + Vector2(0.52, -0.3) * s, c + Vector2(0.44, 0.48) * s, c + Vector2(-0.44, 0.48) * s]), Color("f3d9a0"), 0.0)
			for q: Vector2 in [Vector2(-0.18, -0.2), Vector2(0.2, 0.1), Vector2(-0.1, 0.24)]:
				d.ovale(c + q * s, s * 0.09, s * 0.06, Color("d8b06a"), 0.0, 0.0, 8)
		&"mandorla":
			for q: Vector2 in [Vector2(-0.34, 0.06), Vector2(0.36, -0.1)]:
				var p := c + q.rotated(a) * s
				var ang := a + q.x + 1.2
				_nastro(d, [p + Vector2(-0.62, 0).rotated(ang) * s, p + Vector2(-0.1, 0).rotated(ang) * s, p + Vector2(0.34, 0).rotated(ang) * s, p + Vector2(0.55, 0).rotated(ang) * s], [s * 0.02, s * 0.27, s * 0.3, s * 0.12], Color("a9683a"))
				d.linea([p + Vector2(-0.35, 0).rotated(ang) * s, p + Vector2(0.35, 0).rotated(ang) * s], 1.0, Color("7a4522"))
		&"fico":
			_nastro(d, [c + Vector2(0, -0.8) * s, c + Vector2(0, -0.35) * s, c + Vector2(0, 0.25) * s, c + Vector2(0, 0.75) * s], [s * 0.1, s * 0.3, s * 0.7, s * 0.3], Color("5e3458"))
			d.ovale(c + Vector2(0, 0.24) * s, s * 0.45, s * 0.42, Color("d9687a"), 0.0, 0.0, 14)
			for p in d.sparsi(c + Vector2(0, 0.24) * s, s * 0.3, s * 0.28, 8):
				d.ovale(p, s * 0.05, s * 0.05, Color("fbe3a0"), 0.0, 0.0, 6)
			d.linea([c + Vector2(0, -0.82) * s, c + Vector2(0.14, -1.05) * s], maxf(1.8, s * 0.14), Color("5c8f33"))
		&"noce":
			d.ovale(c, s * 0.7, s * 0.76, Color("b98a52"), 1.2, 0.0, 16)
			d.linea([c + Vector2(0, -0.76) * s, c + Vector2(0.06, 0) * s, c + Vector2(0, 0.76) * s], 1.5, Color("6a4522"))
			for x: float in [-0.34, 0.34]:
				d.linea([c + Vector2(x, -0.4) * s, c + Vector2(x * 0.6, -0.1) * s, c + Vector2(x * 1.3, 0.2) * s, c + Vector2(x * 0.8, 0.45) * s], 1.1, Color("7a5430"))
		&"mela":
			for x: float in [-0.22, 0.22]:
				d.ovale(c + Vector2(x, 0.06) * s, s * 0.56, s * 0.72, Color("e8c53a"), 1.1, -x, 14)
			d.linea([c + Vector2(0, -0.6) * s, c + Vector2(0.12, -0.95) * s], maxf(1.8, s * 0.14), Color("6a4522"))
			d.foglia(c + Vector2(0.4, -0.8) * s, s * 0.3, -0.3, Color("4f8a3a"))
		&"miele":
			d.forma(PackedVector2Array([c + Vector2(0, -0.95) * s, c + Vector2(0.45, -0.05) * s, c + Vector2(-0.45, -0.05) * s]), Color("eca51e"), 0.0)
			d.ovale(c + Vector2(0, 0.24) * s, s * 0.55, s * 0.55, Color("eca51e"), 1.2, 0.0, 16)
			d.ovale(c + Vector2(-0.18, 0.14) * s, s * 0.12, s * 0.2, Color(1, 0.96, 0.7, 0.85), 0.0, 0.3, 8)
		&"cacao":
			for q: Vector2 in [Vector2(-0.34, -0.18), Vector2(0.3, 0.2)]:
				var p := c + q * s
				d.forma(PackedVector2Array([p + Vector2(-0.45, -0.42).rotated(a - 0.2) * s, p + Vector2(0.45, -0.42).rotated(a - 0.2) * s, p + Vector2(0.45, 0.42).rotated(a - 0.2) * s, p + Vector2(-0.45, 0.42).rotated(a - 0.2) * s]), Color("5a3322"), 1.2)
				d.linea([p + Vector2(-0.3, -0.25).rotated(a - 0.2) * s, p + Vector2(0.3, -0.25).rotated(a - 0.2) * s], 1.2, Color("8a5a3e"))



## Una striscia che cambia larghezza (peperoncini, code, tentacoli): pezzi pieni e il contorno sui due lati
static func _nastro(d: DisegnoTratti, spina: Array, mezze: Array, colore: Color) -> void:
	var sinistra: Array = []
	var destra: Array = []
	for i in spina.size():
		var prima: Vector2 = spina[maxi(i - 1, 0)]
		var dopo: Vector2 = spina[mini(i + 1, spina.size() - 1)]
		var n := (dopo - prima).normalized().orthogonal() * float(mezze[i])
		sinistra.append(spina[i] + n)
		destra.append(spina[i] - n)
	for i in spina.size() - 1:
		d.forma(PackedVector2Array([sinistra[i], sinistra[i + 1], destra[i + 1], destra[i]]), colore, 0.0)
	destra.reverse()
	var giro: Array = sinistra + destra
	giro.append(giro[0])
	d.linea(giro, 1.0, Color(DisegnoTratti.INCHIOSTRO, 0.75))
