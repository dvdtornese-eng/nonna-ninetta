class_name RivaMare
extends RefCounted
## La linea di riva vera: dove la scogliera (e la costa lontana della terra) taglia il piano dell'acqua, più gli
## scogli in mare. Ne esce la mappa «quanto dista l'acqua da qui alla roccia», cotta in `riva.res` da `cuoci_riva.tscn`
## (si rifà se cambiano scogliera, costa lontana o scogli): lo shader ci legge fondale e schiuma.

const RETT := Rect2(-180.0, 28.0, 370.0, 64.0)  ## x, z coperti dalla mappa, metri
const PASSO := 0.5  ## lato di una cella
const PASSO_LINEA := 0.25  ## colonne della linea di riva
const DISTANZA_MASSIMA := 32.0  ## metri: il bianco pieno della mappa
const FILE := "res://mondo/mare/riva.res"


## Le maglie che fanno la riva, dentro un nodo «Terra» già montato. La scogliera arriva spezzata a riquadri
## («Scogliera_x_z», vedi `terra.gd`): si prendono tutti, sennò la schiuma perde la costa vera
static func maglie(terra: Node) -> Array[MeshInstance3D]:
	var v: Array[MeshInstance3D] = []
	for n: Node in terra.find_children("*", "MeshInstance3D", true, false):
		var nome := String(n.name)
		if (nome == "CostaLontana" or nome == "scogliera" or nome.begins_with("Scogliera_")) and not n.is_queued_for_deletion():
			v.append(n as MeshInstance3D)
	return v


## La z più al largo della riva per ogni colonna di RETT (la scogliera è una parete: la riva è una linea z(x)).
## Dove non passa nessuna parete si interpola fra le colonne vicine.
static func linea(maglie_riva: Array[MeshInstance3D]) -> PackedFloat32Array:
	var n := int(RETT.size.x / PASSO_LINEA) + 1
	var z := PackedFloat32Array()
	z.resize(n)
	z.fill(-INF)
	var y0 := Quote.MARE_Y
	for mi in maglie_riva:
		var xf := mi.global_transform
		for s in mi.mesh.get_surface_count():
			var dati := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = dati[Mesh.ARRAY_INDEX] if dati[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var quanti := idx.size() if not idx.is_empty() else v.size()
			for t in range(0, quanti, 3):
				var taglio: Array[Vector3] = []
				for e in 3:
					var p := xf * v[idx[t + e] if not idx.is_empty() else t + e]
					var q := xf * v[idx[t + (e + 1) % 3] if not idx.is_empty() else t + (e + 1) % 3]
					if (p.y - y0) * (q.y - y0) < 0.0:
						taglio.append(p.lerp(q, (y0 - p.y) / (q.y - p.y)))
				if taglio.size() == 2:
					_segna(z, taglio[0], taglio[1])
	_riempi(z)
	return z


static func _segna(z: PackedFloat32Array, a: Vector3, b: Vector3) -> void:
	if a.x > b.x:
		var c := a
		a = b
		b = c
	var da := maxi(0, ceili((a.x - RETT.position.x) / PASSO_LINEA))
	var fino := mini(z.size() - 1, floori((b.x - RETT.position.x) / PASSO_LINEA))
	for i in range(da, fino + 1):
		var x := RETT.position.x + i * PASSO_LINEA
		z[i] = maxf(z[i], lerpf(a.z, b.z, 0.0 if b.x == a.x else (x - a.x) / (b.x - a.x)))


static func _riempi(z: PackedFloat32Array) -> void:
	var ultimo := -1
	for i in z.size():
		if z[i] == -INF:
			continue
		if ultimo < 0:
			for k in i:
				z[k] = z[i]
		else:
			for k in range(ultimo + 1, i):
				z[k] = lerpf(z[ultimo], z[i], float(k - ultimo) / (i - ultimo))
		ultimo = i
	for k in range(maxi(ultimo, 0) + 1, z.size()):
		z[k] = z[ultimo] if ultimo >= 0 else Quote.COSTA_Z


## La mappa: per ogni cella la distanza dalla roccia più vicina (riva o scoglio), 0 dove è terra
static func distanze(z: PackedFloat32Array, scogli: Array) -> Image:
	var nx := int(RETT.size.x / PASSO)
	var nz := int(RETT.size.y / PASSO)
	var px := PackedByteArray()
	px.resize(nx * nz)
	for k in nz:
		var pz := RETT.position.y + (k + 0.5) * PASSO
		for i in nx:
			var x := RETT.position.x + (i + 0.5) * PASSO
			var d := _dalla_linea(z, x, pz)
			for s: Array in scogli:
				d = minf(d, maxf(0.0, Vector2(x - s[0], pz - s[1]).length() - s[2]))
			px[k * nx + i] = roundi(minf(d / DISTANZA_MASSIMA, 1.0) * 255.0)
	return Image.create_from_data(nx, nz, false, Image.FORMAT_L8, px)


## Distanza vera dalla linea: si allarga a destra e a sinistra finché lo scarto laterale da solo è già più lungo
static func _dalla_linea(z: PackedFloat32Array, x: float, pz: float) -> float:
	var c := clampi(roundi((x - RETT.position.x) / PASSO_LINEA), 0, z.size() - 1)
	var meglio := minf(maxf(0.0, pz - z[c]), DISTANZA_MASSIMA)
	var o := 1
	while o * PASSO_LINEA < meglio:
		var dx := o * PASSO_LINEA
		for i: int in [c - o, c + o]:
			if i >= 0 and i < z.size():
				var dz := maxf(0.0, pz - z[i])
				meglio = minf(meglio, sqrt(dx * dx + dz * dz))
		o += 1
	return meglio
