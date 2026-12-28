class_name AnimalMesh
extends RefCounted
## Costruisce il corpo di un animale unendo anelli ellittici legati alle ossa.
## Anello: [centro, raggio x, raggio y, osso A, osso B, peso di B]

## Metri coperti da una ripetizione della pelle.
const TEXTURE_METERS := 1.5

var ids: Dictionary
var _skin := SurfaceTool.new()
var _hard := SurfaceTool.new()
var _sides: int
var _steps: int
var _paint: Callable


func _init(bone_ids: Dictionary, sides: int, steps: int, paint: Callable) -> void:
	ids = bone_ids
	_sides = sides
	_steps = steps
	_paint = paint
	_skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	_hard.begin(Mesh.PRIMITIVE_TRIANGLES)


## Superficie 0: pelle. Superficie 1: occhi, denti, artigli.
func finish() -> ArrayMesh:
	_skin.generate_normals()
	_skin.generate_tangents()
	_skin.index()
	_hard.generate_normals()
	var gloss := ShaderMaterial.new()
	gloss.shader = preload("res://shaders/solid.gdshader")
	_hard.set_material(gloss)
	return _hard.commit(_skin.commit())


## Lati ridotti per le parti sottili, in proporzione al dettaglio richiesto.
func thin() -> int:
	return maxi(5, _sides / 3)


func limb() -> int:
	return maxi(6, _sides - 6)


## Unisce gli anelli con curve morbide. box < 1 rende la sezione piu' squadrata;
## flat dispone gli anelli in orizzontale (arti).
func loft(keys: Array, box := 1.0, flat := false, sides := 0, steps := 0) -> void:
	var st := _skin
	sides = _sides if sides == 0 else sides
	steps = _steps if steps == 0 else steps
	var rows: Array[Array] = []
	var travelled := 0.0
	var last: Vector3 = keys[0][0]
	var widest := 0.0
	for key: Array in keys:
		widest = maxf(widest, maxf(key[1], key[2]))
	var around := maxf(1.0, roundf(TAU * widest / TEXTURE_METERS))
	for i in keys.size() - 1:
		var k0: Array = keys[maxi(i - 1, 0)]
		var k1: Array = keys[i]
		var k2: Array = keys[i + 1]
		var k3: Array = keys[mini(i + 2, keys.size() - 1)]
		for step in steps + (1 if i == keys.size() - 2 else 0):
			var t := float(step) / steps
			var center: Vector3 = k1[0].cubic_interpolate(k2[0], k0[0], k3[0], t)
			var rx := maxf(cubic_interpolate(k1[1], k2[1], k0[1], k3[1], t), 0.005)
			var ry := maxf(cubic_interpolate(k1[2], k2[2], k0[2], k3[2], t), 0.005)
			travelled += center.distance_to(last)
			last = center
			var bones := _blend(k1, k2, t)
			var row := []
			for s in sides + 1:
				var angle := TAU * float(s % sides) / sides
				var c := cos(angle)
				var up := sin(angle)
				var u := signf(c) * pow(absf(c), box) * rx
				var v := signf(up) * pow(absf(up), box) * ry
				var p := center + (Vector3(u, 0, v) if flat else Vector3(u, v, 0))
				row.append([p, Vector2(around * s / sides, travelled / TEXTURE_METERS), _paint.call(p, 0.15 if flat else up), bones])
			rows.append(row)
	for r in rows.size() - 1:
		for s in sides:
			var order := [rows[r][s], rows[r + 1][s], rows[r + 1][s + 1], rows[r][s], rows[r + 1][s + 1], rows[r][s + 1]]
			if not flat:
				order.reverse()
			for vertex: Array in order:
				st.set_uv(vertex[1])
				st.set_color(vertex[2])
				st.set_bones(vertex[3][0])
				st.set_weights(vertex[3][1])
				st.add_vertex(vertex[0])


## Miscela i pesi di due anelli consecutivi: al massimo quattro ossa.
func _blend(a: Array, b: Array, t: float) -> Array:
	var sum := {}
	for part: Array in [[a, 1.0 - t], [b, t]]:
		var key: Array = part[0]
		sum[key[3]] = sum.get(key[3], 0.0) + part[1] * (1.0 - key[5])
		sum[key[4]] = sum.get(key[4], 0.0) + part[1] * key[5]
	var bones := PackedInt32Array([0, 0, 0, 0])
	var weights := PackedFloat32Array([0, 0, 0, 0])
	var slot := 0
	for bone: String in sum:
		bones[slot] = ids[bone]
		weights[slot] = sum[bone]
		slot += 1
	return [bones, weights]


func _rigid(bone: String) -> void:
	_hard.set_bones(PackedInt32Array([ids[bone], 0, 0, 0]))
	_hard.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))


func spike(bone: String, base: Vector3, tip: Vector3, radius: float, color: Color) -> void:
	var a := tip.cross(Vector3.RIGHT if absf(tip.normalized().x) < 0.8 else Vector3.UP).normalized() * radius
	var b := tip.cross(a).normalized() * radius
	for i in 5:
		for v: Vector3 in [
			a * cos(TAU * i / 5.0) + b * sin(TAU * i / 5.0), tip, a * cos(TAU * (i + 1) / 5.0) + b * sin(TAU * (i + 1) / 5.0)]:
			_hard.set_color(color)
			_rigid(bone)
			_hard.add_vertex(base + v)


func ball(bone: String, center: Vector3, radius: float, color: Color) -> void:
	for lat in 6:
		for lon in 8:
			for corner: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
				var a: float = PI * (lat + corner[0]) / 6.0
				var b: float = TAU * ((lon + corner[1]) % 8) / 8.0
				_hard.set_color(color)
				_rigid(bone)
				_hard.add_vertex(center + Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b)) * radius)


func mouth(bone: String, height: float, outline: Array) -> void:
	for i in outline.size() - 1:
		var a: Array = outline[i]
		var b: Array = outline[i + 1]
		for v: Vector3 in [Vector3(-a[0], height, a[1]), Vector3(a[0], height, a[1]), Vector3(b[0], height, b[1]),
				Vector3(-a[0], height, a[1]), Vector3(b[0], height, b[1]), Vector3(-b[0], height, b[1])]:
			_hard.set_color(Color(0.34, 0.13, 0.12))
			_rigid(bone)
			_hard.add_vertex(v)
