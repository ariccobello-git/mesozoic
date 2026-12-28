class_name Dinosaur
extends Node3D
## Tyrannosaurus rex generato da codice: una sola mesh con scheletro e andatura procedurale.
## Avanti = -Z, unita' in metri. Lunghezza circa 12 m, anca a circa 3,2 m.

const LOD_DISTANCE := 18.0
const SHADOW_DISTANCE := 40.0
## Metri coperti da una ripetizione della pelle.
const TEXTURE_METERS := 1.5
const WALK_SPEED := 2.2
const RUN_SPEED := 6.0
const LEG_LENGTH := 3.0

## Nome osso: [genitore, posizione globale a riposo]
const BONES := {
	"hips": ["", Vector3(0, 3.2, 0)],
	"chest": ["hips", Vector3(0, 3.3, -1.3)],
	"neck": ["chest", Vector3(0, 3.6, -2.5)],
	"head": ["neck", Vector3(0, 4.35, -3.3)],
	"jaw": ["head", Vector3(0, 4.15, -3.45)],
	"tail1": ["hips", Vector3(0, 3.25, 1.1)],
	"tail2": ["tail1", Vector3(0, 3.2, 2.7)],
	"tail3": ["tail2", Vector3(0, 3.15, 4.3)],
	"thigh_l": ["hips", Vector3(-0.62, 3.0, 0.0)],
	"shin_l": ["thigh_l", Vector3(-0.72, 1.85, -0.65)],
	"foot_l": ["shin_l", Vector3(-0.72, 0.85, 0.35)],
	"thigh_r": ["hips", Vector3(0.62, 3.0, 0.0)],
	"shin_r": ["thigh_r", Vector3(0.72, 1.85, -0.65)],
	"foot_r": ["shin_r", Vector3(0.72, 0.85, 0.35)],
}

static var _near: ArrayMesh
static var _far: ArrayMesh

var speed := 0.0
var _near_material: ShaderMaterial
var _far_material: ShaderMaterial
var _shadow_material: ShaderMaterial
var _phase := 0.0
var _roar := 0.0
var _time := randf() * 10.0
var _skeleton: Skeleton3D
var _ids := {}


func _ready() -> void:
	_skeleton = Skeleton3D.new()
	add_child(_skeleton)
	for bone: String in BONES:
		var id := _skeleton.add_bone(bone)
		_ids[bone] = id
		var origin: Vector3 = BONES[bone][1]
		var parent: String = BONES[bone][0]
		if parent != "":
			_skeleton.set_bone_parent(id, _ids[parent])
			origin -= BONES[parent][1]
		_skeleton.set_bone_rest(id, Transform3D(Basis.IDENTITY, origin))
	_skeleton.reset_bone_poses()
	if _near == null:
		_near = _build_mesh(_ids, 22, 3)
		_far = _build_mesh(_ids, 10, 2)
	var skin := _skeleton.create_skin_from_rest_transforms()
	_near_material = _shaded(preload("res://shaders/skin.gdshader"))
	_near_material.set_shader_parameter("relief", preload("res://textures/skin_normal.png"))
	_far_material = _shaded(preload("res://shaders/solid.gdshader"))
	_far_material.set_shader_parameter("use_shade", 1.0)
	_shadow_material = ShaderMaterial.new()
	_shadow_material.shader = preload("res://shaders/shadow.gdshader")
	_add_body(_near, skin, 0.0, LOD_DISTANCE).set_surface_override_material(0, _near_material)
	_add_body(_far, skin, LOD_DISTANCE, 0.0).set_surface_override_material(0, _far_material)
	_add_body(_far, skin, 0.0, SHADOW_DISTANCE).material_override = _shadow_material


func _shaded(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("albedo", preload("res://textures/skin.png"))
	return material


func _add_body(mesh: ArrayMesh, skin: Skin, from: float, to: float) -> MeshInstance3D:
	var body := MeshInstance3D.new()
	body.mesh = mesh
	body.skin = skin
	body.visibility_range_begin = from
	body.visibility_range_end = to
	_skeleton.add_child(body)
	body.skeleton = NodePath("..")
	return body


## Appoggia l'animale al terreno: quota e piano servono alle ombre.
func set_ground(world: World) -> void:
	position.y = world.height(position.x, position.z)
	_shadow_material.set_shader_parameter("plane", world.plane(position.x, position.z))
	for material: ShaderMaterial in [_near_material, _far_material]:
		material.set_shader_parameter("ground", position.y)
		material.set_shader_parameter("shade", world.shade)


func roar() -> void:
	if _roar <= 0.0:
		_roar = 1.6


func is_roaring() -> bool:
	return _roar > 0.0


func _process(delta: float) -> void:
	_time += delta
	_roar = maxf(_roar - delta, 0.0)
	# Il passo segue la velocita' reale, cosi' i piedi non scivolano sul terreno.
	var pace := speed / scale.x
	var gait := clampf(pace / WALK_SPEED, 0.0, 1.0)
	var stride := 0.42 * gait + clampf((pace - WALK_SPEED) / RUN_SPEED, 0.0, 1.0) * 0.25
	if stride > 0.01:
		_phase = fmod(_phase + pace * delta * PI / (2.0 * LEG_LENGTH * sin(stride)), TAU)
	_leg("l", _phase, stride)
	_leg("r", _phase + PI, stride)
	var bob := absf(sin(_phase)) * 0.12 * gait
	_skeleton.set_bone_pose_position(_ids["hips"], BONES["hips"][1] + Vector3(0, bob - 0.06 * gait, 0))
	var breath := sin(_time * 1.6) * 0.02
	var sway := sin(_phase) * 0.09 * gait + sin(_time * 0.7) * 0.05
	_turn("chest", Vector3(breath, -sway * 0.5, 0))
	for i in 3:
		var lag := float(i) * 0.7
		_turn("tail%d" % (i + 1), Vector3(sin(_time * 0.9 - lag) * 0.03, sin(_phase - lag) * 0.12 * gait + sin(_time * 0.7 - lag) * 0.08, 0))
	var open := sin(clampf(_roar / 1.6, 0.0, 1.0) * PI)
	_turn("neck", Vector3(breath + open * 0.22, sway * 0.5, 0))
	_turn("head", Vector3(-breath + open * 0.12, sway * 0.5, 0))
	_turn("jaw", Vector3(-0.05 - open * 0.55, 0, 0))


func _leg(side: String, phase: float, stride: float) -> void:
	var swing := sin(phase) * stride
	var lift := maxf(cos(phase), 0.0) * stride
	_turn("thigh_" + side, Vector3(swing + lift * 0.5, 0, 0))
	_turn("shin_" + side, Vector3(-lift * 1.3, 0, 0))
	_turn("foot_" + side, Vector3(-swing + lift * 0.8, 0, 0))


func _turn(bone: String, euler: Vector3) -> void:
	_skeleton.set_bone_pose_rotation(_ids[bone], Quaternion.from_euler(euler))


# --- Costruzione della mesh -------------------------------------------------

## Anello: [centro, raggio x, raggio y, osso A, osso B, peso di B]
static func _build_mesh(ids: Dictionary, sides: int, steps: int) -> ArrayMesh:
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hard := SurfaceTool.new()
	hard.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Tronco, coda e collo
	_loft(skin, ids, [
		[Vector3(0, 3.2, 6.9), 0.02, 0.02, "tail3", "tail3", 0.0],
		[Vector3(0, 3.18, 5.8), 0.11, 0.13, "tail3", "tail3", 0.0],
		[Vector3(0, 3.17, 4.7), 0.19, 0.25, "tail3", "tail2", 0.3],
		[Vector3(0, 3.17, 3.7), 0.29, 0.38, "tail2", "tail3", 0.2],
		[Vector3(0, 3.17, 2.7), 0.43, 0.55, "tail2", "tail1", 0.4],
		[Vector3(0, 3.16, 1.8), 0.6, 0.76, "tail1", "tail2", 0.1],
		[Vector3(0, 3.17, 1.0), 0.72, 0.93, "tail1", "hips", 0.5],
		[Vector3(0, 3.2, 0.3), 0.78, 1.0, "hips", "tail1", 0.1],
		[Vector3(0, 3.12, -0.5), 0.92, 1.1, "hips", "chest", 0.3],
		[Vector3(0, 3.06, -1.2), 0.98, 1.13, "chest", "hips", 0.35],
		[Vector3(0, 3.14, -1.8), 0.88, 1.0, "chest", "hips", 0.05],
		[Vector3(0, 3.36, -2.3), 0.68, 0.84, "chest", "neck", 0.4],
		[Vector3(0, 3.76, -2.66), 0.52, 0.66, "neck", "chest", 0.2],
		[Vector3(0, 4.14, -2.92), 0.47, 0.54, "neck", "head", 0.2],
		[Vector3(0, 4.4, -3.2), 0.46, 0.46, "head", "neck", 0.3],
		[Vector3(0, 4.46, -3.5), 0.4, 0.38, "head", "head", 0.0],
	], sides, steps)
	# Cranio alto e muso profondo, con sezione quasi rettangolare
	_loft(skin, ids, [
		[Vector3(0, 4.5, -3.05), 0.2, 0.2, "head", "head", 0.0],
		[Vector3(0, 4.52, -3.25), 0.5, 0.42, "head", "head", 0.0],
		[Vector3(0, 4.52, -3.55), 0.57, 0.47, "head", "head", 0.0],
		[Vector3(0, 4.52, -3.85), 0.47, 0.44, "head", "head", 0.0],
		[Vector3(0, 4.47, -4.15), 0.33, 0.39, "head", "head", 0.0],
		[Vector3(0, 4.42, -4.5), 0.29, 0.34, "head", "head", 0.0],
		[Vector3(0, 4.36, -4.82), 0.25, 0.27, "head", "head", 0.0],
		[Vector3(0, 4.3, -5.02), 0.16, 0.16, "head", "head", 0.0],
		[Vector3(0, 4.26, -5.08), 0.03, 0.03, "head", "head", 0.0],
	], sides, steps, 0.72)
	_loft(skin, ids, [
		[Vector3(0, 4.12, -3.15), 0.2, 0.12, "jaw", "head", 0.5],
		[Vector3(0, 4.07, -3.4), 0.46, 0.22, "jaw", "head", 0.2],
		[Vector3(0, 4.03, -3.8), 0.42, 0.2, "jaw", "jaw", 0.0],
		[Vector3(0, 4.0, -4.3), 0.28, 0.15, "jaw", "jaw", 0.0],
		[Vector3(0, 4.0, -4.7), 0.22, 0.12, "jaw", "jaw", 0.0],
		[Vector3(0, 4.03, -4.92), 0.05, 0.05, "jaw", "jaw", 0.0],
	], sides, steps, 0.75)
	for side: float in [-1.0, 1.0]:
		var s := "_l" if side < 0.0 else "_r"
		var x := side * 0.72
		_loft(skin, ids, [
			[Vector3(side * 0.42, 4.0, 0.12), 0.05, 0.1, "hips", "hips", 0.0],
			[Vector3(side * 0.56, 3.7, 0.08), 0.32, 0.6, "hips", "thigh" + s, 0.3],
			[Vector3(side * 0.68, 3.15, 0.02), 0.46, 0.86, "thigh" + s, "hips", 0.3],
			[Vector3(x, 2.6, -0.2), 0.42, 0.72, "thigh" + s, "thigh" + s, 0.0],
			[Vector3(x, 2.1, -0.48), 0.29, 0.46, "thigh" + s, "shin" + s, 0.25],
			[Vector3(x, 1.75, -0.46), 0.25, 0.4, "shin" + s, "thigh" + s, 0.25],
			[Vector3(x, 1.35, -0.12), 0.19, 0.28, "shin" + s, "shin" + s, 0.0],
			[Vector3(x, 0.95, 0.28), 0.13, 0.17, "shin" + s, "foot" + s, 0.4],
			[Vector3(x, 0.55, 0.16), 0.13, 0.14, "foot" + s, "shin" + s, 0.1],
			[Vector3(x, 0.2, -0.02), 0.17, 0.2, "foot" + s, "foot" + s, 0.0],
			[Vector3(x, 0.02, -0.05), 0.15, 0.18, "foot" + s, "foot" + s, 0.0],
		], maxi(8, sides - 6), steps, 1.0, true)
		for toe: float in [-0.5, 0.0, 0.5]:
			var dir := Vector3(sin(toe), 0, -cos(toe))
			var reach := 0.92 if toe == 0.0 else 0.76
			var base := Vector3(x, 0.13, -0.05)
			_loft(skin, ids, [
				[base, 0.12, 0.13, "foot" + s, "foot" + s, 0.0],
				[base + dir * reach * 0.3, 0.12, 0.12, "foot" + s, "foot" + s, 0.0],
				[base + dir * reach * 0.5 - Vector3(0, 0.03, 0), 0.09, 0.09, "foot" + s, "foot" + s, 0.0],
				[base + dir * reach * 0.72 - Vector3(0, 0.03, 0), 0.1, 0.09, "foot" + s, "foot" + s, 0.0],
				[base + dir * reach * 0.86 - Vector3(0, 0.05, 0), 0.04, 0.04, "foot" + s, "foot" + s, 0.0],
			], 8, 2)
			_spike(hard, ids["foot" + s], base + dir * reach * 0.78, dir * 0.3 - Vector3(0, 0.11, 0), 0.055, Color(0.07, 0.06, 0.05))
		# Braccio corto con due dita
		_loft(skin, ids, [
			[Vector3(side * 0.52, 2.72, -2.02), 0.06, 0.08, "chest", "chest", 0.0],
			[Vector3(side * 0.62, 2.6, -2.02), 0.14, 0.17, "chest", "chest", 0.0],
			[Vector3(side * 0.66, 2.36, -1.96), 0.09, 0.11, "chest", "chest", 0.0],
			[Vector3(side * 0.65, 2.22, -2.1), 0.07, 0.09, "chest", "chest", 0.0],
			[Vector3(side * 0.62, 2.08, -2.26), 0.05, 0.05, "chest", "chest", 0.0],
		], 8, 2, 1.0, true)
		for finger: float in [-0.04, 0.05]:
			_spike(hard, ids["chest"], Vector3(side * 0.62 + finger, 2.12, -2.24), Vector3(0, -0.17, -0.1), 0.03, Color(0.09, 0.07, 0.06))
		# Arcata sopra l'occhio, occhio, narice
		_loft(skin, ids, [
			[Vector3(side * 0.3, 4.84, -3.5), 0.04, 0.03, "head", "head", 0.0],
			[Vector3(side * 0.36, 4.87, -3.7), 0.1, 0.08, "head", "head", 0.0],
			[Vector3(side * 0.32, 4.85, -3.9), 0.09, 0.09, "head", "head", 0.0],
			[Vector3(side * 0.22, 4.76, -4.2), 0.03, 0.03, "head", "head", 0.0],
		], 8, 2)
		_ball(hard, ids["head"], Vector3(side * 0.4, 4.7, -3.82), 0.075, Color(0.75, 0.42, 0.07))
		_ball(hard, ids["head"], Vector3(side * 0.452, 4.703, -3.845), 0.034, Color(0.01, 0.01, 0.01))
		_ball(hard, ids["head"], Vector3(side * 0.14, 4.46, -4.99), 0.03, Color(0.03, 0.02, 0.02))
		# Denti nascosti dalle labbra a bocca chiusa
		for i in 10:
			var k := float(i) / 9.0
			var size := 0.13 + 0.07 * sin(k * PI * 1.3 + 0.4)
			_spike(hard, ids["head"], Vector3(side * lerpf(0.33, 0.13, k * k), 4.16, lerpf(-3.8, -4.93, k)), Vector3(0, -size, 0.03), 0.032, Color(0.62, 0.54, 0.38))
			_spike(hard, ids["jaw"], Vector3(side * lerpf(0.3, 0.1, k * k), 4.12, lerpf(-3.82, -4.8, k)), Vector3(0, size * 0.75, 0.02), 0.028, Color(0.62, 0.54, 0.38))
	# Interno della bocca e lingua
	for part: Array in [["head", 4.155, 0.0], ["jaw", 4.165, 0.03]]:
		_mouth(hard, ids[part[0]], part[1])
	skin.generate_normals()
	skin.generate_tangents()
	skin.index()
	hard.generate_normals()
	var gloss := ShaderMaterial.new()
	gloss.shader = preload("res://shaders/solid.gdshader")
	hard.set_material(gloss)
	return hard.commit(skin.commit())


## Unisce gli anelli con curve morbide. box < 1 rende la sezione piu' squadrata;
## flat dispone gli anelli in orizzontale (arti).
static func _loft(st: SurfaceTool, ids: Dictionary, keys: Array, sides: int, steps: int, box := 1.0, flat := false) -> void:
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
			var bones := _blend(ids, k1, k2, t)
			var row := []
			for s in sides + 1:
				var angle := TAU * float(s % sides) / sides
				var c := cos(angle)
				var up := sin(angle)
				var u := signf(c) * pow(absf(c), box) * rx
				var v := signf(up) * pow(absf(up), box) * ry
				var p := center + (Vector3(u, 0, v) if flat else Vector3(u, v, 0))
				row.append([p, Vector2(around * s / sides, travelled / TEXTURE_METERS), _skin_color(p, 0.15 if flat else up), bones])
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
static func _blend(ids: Dictionary, a: Array, b: Array, t: float) -> Array:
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


static func _skin_color(p: Vector3, up: float) -> Color:
	var back := Color(0.17, 0.14, 0.11)
	var flank := Color(0.5, 0.4, 0.28)
	var under := Color(0.74, 0.65, 0.5)
	var c := flank.lerp(back, smoothstep(0.05, 0.75, up)) if up > 0.0 else flank.lerp(under, smoothstep(0.15, 0.9, -up))
	var stripe := smoothstep(0.1, 0.9, sin(p.z * 4.6 + sin(p.y * 3.1) * 1.1 + sin(p.z * 1.7)))
	c = c.lerp(back, stripe * 0.85 * smoothstep(-0.35, 0.3, up))
	# Zampe piu' scure e sporche verso il basso
	return c.lerp(Color(0.2, 0.17, 0.13), smoothstep(1.6, 0.3, p.y) * 0.75)


static func _rigid(st: SurfaceTool, bone: int) -> void:
	st.set_bones(PackedInt32Array([bone, 0, 0, 0]))
	st.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))


static func _spike(st: SurfaceTool, bone: int, base: Vector3, tip: Vector3, radius: float, color: Color) -> void:
	var a := tip.cross(Vector3.RIGHT if absf(tip.normalized().x) < 0.8 else Vector3.UP).normalized() * radius
	var b := tip.cross(a).normalized() * radius
	for i in 5:
		for v: Vector3 in [
			a * cos(TAU * i / 5.0) + b * sin(TAU * i / 5.0), tip, a * cos(TAU * (i + 1) / 5.0) + b * sin(TAU * (i + 1) / 5.0)]:
			st.set_color(color)
			_rigid(st, bone)
			st.add_vertex(base + v)


static func _ball(st: SurfaceTool, bone: int, center: Vector3, radius: float, color: Color) -> void:
	for lat in 6:
		for lon in 8:
			for corner: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
				var a: float = PI * (lat + corner[0]) / 6.0
				var b: float = TAU * ((lon + corner[1]) % 8) / 8.0
				st.set_color(color)
				_rigid(st, bone)
				st.add_vertex(center + Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b)) * radius)


static func _mouth(st: SurfaceTool, bone: int, height: float) -> void:
	var outline := [[0.36, -3.5], [0.33, -3.9], [0.22, -4.4], [0.14, -4.86]]
	for i in outline.size() - 1:
		var a: Array = outline[i]
		var b: Array = outline[i + 1]
		for v: Vector3 in [Vector3(-a[0], height, a[1]), Vector3(a[0], height, a[1]), Vector3(b[0], height, b[1]),
				Vector3(-a[0], height, a[1]), Vector3(b[0], height, b[1]), Vector3(-b[0], height, b[1])]:
			st.set_color(Color(0.34, 0.13, 0.12))
			_rigid(st, bone)
			st.add_vertex(v)
