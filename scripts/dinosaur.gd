class_name Dinosaur
extends Node3D
## Tyrannosaurus rex generato da codice: una sola mesh con scheletro e andatura procedurale.
## Avanti = -Z, unita' in metri. Lunghezza circa 12 m, anca a circa 3,2 m.

const SIDES := 20
const WALK_SPEED := 2.2
const RUN_SPEED := 6.0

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

static var _mesh: ArrayMesh

var speed := 0.0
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
	if _mesh == null:
		_mesh = _build_mesh(_ids)
	var body := MeshInstance3D.new()
	body.mesh = _mesh
	body.skin = _skeleton.create_skin_from_rest_transforms()
	_skeleton.add_child(body)
	body.skeleton = NodePath("..")


func roar() -> void:
	if _roar <= 0.0:
		_roar = 1.6


func is_roaring() -> bool:
	return _roar > 0.0


func _process(delta: float) -> void:
	_time += delta
	_roar = maxf(_roar - delta, 0.0)
	_phase = fmod(_phase + speed * delta * 1.25, TAU)
	var gait := clampf(speed / WALK_SPEED, 0.0, 1.0)
	var stride := lerpf(0.0, 0.42, gait) + clampf((speed - WALK_SPEED) / RUN_SPEED, 0.0, 1.0) * 0.25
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

static func _build_mesh(ids: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Anello: [centro, raggio x, raggio y, osso A, osso B, peso di B]
	_loft(st, ids, [
		[Vector3(0, 3.1, 6.6), 0.02, 0.02, "tail3", "tail3", 0.0],
		[Vector3(0, 3.12, 5.6), 0.13, 0.15, "tail3", "tail3", 0.0],
		[Vector3(0, 3.15, 4.7), 0.21, 0.26, "tail3", "tail2", 0.2],
		[Vector3(0, 3.17, 3.9), 0.3, 0.37, "tail2", "tail3", 0.3],
		[Vector3(0, 3.18, 3.1), 0.4, 0.5, "tail2", "tail1", 0.2],
		[Vector3(0, 3.18, 2.3), 0.52, 0.66, "tail1", "tail2", 0.3],
		[Vector3(0, 3.18, 1.5), 0.66, 0.84, "tail1", "hips", 0.3],
		[Vector3(0, 3.17, 0.7), 0.8, 1.02, "hips", "tail1", 0.25],
		[Vector3(0, 3.14, 0.0), 0.9, 1.14, "hips", "hips", 0.0],
		[Vector3(0, 3.1, -0.7), 0.94, 1.14, "hips", "chest", 0.4],
		[Vector3(0, 3.12, -1.4), 0.9, 1.06, "chest", "hips", 0.2],
		[Vector3(0, 3.24, -2.0), 0.74, 0.88, "chest", "neck", 0.2],
		[Vector3(0, 3.55, -2.5), 0.56, 0.7, "neck", "chest", 0.35],
		[Vector3(0, 3.95, -2.85), 0.47, 0.58, "neck", "head", 0.1],
		[Vector3(0, 4.3, -3.15), 0.46, 0.52, "neck", "head", 0.5],
		[Vector3(0, 4.45, -3.4), 0.5, 0.46, "head", "head", 0.0],
	], true)
	# Cranio e muso
	_loft(st, ids, [
		[Vector3(0, 4.45, -3.15), 0.3, 0.3, "head", "head", 0.0],
		[Vector3(0, 4.5, -3.45), 0.52, 0.42, "head", "head", 0.0],
		[Vector3(0, 4.52, -3.8), 0.5, 0.42, "head", "head", 0.0],
		[Vector3(0, 4.46, -4.15), 0.36, 0.36, "head", "head", 0.0],
		[Vector3(0, 4.4, -4.5), 0.31, 0.31, "head", "head", 0.0],
		[Vector3(0, 4.35, -4.8), 0.26, 0.24, "head", "head", 0.0],
		[Vector3(0, 4.3, -4.98), 0.1, 0.1, "head", "head", 0.0],
	], true)
	_loft(st, ids, [
		[Vector3(0, 4.12, -3.35), 0.3, 0.14, "jaw", "jaw", 0.0],
		[Vector3(0, 4.07, -3.7), 0.38, 0.17, "jaw", "jaw", 0.0],
		[Vector3(0, 4.03, -4.2), 0.28, 0.13, "jaw", "jaw", 0.0],
		[Vector3(0, 4.02, -4.65), 0.2, 0.1, "jaw", "jaw", 0.0],
		[Vector3(0, 4.03, -4.84), 0.06, 0.05, "jaw", "jaw", 0.0],
	], true)
	for side in [-1.0, 1.0]:
		var s: String = "_l" if side < 0.0 else "_r"
		_loft(st, ids, [
			[Vector3(side * 0.55, 3.75, 0.1), 0.2, 0.3, "hips", "hips", 0.0, true],
			[Vector3(side * 0.66, 3.2, 0.0), 0.46, 0.8, "thigh" + s, "hips", 0.3, true],
			[Vector3(side * 0.72, 2.6, -0.25), 0.42, 0.66, "thigh" + s, "thigh" + s, 0.0, true],
			[Vector3(side * 0.72, 2.05, -0.52), 0.31, 0.42, "thigh" + s, "shin" + s, 0.3, true],
			[Vector3(side * 0.72, 1.75, -0.5), 0.26, 0.36, "shin" + s, "thigh" + s, 0.3, true],
			[Vector3(side * 0.72, 1.3, -0.08), 0.2, 0.27, "shin" + s, "shin" + s, 0.0, true],
			[Vector3(side * 0.72, 0.87, 0.3), 0.15, 0.18, "shin" + s, "foot" + s, 0.5, true],
			[Vector3(side * 0.72, 0.45, 0.12), 0.15, 0.16, "foot" + s, "foot" + s, 0.0, true],
			[Vector3(side * 0.72, 0.12, -0.05), 0.2, 0.2, "foot" + s, "foot" + s, 0.0, true],
			[Vector3(side * 0.72, 0.02, -0.05), 0.12, 0.14, "foot" + s, "foot" + s, 0.0, true],
		], false)
		for toe in [-0.45, 0.0, 0.45]:
			var dir := Vector3(sin(toe), 0, -cos(toe))
			var base := Vector3(side * 0.72, 0.14, -0.08)
			_loft(st, ids, [
				[base, 0.12, 0.12, "foot" + s, "foot" + s, 0.0],
				[base + dir * 0.35, 0.12, 0.11, "foot" + s, "foot" + s, 0.0],
				[base + dir * 0.62 - Vector3(0, 0.03, 0), 0.08, 0.08, "foot" + s, "foot" + s, 0.0],
				[base + dir * 0.85 - Vector3(0, 0.09, 0), 0.01, 0.01, "foot" + s, "foot" + s, 0.0],
			], false, 8)
		# Braccio ridotto a due dita
		_loft(st, ids, [
			[Vector3(side * 0.6, 2.75, -2.0), 0.13, 0.15, "chest", "chest", 0.0, true],
			[Vector3(side * 0.7, 2.45, -1.95), 0.11, 0.12, "chest", "chest", 0.0, true],
			[Vector3(side * 0.7, 2.25, -2.2), 0.07, 0.08, "chest", "chest", 0.0, true],
			[Vector3(side * 0.66, 2.05, -2.32), 0.01, 0.01, "chest", "chest", 0.0, true],
		], false, 8)
		# Occhio e denti
		_blob(st, ids["head"], Vector3(side * 0.43, 4.66, -3.86), 0.075, Color(0.95, 0.62, 0.12))
		_blob(st, ids["head"], Vector3(side * 0.485, 4.665, -3.89), 0.035, Color(0.03, 0.03, 0.03))
		for i in 7:
			var k := float(i) / 6.0
			_tooth(st, ids["head"], Vector3(side * lerpf(0.34, 0.2, k), 4.18, lerpf(-3.95, -4.78, k)), -0.17)
			_tooth(st, ids["jaw"], Vector3(side * lerpf(0.27, 0.15, k), 4.12, lerpf(-3.98, -4.7, k)), 0.11)
	st.generate_normals()
	st.index()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.85
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(material)
	return st.commit()


## Unisce una serie di anelli ellittici. Con il settimo valore l'anello e' orizzontale (arti).
static func _loft(st: SurfaceTool, ids: Dictionary, rings: Array, belly: bool, sides := SIDES) -> void:
	for r in rings.size() - 1:
		for s in sides:
			for corner: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var ring: Array = rings[r + corner[0]]
				var angle := TAU * float((s + corner[1]) % sides) / sides
				var offset := Vector3(cos(angle) * ring[1], sin(angle) * ring[2], 0)
				if ring.size() > 6:
					offset = Vector3(cos(angle) * ring[1], 0, sin(angle) * ring[2])
				var p: Vector3 = ring[0] + offset
				st.set_color(_skin_color(p, sin(angle) if belly else 0.2))
				_weights(st, ids[ring[3]], ids[ring[4]], ring[5])
				st.add_vertex(p)


static func _skin_color(p: Vector3, up: float) -> Color:
	var back := Color(0.13, 0.11, 0.08)
	var flank := Color(0.36, 0.25, 0.14)
	var under := Color(0.62, 0.52, 0.36)
	var c := flank.lerp(back, smoothstep(0.1, 0.8, up)) if up > 0.0 else flank.lerp(under, smoothstep(0.2, 0.9, -up))
	var stripe := smoothstep(0.35, 0.8, sin(p.z * 5.2 + sin(p.y * 2.5) * 0.9))
	return c.lerp(back, stripe * 0.8 * smoothstep(-0.5, 0.2, up))


static func _weights(st: SurfaceTool, a: int, b: int, w: float) -> void:
	st.set_bones(PackedInt32Array([a, b, 0, 0]))
	st.set_weights(PackedFloat32Array([1.0 - w, w, 0.0, 0.0]))


static func _blob(st: SurfaceTool, bone: int, center: Vector3, radius: float, color: Color) -> void:
	var axes := [Vector3.UP, Vector3.FORWARD, Vector3.DOWN, Vector3.BACK]
	for i in 4:
		for tip: Vector3 in [Vector3.LEFT, Vector3.RIGHT]:
			for v: Vector3 in [axes[i], axes[(i + 1) % 4], tip]:
				st.set_color(color)
				_weights(st, bone, bone, 0.0)
				st.add_vertex(center + v * radius)


static func _tooth(st: SurfaceTool, bone: int, base: Vector3, length: float) -> void:
	for v: Vector3 in [Vector3(0, 0, -0.045), Vector3(0, 0, 0.045), Vector3(0, length, 0.01)]:
		st.set_color(Color(0.9, 0.86, 0.74))
		_weights(st, bone, bone, 0.0)
		st.add_vertex(base + v)
