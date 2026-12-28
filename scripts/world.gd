class_name World
extends Node3D
## Terreno, vegetazione e luce. Tutto generato da codice, con seme fisso per misure ripetibili.

const SIZE := 200.0
const LIMIT := 85.0
const CELLS := 72
const CHUNKS := 5

var sun: DirectionalLight3D
var _noise := FastNoiseLite.new()
var _plants: Node3D


func _ready() -> void:
	_noise.seed = 66
	_noise.frequency = 0.012
	_add_light()
	_add_ground()
	set_vegetation(700)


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
	var spots := {}
	for i in count:
		var angle := rng.randf() * TAU
		var radius := sqrt(rng.randf_range(0.022, 1.0)) * SIZE * 0.49
		var p := Vector3(cos(angle) * radius, 0, sin(angle) * radius)
		p.y = height(p.x, p.z) - 0.1
		var fern := i % 3 != 0
		var size := rng.randf_range(0.7, 1.5)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size)
		var cell := Vector3i(int((p.x / SIZE + 0.5) * CHUNKS), int((p.z / SIZE + 0.5) * CHUNKS), int(fern))
		if not spots.has(cell):
			spots[cell] = []
		spots[cell].append(Transform3D(basis, p))
	var conifer := _conifer_mesh()
	var fern_mesh := _fern_mesh()
	# Un MultiMesh per settore, cosi' i settori fuori vista vengono scartati.
	for cell: Vector3i in spots:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = fern_mesh if cell.z == 1 else conifer
		multi.instance_count = spots[cell].size()
		for i in multi.instance_count:
			multi.set_instance_transform(i, spots[cell][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		if cell.z == 1:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_plants.add_child(node)


func _add_light() -> void:
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, 128, 0)
	sun.light_color = Color(1.0, 0.86, 0.66)
	sun.light_energy = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.36, 0.55, 0.6)
	sky_material.sky_horizon_color = Color(0.86, 0.85, 0.7)
	sky_material.ground_horizon_color = Color(0.86, 0.85, 0.7)
	sky_material.ground_bottom_color = Color(0.3, 0.34, 0.24)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky_material
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.7, 0.62)
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.8, 0.82, 0.68)
	env.fog_density = 0.006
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
			st.set_color(Color(0.24, 0.31, 0.15).lerp(Color(0.46, 0.4, 0.24), smoothstep(0.35, 0.75, tone)))
			st.add_vertex(Vector3(x, height(x, z), z))
	for zi in CELLS:
		for xi in CELLS:
			var a := zi * (CELLS + 1) + xi
			for index in [a, a + 1, a + CELLS + 1, a + 1, a + CELLS + 2, a + CELLS + 1]:
				st.add_index(index)
	st.generate_normals()
	st.set_material(_plant_material(false))
	var ground := MeshInstance3D.new()
	ground.mesh = st.commit()
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)


static func _plant_material(two_sided: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if two_sided:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


## Conifera alta circa 13 m, in stile araucaria.
static func _conifer_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cone(st, 0.0, 12.0, 0.38, 0.08, 7, Color(0.3, 0.21, 0.14), Color(0.36, 0.27, 0.18))
	for i in 5:
		var k := float(i) / 4.0
		var y := lerpf(4.6, 11.0, k)
		_cone(st, y, y + 2.4, lerpf(3.0, 1.2, k), 0.05, 9, Color(0.1, 0.2, 0.12), Color(0.26, 0.38, 0.19))
	st.generate_normals()
	st.index()
	st.set_material(_plant_material(true))
	return st.commit()


static func _cone(st: SurfaceTool, y0: float, y1: float, r0: float, r1: float, sides: int, low: Color, high: Color) -> void:
	for s in sides:
		for corner: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
			var angle := TAU * float((s + corner[1]) % sides) / sides
			# I rami alternati piu' corti rendono irregolare il profilo.
			var wobble := 0.72 if r0 > 1.0 and (s + corner[1]) % sides % 2 == 1 else 1.0
			var r := r1 if corner[0] == 1 else r0 * wobble
			st.set_color(high if corner[0] == 1 else low)
			st.add_vertex(Vector3(cos(angle) * r, y1 if corner[0] == 1 else y0, sin(angle) * r))


## Felce: nove fronde ad arco, due segmenti ciascuna.
static func _fern_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var turn := Basis(Vector3.UP, TAU * i / 9.0)
		var reach := 1.5 if i % 2 == 0 else 1.15
		var root := Vector3(0, 0.05, 0)
		var a := Vector3(-0.2, 0.85, -reach * 0.5)
		var b := Vector3(0.2, 0.85, -reach * 0.5)
		var tip := Vector3(0, 0.6, -reach)
		for v: Vector3 in [root, a, b, a, tip, b]:
			st.set_color(Color(0.12, 0.23, 0.1).lerp(Color(0.4, 0.52, 0.22), clampf(-v.z / reach, 0.0, 1.0)))
			st.add_vertex(turn * v)
	st.generate_normals()
	st.set_material(_plant_material(true))
	return st.commit()
