class_name Modelli
extends RefCounted
## Carica i modelli degli animali (animali/modelli/, rifatti da strumenti/modella.py), dà il manto alle galline e in
## qualità leggera carica le maglie «-leggera», fatte dallo stesso strumento.


static func scena(nome: String) -> Node3D:
	var coda := "-leggera" if Preferenze.leggera() else ""
	return (load("res://animali/modelli/%s%s.glb" % [nome, coda]) as PackedScene).instantiate() as Node3D


## Resta per chi popola l'aia (animali.gd): le maglie nascono già nel tetto, qui non si taglia più niente (la
## semplificazione automatica staccava le creste e bucava le zampe)
static func snellisci(n: Node3D, _chiave: String, _massimo: int) -> Node3D:
	return n


static func _maglia(n: Node) -> MeshInstance3D:
	return n.find_children("*", "MeshInstance3D", true, false)[0]


static func cane() -> Node3D:
	return scena("cane")


static var _manti := {}


## Una maglia sola per tutte le galline (così tiene i suoi livelli di dettaglio): il manto è un colore del materiale
static func gallina(manto: Color, coda: Color) -> Node3D:
	var n := scena("gallina")
	var m := _maglia(n)
	var chiave := manto.to_html() + coda.to_html()
	if not _manti.has(chiave):
		var mio := m.mesh.surface_get_material(0).duplicate() as ShaderMaterial
		mio.set_shader_parameter(&"a_manto", true)
		mio.set_shader_parameter(&"manto", manto)
		mio.set_shader_parameter(&"coda", coda)
		_manti[chiave] = mio
	m.set_surface_override_material(0, _manti[chiave])
	return n
