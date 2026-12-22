class_name ManiCasa
extends RefCounted
## I posti dei gesti fatti da chi gioca (reparto cucina): spianatoia, tagliere, pentola.
## Coordinate locali della casa; +z del segno = davanti della nonna (verso il piano di lavoro).

## nome -> {dove: il piano su cui si lavora, luogo: dove sta la nonna, occhio: camera rispetto al punto}
const POSTI := {
	&"SPIANATOIA": {"dove": Vector3(0.0, 0.845, 0.4), "luogo": &"tavola", "occhio": Vector3(-0.3, 0.68, -0.6)},
	&"TAGLIERE": {"dove": Vector3(-0.5, 0.872, 0.33), "luogo": &"tagliere", "occhio": Vector3(0.22, 0.58, -0.52)},
	&"PENTOLA": {"dove": Vector3(0.1, 0.755, -2.25), "luogo": &"focolare", "occhio": Vector3(0.48, 0.66, 0.42)},
}
## gruppi di oggetti che si possono togliere (nomi dei nodi del modello)
const OGGETTI := {&"panini": ["panino_tonno", "panino_pesto"], &"ciotola": ["ciotola"], &"tagliere": ["tagliere", "carved_wooden_plate"],
	&"pentola": ["pentola_fuoco"]}
## che cosa ingombra ogni posto
const INGOMBRI := {&"SPIANATOIA": [&"panini", &"ciotola", &"tagliere"], &"TAGLIERE": [&"panini", &"ciotola"], &"PENTOLA": []}


## A quale gruppo appartiene un nodo del modello (&"" = sta fermo e si unisce alla stanza)
static func gruppo_di(nodo: Node, radice: Node) -> StringName:
	var n := nodo
	while n != null and n != radice:
		for g: StringName in OGGETTI:
			if str(n.name) in (OGGETTI[g] as Array):
				return g
		n = n.get_parent()
	return &""


## La spianatoia: una tavola chiara di legno, sempre sul tavolo, con venature, tagli e farina
static func spianatoia(materiale: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = Vector3(0.62, 0.022, 0.42)
	var n := MeshInstance3D.new()
	n.name = "Spianatoia"
	n.mesh = box
	n.material_override = materiale
	n.position = (POSTI[&"SPIANATOIA"].dove as Vector3) - Vector3(0.0, 0.012, 0.0)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n
