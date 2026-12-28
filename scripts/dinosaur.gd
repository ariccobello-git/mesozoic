class_name Dinosaur
extends Node3D
## Animale con scheletro e andatura procedurale. La specie (Rex, Edmontosaurus) fornisce ossa, forma e misure.

## La specie giocata resta dettagliata a distanza di telecamera; le altre si semplificano prima.
const LOD_DISTANCE := 18.0
const HERD_LOD_DISTANCE := 13.0
const SHADOW_DISTANCE := 40.0
## Oltre questa distanza le ossa si aggiornano un fotogramma su tre.
const SLOW_POSE_DISTANCE := 28.0

static var _meshes := {}

var species: GDScript = Rex
var speed := 0.0
## Da 0 (in piedi) a 1 (morto, sul fianco).
var fallen := 0.0
## Da 0 a 1: testa abbassata per bere, mangiare o brucare.
var reach_goal := 0.0
var _reach := 0.0
var _roar := 0.0
var _bite := 0.0
var _phase := randf() * TAU
var _time := randf() * 10.0
var _wait := 0.0
var _skip := randi() % 3
var _skeleton: Skeleton3D
var _ids := {}
var _near_material: ShaderMaterial
var _far_material: ShaderMaterial
var _shadow_material: ShaderMaterial
var _shadow: MeshInstance3D


func _init(kind: GDScript = Rex) -> void:
	species = kind


func _ready() -> void:
	_skeleton = Skeleton3D.new()
	add_child(_skeleton)
	var bones: Dictionary = species.BONES
	for bone: String in bones:
		var id := _skeleton.add_bone(bone)
		_ids[bone] = id
		var origin: Vector3 = bones[bone][1]
		var parent: String = bones[bone][0]
		if parent != "":
			_skeleton.set_bone_parent(id, _ids[parent])
			origin -= bones[parent][1]
		_skeleton.set_bone_rest(id, Transform3D(Basis.IDENTITY, origin))
	_skeleton.reset_bone_poses()
	if not _meshes.has(species):
		_meshes[species] = [_build(22, 3), _build(10, 2)]
	var skin := _skeleton.create_skin_from_rest_transforms()
	_near_material = _shaded(preload("res://shaders/skin.gdshader"))
	_near_material.set_shader_parameter("relief", preload("res://textures/skin_normal.png"))
	_far_material = _shaded(preload("res://shaders/solid.gdshader"))
	_far_material.set_shader_parameter("use_shade", 1.0)
	_shadow_material = ShaderMaterial.new()
	_shadow_material.shader = preload("res://shaders/shadow.gdshader")
	var near := LOD_DISTANCE if species == Rex else HERD_LOD_DISTANCE
	_add_body(_meshes[species][0], skin, 0.0, near).set_surface_override_material(0, _near_material)
	_add_body(_meshes[species][1], skin, near, 0.0).set_surface_override_material(0, _far_material)
	_shadow = _add_body(_meshes[species][1], skin, 0.0, SHADOW_DISTANCE)
	_shadow.material_override = _shadow_material


func _build(sides: int, steps: int) -> ArrayMesh:
	var mesh := AnimalMesh.new(_ids, sides, steps, species.paint)
	species.build(mesh)
	return mesh.finish()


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


## Avvia il morso. Falso se il precedente non e' finito.
func bite() -> bool:
	if _bite > 0.0:
		return false
	_bite = 0.7
	return true


## Cerchi solidi in metri. La coda e' flessibile e non urta i tronchi.
func body(with_tail := false) -> Array:
	var out := []
	for circle: Vector2 in species.BODY:
		if with_tail or circle.x >= 0.0:
			out.append(circle * scale.x)
	return out


func radius() -> float:
	return species.RADIUS * scale.x


func forward() -> Vector3:
	return -basis.z.normalized()


## Punto a terra sotto la bocca.
func mouth() -> Vector3:
	return position + forward() * species.MOUTH * scale.x


func _process(delta: float) -> void:
	_wait += delta
	var camera := get_viewport().get_camera_3d()
	_skip = (_skip + 1) % 3
	if _skip != 0 and camera != null and camera.position.distance_squared_to(position) > SLOW_POSE_DISTANCE * SLOW_POSE_DISTANCE:
		return
	_pose(_wait)
	_wait = 0.0


func _pose(delta: float) -> void:
	_time += delta
	_roar = maxf(_roar - delta, 0.0)
	_bite = maxf(_bite - delta, 0.0)
	_reach = move_toward(_reach, reach_goal, delta * 1.1)
	# Il passo segue la velocita' reale, cosi' i piedi non scivolano sul terreno.
	var pace := speed / scale.x
	var gait := clampf(pace / species.WALK_SPEED, 0.0, 1.0)
	var running := clampf((pace - species.WALK_SPEED) / (species.RUN_SPEED - species.WALK_SPEED), 0.0, 1.0)
	var stride := 0.42 * gait + running * 0.25
	if stride > 0.01:
		_phase = fmod(_phase + pace * delta * PI / (2.0 * species.LEG_LENGTH * sin(stride)), TAU)
	_leg("l", _phase, stride)
	_leg("r", _phase + PI, stride)
	if _ids.has("arm_l"):
		_arm("l", _phase + PI * 0.75, stride, running)
		_arm("r", _phase - PI * 0.25, stride, running)
	var alive := 1.0 - fallen
	var down: Dictionary = species.REACH
	var low := smoothstep(0.0, 1.0, _reach) * alive
	var bob := absf(sin(_phase)) * 0.12 * gait
	var hips: Vector3 = species.BONES["hips"][1]
	_skeleton.set_bone_pose_position(_ids["hips"], hips + Vector3(0, bob - 0.06 * gait, 0))
	_turn("hips", Vector3(down["hips"] * low, 0, 0))
	# Le zampe restano verticali quando il busto si abbassa.
	for side in ["l", "r"]:
		var thigh: int = _ids["thigh_" + side]
		_skeleton.set_bone_pose_rotation(thigh, Quaternion(Vector3.RIGHT, -down["hips"] * low) * _skeleton.get_bone_pose_rotation(thigh))
	var breath := sin(_time * 1.6) * 0.02 * alive
	var sway := sin(_phase) * 0.09 * gait + sin(_time * 0.7) * 0.05 * alive
	var snap := sin(clampf(_bite / 0.7, 0.0, 1.0) * PI)
	var open := maxf(sin(clampf(_roar / 1.6, 0.0, 1.0) * PI), snap)
	var chew := absf(sin(_time * 5.0)) * 0.22 * low
	_turn("chest", Vector3(breath + down["chest"] * low - snap * 0.15, -sway * 0.5, 0))
	for i in 3:
		var lag := float(i) * 0.7
		_turn("tail%d" % (i + 1), Vector3(sin(_time * 0.9 - lag) * 0.03 * alive - fallen * 0.05,
			sin(_phase - lag) * 0.12 * gait + sin(_time * 0.7 - lag) * 0.08 * alive, 0))
	_turn("neck", Vector3(breath + down["neck"] * low + open * 0.22 - snap * 0.5 - fallen * 0.3, sway * 0.5, 0))
	_turn("head", Vector3(-breath + down["head"] * low + open * 0.12, sway * 0.5, 0))
	_turn("jaw", Vector3(-0.03 - open * 0.55 - chew - fallen * 0.15, 0, 0))
	# Sdraiato tocca terra: l'ombra proiettata finirebbe sopra il corpo.
	_shadow.visible = fallen < 0.6
	# Morto: si adagia sul fianco.
	_skeleton.rotation.z = fallen * PI * 0.47
	_skeleton.position = Vector3(fallen * hips.y * 0.5, fallen * species.RADIUS * 0.55, 0)


func _leg(side: String, phase: float, stride: float) -> void:
	var swing := sin(phase) * stride
	var lift := maxf(cos(phase), 0.0) * stride
	_turn("thigh_" + side, Vector3(swing + lift * 0.5 + fallen * 0.3, 0, 0))
	_turn("shin_" + side, Vector3(-lift * 1.3 - fallen * 0.4, 0, 0))
	_turn("foot_" + side, Vector3(-swing + lift * 0.8, 0, 0))


## Zampe anteriori: appoggiano al passo, si ripiegano in corsa.
func _arm(side: String, phase: float, stride: float, running: float) -> void:
	var swing := sin(phase) * stride * (1.0 - running)
	var lift := maxf(cos(phase), 0.0) * stride * (1.0 - running)
	_turn("arm_" + side, Vector3(swing + lift * 0.4 - running * 0.6, 0, 0))
	_turn("wrist_" + side, Vector3(-lift * 1.2 + running * 1.4 - swing * 0.3, 0, 0))


func _turn(bone: String, euler: Vector3) -> void:
	_skeleton.set_bone_pose_rotation(_ids[bone], Quaternion.from_euler(euler))
