extends GutTest
## Difetto aperto (cucina): tagliando carne, pesce, frutta, pasta o biscotti si vede un ortaggio (o un aglio).
## I testi sono quelli veri del ricettario; verde quando nessuno di questi passi mostra più un ortaggio.

const ORTAGGI_VERI: Array[StringName] = [&"cipolla", &"pomodoro", &"zucchina", &"aglio", &"cicoria", &"carota", &"patata", &"peperone", &"melanzana", &"ortaggio"]

## [testo del passo, titolo, ingredienti della ricetta]
const CASI := [
	["Tagliate il baccalà a pezzi larghi come la palma della mano e infarinateli.", "Baccalà alla fiorentina", "baccalà, farina, olio, aglio"],
	["Pulite i funghi, lavateli e tagliateli a fette sottili.", "Funghi in umido", "funghi, olio, aglio, nepitella"],
	["Sbuccia le mele e tagliale in otto spicchi.", "Torta di mele", "mele, farina, zucchero, uova"],
	["Avvolgi la sfoglia in un canovaccio. Quando è asciutta, tagliala.", "Tagliatelle verdi", "farina, uova, spinaci"],
	["Il giorno dopo taglia i biscotti larghi un centimetro e mezzo.", "Biscotti teneri", "farina, zucchero, mandorle"],
	["Togliete il collo e le zampe al pollo e tagliatelo a pezzi grossi.", "Pollo alla marengo", "pollo, olio, aglio, pomodoro"],
]


func test_non_si_taglia_un_ortaggio_al_posto_di_altro() -> void:
	for c: Array in CASI:
		var forma: StringName = (load("res://cucina/gesti/taglia.gd") as GDScript).call(&"di_che_cosa", c[0], c[1], c[2])
		assert_false(ORTAGGI_VERI.has(forma), "%s: si vede «%s»" % [c[1], forma])
