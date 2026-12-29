class_name Ricette
extends RefCounted
## Le ossa di ogni quadrupede, per `Quadrupede`. Fasi del passo: posteriore sinistra, anteriore sinistra,
## posteriore destra, anteriore destra (l'ordine di chi cammina al passo).

const FASI := {"post_L": 0.0, "ant_L": 0.25, "post_R": 0.5, "ant_R": 0.75}


static func asino() -> Dictionary:
	var gambe: Array = []
	for l: String in ["L", "R"]:
		gambe.append({"ossa": ["ant_su_" + l, "ant_giu_" + l, "ant_pie_" + l], "polo": 1.0, "fase": FASI["ant_" + l], "davanti": true})
		gambe.append({"ossa": ["post_su_" + l, "post_giu_" + l, "post_cannone_" + l, "post_pie_" + l], "polo": 1.0, "fase": FASI["post_" + l], "davanti": false})
	return {"bacino": "anca", "schiena": ["schiena", "petto"], "collo": ["collo1", "collo2"], "testa": "testa",
		"mascella": "mascella", "coda": ["coda1", "coda2", "coda3"], "orecchie": ["orecchio_L", "orecchio_R"], "gambe": gambe,
		# l'asino non si sdraia né si siede: se mai lo farà servono i posti «sdraiato_*» e «seduto_*» come cane e gatto
		"centro": Vector3(0, 1.0, 0), "corpo_h": 1.0, "perno_z": 0.36, "collo_pesi": [0.8, 0.2], "elastiche": 0.07, "giu_max": 0.04,
		# il suo prato è in pendenza
		"segue_pendio": true}


static func gatto() -> Dictionary:
	var gambe: Array = []
	for l: String in ["L", "R"]:
		gambe.append({"ossa": ["ant_su_" + l, "ant_giu_" + l, "ant_pie_" + l], "polo": -1.0, "fase": FASI["ant_" + l], "davanti": true})
		gambe.append({"ossa": ["post_su_" + l, "post_giu_" + l, "post_cannone_" + l, "post_pie_" + l], "polo": 1.0, "fase": FASI["post_" + l], "davanti": false})
	return {"bacino": "anca", "schiena": ["schiena", "petto"], "collo": ["collo1", "collo2"], "testa": "testa",
		"coda": ["coda1", "coda2", "coda3", "coda4"], "orecchie": ["orecchio_L", "orecchio_R"],
		"palpebre": ["palpebra_L", "palpebra_R"], "gambe": gambe, "coda_min": 0.035, "muso": Vector3(0, -0.015, 0.09), "inchino": Vector2(0.34, 0.5),
		"centro": Vector3(0, 0.22, 0), "corpo_h": 0.22, "perno_z": 0.09, "sdraio": 0.57, "seduta": 0.7, "seduta_giu": 0.06,
		# a pagnotta: piedi davanti che spuntano dal petto, dietro raccolti lungo i fianchi
		"sdraiato_davanti": Vector3(0.9, 0.015, 0.045), "raccolto_davanti": Vector3(0.55, 0.012, 0.025),
		"sdraiato_dietro": Vector3(1.35, 0.016, 0.075), "seduto_davanti": Vector3(1.0, 0.022, 0.012),
		"seduto_dietro": Vector3(1.4, 0.016, 0.17), "piega_a_terra": 1.1, "curva": 0.38,
		"polo_sdraiato_davanti": Vector3(0.45, -0.3, -1.0), "polo_sdraiato_dietro": Vector3(0.7, 0.35, 1.0)}


static func cane() -> Dictionary:
	var gambe: Array = []
	for l: String in ["L", "R"]:
		var x := 0.085 if l == "L" else -0.085
		gambe.append({"ossa": ["FrontUpperLeg." + l, "FrontLowerLeg." + l, "FrontPaw." + l], "polo": -1.0, "fase": FASI["ant_" + l], "davanti": true})
		gambe.append({"ossa": ["BackLeg." + l, "BackUpperLeg." + l, "BackLowerLeg." + l], "tre": true, "punta": Vector3(x, 0.03, -0.25), "polo": 1.0, "fase": FASI["post_" + l], "davanti": false})
	return {"bacino": "Back", "schiena": ["Torso", "Torso3"], "collo": ["Neck1", "Neck2", "Neck3"], "testa": "testa",
		"coda": ["Tail1", "Tail2", "Tail3"], "orecchie": ["Ear1.L", "Ear1.R"], "gambe": gambe, "coda_min": 0.07,
		"centro": Vector3(0, 0.38, 0), "corpo_h": 0.38, "perno_z": 0.22, "sdraio": 0.72, "sdraio_becco": 0.13,
		"seduta": 0.82, "seduta_giu": 0.05,
		# steso da sfinge: le zampe davanti lunghe sul selciato (il piede si piega al polso, «polso_a_terra»), quelle
		# dietro ripiegate di fianco alle cosce
		"sdraiato_davanti": Vector3(1.05, 0.03, 0.1), "sdraiato_dietro": Vector3(1.3, 0.01, 0.18), "polso_a_terra": 1.4,
		"muso": Vector3(0, -0.02, 0.15), "inchino": Vector2(0.46, 0.55),
		"seduto_davanti": Vector3(1.0, 0.095, -0.015), "seduto_dietro": Vector3(1.45, 0.012, 0.27), "piega_a_terra": 1.25,
		"polo_sdraiato_davanti": Vector3(0.4, -0.15, -1.0), "polo_sdraiato_dietro": Vector3(1.0, -0.1, 0.9)}
