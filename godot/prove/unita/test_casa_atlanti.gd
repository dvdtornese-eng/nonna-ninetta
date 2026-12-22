extends GutTest
## Nessuna tessitura dei modelli oltre 2048 pixel: a 4096 una sola pesa 21 MB in memoria video, e il tetto è 96.

const MASSIMO := 2048
const CARTELLA := "res://modelli/tex"


func test_nessuna_tessitura_oltre_il_massimo() -> void:
	var viste := 0
	for nome: String in DirAccess.get_files_at(CARTELLA):
		if not nome.ends_with(".ktx2"):
			continue
		var testa := FileAccess.get_file_as_bytes(CARTELLA.path_join(nome)).slice(0, 28)
		var lato := maxi(testa.decode_u32(20), testa.decode_u32(24))
		assert_lte(lato, MASSIMO, "%s: rilanciare node casa/strumenti/riduci_atlanti.mjs" % nome)
		viste += 1
	assert_gt(viste, 0, "le tessiture ci sono")
