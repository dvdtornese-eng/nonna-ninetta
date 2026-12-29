class_name Famiglie
extends RefCounted
## Le ricette delle particelle a colpi. Celle dell'atlante: 0-7 sbuffo, 8 goccia, 9 bagliore, 10 scheggia,
## 11 granello, 12 foglia, 13 seme, 14 anello, 15 piuma.

static var _f := {}


static func di(nome: StringName) -> Particelle.Ricetta:
	if _f.is_empty():
		_crea()
	return _f[nome]


static func _una(nome: StringName, dati: Dictionary) -> void:
	var r := Particelle.Ricetta.new()
	for k: String in dati:
		r.set(k, dati[k])
	_f[nome] = r


static func _crea() -> void:
	var bianco := Color(0.98, 0.96, 0.92)
	_una(&"farina", {"cella": 11, "vita": Vector2(0.9, 1.5), "misura": Vector2(0.02, 0.015), "colore": bianco, "gravita": 2.4, "freno": 2.2, "esce": 0.75, "sul_suolo": true})
	_una(&"nube_farina", {"cella": 0, "fotogrammi": 8, "vita": Vector2(1.0, 1.7), "misura": Vector2(0.09, 0.34), "colore": bianco, "alfa": 0.42, "gravita": 0.05, "freno": 2.5, "giro": 0.8, "entra": 0.1, "esce": 0.3})
	_una(&"verdura", {"cella": 10, "vita": Vector2(0.9, 1.6), "misura": Vector2(0.032, 0.028), "colore": Color(0.35, 0.56, 0.14), "colore2": Color(0.75, 0.72, 0.25), "gravita": 7.0, "giro": 9.0, "esce": 0.8, "sul_suolo": true})
	_una(&"pomodoro", {"cella": 10, "vita": Vector2(0.9, 1.4), "misura": Vector2(0.026, 0.022), "colore": Color(0.82, 0.16, 0.08), "colore2": Color(0.95, 0.48, 0.12), "gravita": 7.0, "giro": 9.0, "esce": 0.8, "sul_suolo": true})
	_una(&"goccia", {"cella": 8, "vita": Vector2(0.45, 0.8), "misura": Vector2(0.042, 0.032), "colore": Color(0.72, 0.86, 1.0), "alfa": 0.95, "gravita": 9.8, "modo": 4, "entra": 0.02, "esce": 0.85})
	_una(&"cerchio", {"cella": 14, "vita": Vector2(0.5, 0.8), "misura": Vector2(0.05, 0.34), "colore": Color(0.9, 0.95, 1.0), "alfa": 0.6, "modo": 2, "entra": 0.03, "esce": 0.2})
	_una(&"scintilla", {"cella": 9, "vita": Vector2(0.5, 1.3), "misura": Vector2(0.065, 0.028), "colore": Color(1.0, 0.78, 0.36), "colore2": Color(1.0, 0.4, 0.1), "gravita": -0.5, "freno": 1.4, "modo": 3, "entra": 0.02, "esce": 0.5})
	_una(&"brace", {"cella": 9, "vita": Vector2(1.5, 2.8), "misura": Vector2(0.03, 0.016), "colore": Color(1.0, 0.6, 0.2), "alfa": 0.9, "gravita": -0.2, "freno": 1.0, "modo": 1, "entra": 0.2, "esce": 0.4})
	_una(&"vapore", {"cella": 0, "fotogrammi": 8, "vita": Vector2(1.3, 2.1), "misura": Vector2(0.09, 0.45), "colore": Color(0.95, 0.96, 0.98), "alfa": 0.26, "gravita": -0.22, "freno": 0.9, "giro": 0.5, "entra": 0.25, "esce": 0.25, "vento": 0.15})
	_una(&"fumo_legna", {"cella": 0, "fotogrammi": 8, "vita": Vector2(1.4, 2.2), "misura": Vector2(0.1, 0.55), "colore": Color(0.5, 0.45, 0.42), "alfa": 0.28, "gravita": -0.25, "freno": 1.0, "giro": 0.6, "entra": 0.2, "esce": 0.3})
	_una(&"polvere", {"cella": 0, "fotogrammi": 8, "vita": Vector2(0.9, 1.5), "misura": Vector2(0.09, 0.4), "colore": Color(0.78, 0.62, 0.45), "alfa": 0.4, "gravita": 0.1, "freno": 2.2, "giro": 0.7, "entra": 0.06, "esce": 0.2, "vento": 0.4})
	_una(&"zolla", {"cella": 10, "vita": Vector2(0.8, 1.3), "misura": Vector2(0.045, 0.04), "colore": Color(0.42, 0.2, 0.1), "colore2": Color(0.6, 0.34, 0.18), "gravita": 8.0, "giro": 7.0, "esce": 0.75, "sul_suolo": true})
	_una(&"sasso", {"cella": 10, "vita": Vector2(0.5, 0.9), "misura": Vector2(0.022, 0.02), "colore": Color(0.72, 0.66, 0.56), "gravita": 8.0, "giro": 7.0, "esce": 0.75, "sul_suolo": true})
	_una(&"seme", {"cella": 13, "vita": Vector2(1.3, 1.9), "misura": Vector2(0.022, 0.022), "colore": Color(0.86, 0.72, 0.4), "gravita": 6.0, "freno": 0.6, "giro": 6.0, "esce": 0.8, "sul_suolo": true})
	_una(&"truciolo", {"cella": 10, "vita": Vector2(0.7, 1.2), "misura": Vector2(0.035, 0.03), "colore": Color(0.55, 0.36, 0.18), "colore2": Color(0.75, 0.55, 0.3), "gravita": 8.0, "giro": 10.0, "esce": 0.75, "sul_suolo": true})
	_una(&"piuma", {"cella": 15, "vita": Vector2(1.6, 2.6), "misura": Vector2(0.08, 0.08), "colore": bianco, "colore2": Color(0.86, 0.6, 0.38), "gravita": 0.45, "freno": 2.4, "giro": 2.5, "esce": 0.7, "vento": 0.3, "sul_suolo": true})
	# forno: caldo e bruno alla bocca, qualcuno già grigio
	_una(&"fumo_forno", {"cella": 0, "fotogrammi": 8, "vita": Vector2(1.9, 2.8), "misura": Vector2(0.09, 0.56), "colore": Color(0.54, 0.43, 0.34), "colore2": Color(0.7, 0.67, 0.64), "alfa": 0.42, "gravita": -0.35, "freno": 1.2, "giro": 0.5, "entra": 0.2, "esce": 0.2})
	_una(&"filo_vino", {"cella": 13, "vita": Vector2(0.1, 0.13), "misura": Vector2(0.036, 0.03), "colore": Color(0.5, 0.03, 0.09), "alfa": 0.95, "gravita": 9.8, "modo": 4, "entra": 0.01, "esce": 0.9})
	_una(&"goccia_vino", {"cella": 8, "vita": Vector2(0.25, 0.45), "misura": Vector2(0.028, 0.022), "colore": Color(0.62, 0.05, 0.12), "colore2": Color(0.4, 0.0, 0.08), "gravita": 9.8, "modo": 4, "entra": 0.01, "esce": 0.8})
	_una(&"oliva", {"cella": 13, "vita": Vector2(0.9, 1.3), "misura": Vector2(0.046, 0.046), "colore": Color(0.52, 0.56, 0.17), "colore2": Color(0.45, 0.22, 0.33), "gravita": 5.0, "freno": 0.8, "giro": 1.0, "esce": 0.8, "sul_suolo": true})
	_una(&"fogliolina", {"cella": 12, "vita": Vector2(1.8, 2.6), "misura": Vector2(0.05, 0.05), "colore": Color(0.48, 0.6, 0.3), "colore2": Color(0.68, 0.74, 0.54), "gravita": 0.9, "freno": 2.2, "giro": 3.0, "esce": 0.7, "vento": 0.25, "sul_suolo": true})
