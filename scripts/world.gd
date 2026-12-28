class_name World
extends Node3D
## Terreno, vegetazione e luce. Tutto generato da codice, con seme fisso per misure ripetibili.

const SIZE := 200.0
const LIMIT := 85.0
const CELLS := 72
const CHUNKS := 8
const TREE_LOD := 38.0
const FERN_RANGE := 48.0

var sun: DirectionalLight3D
var _noise := FastNoiseLite.new()
var _plants: Node3D


func _ready() -> void:
	_noise.seed = 66
	_noise.frequency = 0.012
	_add_light()
	_add_ground()
	set_vegetation(900)


func height(x: float, z: float) -> float:
	var hill := _noise.get_noise_2d(x, z) * 5.0
	var rim := smoothstep(LIMIT - 5.0, SIZE * 0.5, Vector2(x, z).length()) * 14.0
	return hill * smoothstep(6.0, 40.0, Vector2(x, z).length()) + rim


func set_shadows(on: bool) -> void:
	sun.shadow_enabled = on


func set_vegetation(count: int) -> void:
	if _plants != null:
		_plants.free()
	_plants = Node3D.new()
	add_child(_plants)
	var rng := RandomNumberGenerator.new()
	rng.seed = 145
	var trees := {}
	var ferns := {}
	for i in count:
		var angle := rng.randf() * TAU
		var is_fern := i % 4 != 0
		var radius := sqrt(rng.randf_range(0.004 if is_fern else 0.025, 1.0)) * SIZE * 0.49
		var p := Vector3(cos(angle) * radius, 0, sin(angle) * radius)
		p.y = height(p.x, p.z) - 0.1
		var size := rng.randf_range(0.45, 1.35) if is_fern else rng.randf_range(0.75, 1.45)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size)
		var cell := Vector2i(int((p.x / SIZE + 0.5) * CHUNKS), int((p.z / SIZE + 0.5) * CHUNKS))
		var group: Dictionary = ferns if is_fern else trees
		if not group.has(cell):
			group[cell] = []
		group[cell].append(Transform3D(basis, p))
	# Un MultiMesh per settore: quelli fuori vista vengono scartati, quelli lontani semplificati.
	var near := _tree_mesh(9, 17, 5, 0.4)
	var far := _tree_mesh(5, 11, 4, 0.58)
	var fern := _fern_mesh()
	for cell: Vector2i in trees:
		_add_group(trees[cell], near, 0.0, TREE_LOD, true)
		_add_group(trees[cell], far, TREE_LOD, 0.0, false)
	for cell: Vector2i in ferns:
		_add_group(ferns[cell], fern, 0.0, FERN_RANGE, false)


func _add_group(spots: Array, mesh: Mesh, from: float, to: float, shadow: bool) -> void:
	var center := Vector3.ZERO
	for spot: Transform3D in spots:
		center += spot.origin / spots.size()
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = spots.size()
	for i in spots.size():
		multi.set_instance_transform(i, Transform3D(spots[i].basis, spots[i].origin - center))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.position = center
	node.visibility_range_begin = from
	node.visibility_range_end = to
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_plants.add_child(node)


func _add_light() -> void:
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-31, 142, 0)
	sun.light_color = Color(1.0, 0.83, 0.62)
	sun.light_energy = 2.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 42.0
	sun.shadow_bias = 0.06
	add_child(sun)
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.2, 0.36, 0.52)
	sky_material.sky_horizon_color = Color(0.72, 0.74, 0.7)
	sky_material.ground_horizon_color = Color(0.72, 0.74, 0.7)
	sky_material.ground_bottom_color = Color(0.2, 0.22, 0.17)
	sky_material.sky_cover = preload("res://textures/clouds.png")
	sky_material.sky_cover_modulate = Color(1, 0.97, 0.92, 0.8)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky_material
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.6, 0.62)
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 5.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.66, 0.62)
	env.fog_density = 0.008
	env.fog_sun_scatter = 0.25
	env.fog_sky_affect = 0.0
	var node := WorldEnvironment.new()
	node.environment = env
	add_child(node)


func _add_ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := SIZE / CELLS
	for zi in CELLS + 1:
		for xi in CELLS + 1:
			var x := xi * step - SIZE * 0.5
			var z := zi * step - SIZE * 0.5
			var tone := _noise.get_noise_2d(x * 6.0 + 300.0, z * 6.0) * 0.5 + 0.5
			st.set_uv(Vector2(x, z) / 4.5)
			st.set_color(Color(0.7, 0.72, 0.62).lerp(Color(1.0, 0.94, 0.84), smoothstep(0.25, 0.75, tone)))
			st.add_vertex(Vector3(x, height(x, z), z))
	for zi in CELLS:
		for xi in CELLS:
			var a := zi * (CELLS + 1) + xi
			for index in [a, a + 1, a + CELLS + 1, a + 1, a + CELLS + 2, a + CELLS + 1]:
				st.add_index(index)
	st.generate_normals()
	st.generate_tangents()
	st.set_material(_material(preload("res://textures/ground.png"), preload("res://textures/ground_normal.png")))
	var ground := MeshInstance3D.new()
	ground.mesh = st.commit()
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)


static func _material(albedo: Texture2D, normal: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = albedo
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	material.metallic_specular = 0.2
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if normal != null:
		material.normal_enabled = true
		material.normal_texture = normal
	return material


static func _leaf_material(albedo: Texture2D) -> StandardMaterial3D:
	var material := _material(albedo, null)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.35
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


## Conifera alta circa 15 m: tronco con corteccia e rami a palchi, in stile araucaria.
static func _tree_mesh(sides: int, tiers: int, per_tier: int, width: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var trunk := SurfaceTool.new()
	trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [[0.0, 0.62], [0.35, 0.44], [1.2, 0.36], [6.0, 0.27], [11.0, 0.14], [15.0, 0.02]]
	for r in rings.size() - 1:
		for s in sides:
			for corner: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
				var ring: Array = rings[r + corner[0]]
				var angle := TAU * float((s + corner[1]) % sides) / sides
				# Radici sporgenti alla base
				var radius: float = ring[1] * (1.0 + (0.22 * sin(angle * 4.0) if r + corner[0] == 0 else 0.0))
				trunk.set_uv(Vector2(2.0 * (s + corner[1]) / sides, ring[0] / 2.2))
				trunk.set_color(Color.WHITE)
				trunk.add_vertex(Vector3(cos(angle) * radius + sin(ring[0] * 0.5) * 0.12, ring[0], sin(angle) * radius))
	trunk.generate_normals()
	trunk.generate_tangents()
	trunk.index()
	trunk.set_material(_material(preload("res://textures/bark.png"), preload("res://textures/bark_normal.png")))
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tier in tiers:
		var k := float(tier) / (tiers - 1)
		var y := lerpf(4.2, 14.6, k)
		var length := lerpf(3.9, 0.9, pow(k, 1.3))
		for i in per_tier:
			var turn := TAU * (i + rng.randf() * 0.6) / per_tier + tier * 2.4
			var reach := length * rng.randf_range(0.8, 1.15)
			_frond(leaves, Vector3(0, y + rng.randf_range(-0.25, 0.25), 0), turn, reach, reach * width, lerpf(-0.12, 0.75, k), 0.75, 2, Vector3(0, y - 1.5, 0))
	leaves.set_material(_leaf_material(preload("res://textures/branch.png")))
	return leaves.commit(trunk.commit())


static func _fern_mesh() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 11:
		var reach := rng.randf_range(1.15, 1.8)
		_frond(st, Vector3(0, 0.05, 0), TAU * (i + rng.randf() * 0.5) / 11.0, reach, reach * 0.2, rng.randf_range(0.75, 1.15), 1.5, 4, Vector3(0, -0.7, 0))
	st.set_material(_leaf_material(preload("res://textures/fern.png")))
	return st.commit()


## Striscia fogliare che parte con inclinazione rise e si piega verso il basso di droop radianti.
## Le normali si allontanano da un centro comune: la chioma prende luce come un volume.
static func _frond(st: SurfaceTool, base: Vector3, turn: float, reach: float, half: float, rise: float, droop: float, parts: int, core: Vector3) -> void:
	var out := Vector3(sin(turn), 0, cos(turn))
	var side := Vector3(out.z, 0, -out.x) * half
	var points: Array[Vector3] = [base]
	for i in parts:
		var slope := rise - droop * (i + 0.5) / parts
		points.append(points[i] + (out * cos(slope) + Vector3.UP * sin(slope)) * reach / parts)
	for i in parts:
		for corner: Array in [[0, -1.0], [1, -1.0], [1, 1.0], [0, -1.0], [1, 1.0], [0, 1.0]]:
			var t := float(i + corner[0]) / parts
			var p: Vector3 = points[i + corner[0]] + side * corner[1]
			st.set_uv(Vector2(0.5 + 0.5 * corner[1], 1.0 - t))
			st.set_normal((p - core).normalized())
			# Piu' scuro verso l'interno, dove arriva meno luce
			st.set_color(Color(0.42, 0.45, 0.42).lerp(Color.WHITE, smoothstep(0.0, 0.7, t)))
			st.add_vertex(p)
