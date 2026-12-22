extends RefCounted
## Gli effetti dei gesti di casa e dell'uliveto (impasto, forno, olive, vino): a parte, per non gonfiare `effetti.gd`,
## che li chiama per ogni gesto che non tratta da sé. Usano la stessa riserva di particelle: nessun disegno in più.

## verso dove guarda la bocca del forno (la nonna ci sta davanti girata di PI + PI/6)
const FUORI_FORNO := Vector3(0.5, 0.0, 0.866)
const SPORGE := 0.2  ## m: il segno della bocca sta un poco indietro rispetto all'arco
const BOCCA_ALTA := 0.24  ## m sopra il segno della bocca: da lì il caldo scappa
const APERTO_S := 6.8  ## s, da `forno_apre` a `forno_chiude` nella clip: se lei va via prima, il fumo smette da solo
const VINO_S := 3.6  ## s, poco più di quanto versa nella clip: di solito lo ferma prima `versa_fine`
const FILO_VINO := 0.059  ## m, quanto è lungo il getto nella scena: in fondo c'è la bocca della brocca
const SCOSTATO := 0.18  ## m: lo sportello più vicino di così a dov'era aprendosi è richiuso
const IN_MANO := 0.4  ## sotto questa quota (nel gruppo del forno) è posato a terra: lei se n'è andata


## Mandata via a metà, la clip torna indietro e `forno_chiude` / `versa_fine` non arrivano: i getti seguono allora
## l'oggetto del modello. Senza la nonna (prove) valgono solo i gesti.
static func _oggetto(nome: String) -> Node3D:
	return Gioco.nonna.find_child(nome, true, false) as Node3D if Gioco.nonna else null


static func _finche_aperto(da: Vector3) -> Callable:
	var sportello := _oggetto("og_chiusino")
	if sportello == null:
		return Callable()
	return func() -> bool:
		return is_instance_valid(sportello) and sportello.position.y > IN_MANO and sportello.global_position.distance_to(da) > SCOSTATO


static func _finche_versa() -> Callable:
	var filo := _oggetto("og_getto_vino")
	if filo == null:
		return Callable()
	return func() -> bool: return is_instance_valid(filo) and filo.scale.x > 0.5


static func fai(fx: Effetti, nome: StringName, p: Vector3, terra: float) -> void:
	match nome:
		&"impasta":
			# la farina scappa di lato sotto le mani e ricade sulla spianatoia
			for lato: float in [-1.0, 1.0]:
				fx._scoppio(&"nube_farina", p + Vector3(0.11 * lato, 0.03, 0.0), 2, Vector3(0.14 * lato, 0.06, 0.02), Vector3(0.05, 0.03, 0.08), -1.0e9, 0.03, 0.55)
			fx._scoppio(&"farina", p + Vector3(0.0, 0.05, 0.0), 10, Vector3(0.0, 0.25, 0.0), Vector3(0.4, 0.2, 0.3), p.y + 0.004, 0.08, 0.7)
		&"forno_apre":
			var bocca := fx._dentro.position + fx._bocca
			var cima := bocca + Vector3(0.0, BOCCA_ALTA, 0.0) + FUORI_FORNO * SPORGE
			fx._scoppio(&"fumo_forno", cima, 10, FUORI_FORNO * 0.3 + Vector3(0.0, 0.18, 0.0), Vector3(0.1, 0.08, 0.1), -1.0e9, 0.07)
			fx._scoppio(&"scintilla", bocca + Vector3(0.0, 0.1, 0.0), 12, FUORI_FORNO * 0.45 + Vector3(0.0, 0.5, 0.0), Vector3(0.25, 0.3, 0.25), -1.0e9, 0.07, 0.8)
			fx._getto(&"fumo_forno", cima, FUORI_FORNO * 0.22 + Vector3(0.0, 0.2, 0.0), 0.08, 5.0, APERTO_S, -1.0e9, _finche_aperto(p))
		&"forno_chiude":
			fx._ferma(&"fumo_forno")
			# lo sportello spinge fuori l'ultimo sbuffo
			var cima := fx._dentro.position + fx._bocca + Vector3(0.0, BOCCA_ALTA, 0.0) + FUORI_FORNO * SPORGE
			fx._scoppio(&"fumo_forno", cima, 4, FUORI_FORNO * 0.45 + Vector3(0.0, 0.08, 0.0), Vector3(0.2, 0.08, 0.2), -1.0e9, 0.1, 0.7)
		&"olive":
			# `p` è il fondo della cesta: le olive cadono dall'alto e si fermano sul mucchio
			fx._scoppio(&"oliva", p + Vector3(0.0, 0.55, 0.0), 6, Vector3(0.0, -0.2, 0.0), Vector3(0.08, 0.25, 0.08), p.y + 0.16, 0.06)
			fx._scoppio(&"fogliolina", p + Vector3(0.0, 0.7, 0.0), 3, Vector3.ZERO, Vector3(0.25, 0.1, 0.25), p.y + 0.17, 0.08)
		&"versa_vino":
			var fondo := p.y - FILO_VINO
			fx._getto(&"filo_vino", p, Vector3(0.0, -0.3, 0.0), 0.015, 70.0, VINO_S, fondo, _finche_versa())
			fx._getto(&"goccia_vino", Vector3(p.x, fondo + 0.006, p.z), Vector3(0.0, 0.5, 0.0), 0.25, 16.0, VINO_S, fondo - 0.05, _finche_versa())
		&"versa_fine":
			# lo stesso gesto chiude anche l'acqua al pozzo: le ultime gocce solo se stava versando il vino
			if fx._ferma(&"filo_vino"):
				fx._ferma(&"goccia_vino")
				fx._scoppio(&"goccia_vino", p + Vector3(0.0, -0.01, 0.0), 4, Vector3(0.0, -0.1, 0.0), Vector3(0.04, 0.06, 0.04), p.y - FILO_VINO, 0.004)
