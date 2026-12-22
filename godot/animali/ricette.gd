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
		"coda": ["coda1", "coda2", "coda3"], "orecchie": ["orecchio_L", "orecchio_R"], "gambe": gambe,
		"centro": Vector3(0, 1.0, 0), "corpo_h": 1.0, "perno_z": 0.36, "sdraio": 0.62, "zampe_avanti": -0.05, "polo_giu": -0.35}


static func gatto() -> Dictionary:
	var gambe: Array = []
	for l: String in ["L", "R"]:
		gambe.append({"ossa": ["ant_su_" + l, "ant_giu_" + l, "ant_pie_" + l], "polo": -1.0, "fase": FASI["ant_" + l], "davanti": true})
		gambe.append({"ossa": ["post_su_" + l, "post_giu_" + l, "post_cannone_" + l, "post_pie_" + l], "polo": 1.0, "fase": FASI["post_" + l], "davanti": false})
	return {"bacino": "anca", "schiena": ["schiena", "petto"], "collo": ["collo1", "collo2"], "testa": "testa",
		"coda": ["coda1", "coda2", "coda3", "coda4"], "orecchie": ["orecchio_L", "orecchio_R"],
		"palpebre": ["palpebra_L", "palpebra_R"], "gambe": gambe,
		"centro": Vector3(0, 0.22, 0), "corpo_h": 0.22, "perno_z": 0.09, "sdraio": 0.55, "seduta": 0.7, "seduta_giu": 0.2, "polo_giu": -0.45}


static func cane() -> Dictionary:
	var gambe: Array = []
	for l: String in ["L", "R"]:
		var x := 0.085 if l == "L" else -0.085
		gambe.append({"ossa": ["FrontUpperLeg." + l, "FrontLowerLeg." + l], "punta": Vector3(x, 0.03, 0.23), "polo": -1.0, "fase": FASI["ant_" + l], "davanti": true})
		gambe.append({"ossa": ["BackLeg." + l, "BackUpperLeg." + l, "BackLowerLeg." + l], "tre": true, "punta": Vector3(x, 0.03, -0.25), "polo": 1.0, "fase": FASI["post_" + l], "davanti": false})
	return {"bacino": "Back", "schiena": ["Torso", "Torso3"], "collo": ["Neck1", "Neck2", "Neck3"], "testa": "testa",
		"coda": ["Tail1", "Tail2", "Tail3"], "orecchie": ["Ear1.L", "Ear1.R"], "gambe": gambe,
		"centro": Vector3(0, 0.38, 0), "corpo_h": 0.38, "perno_z": 0.22, "sdraio": 0.6, "seduta": 0.65, "seduta_giu": 0.2, "polo_giu": -0.45}
