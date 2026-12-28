class_name World
extends Node3D
## Terreno, vegetazione e luce. Tutto generato da codice, con seme fisso per misure ripetibili.

const SIZE := 200.0
const LIMIT := 85.0
const CELLS := 72
const CHUNKS := 8
const TREE_LOD := 26.0
const FERN_RANGE := 40.0

const TO_SUN := Vector3(-0.739, 0.549, 0.390)
const SHADE_PIXELS := 1024
const STAMP_METERS := 24.0
const SKY_RADIUS := 200.0

var shade: ImageTexture
var sky: MeshInstance3D
var _noise := FastNoiseLite.new()
var _plants: Node3D
var _tree_near: ArrayMesh
var _tree_far: ArrayMesh
var _fern: ArrayMesh
var _ground: ShaderMaterial


func _ready() -> void:
	_noise.seed = 66
	_noise.frequency = 0.012
	shade = ImageTexture.new()
	_tree_near = _tree_mesh(9, 17, 5, 0.4)
	_tree_far = _tree_mesh(5, 11, 4, 0.58)
	_fern = _fern_mesh()
	_add_sky()
	_add_ground()


func height(x: float, z: float) -> float:
	var hill := _noise.get_noise_2d(x, z) * 5.0
	var rim := smoothstep(LIMIT - 5.0, SIZE * 0.5, Vector2(x, z).length()) * 14.0
	return hill * smoothstep(6.0, 40.0, Vector2(x, z).length()) + rim


## Piano del terreno sotto un punto: normale e distanza dall'origine.
func plane(x: float, z: float) -> Vector4:
	var center := Vector3(x, height(x, z), z)
	var along := Vector3(4.0, height(x + 2.0, z) - height(x - 2.0, z), 0.0)
	var across := Vector3(0.0, height(x, z + 2.0) - height(x, z - 2.0), 4.0)
	var normal := across.cross(along).normalized()
	return Vector4(normal.x, normal.y, normal.z, normal.dot(center))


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
	_paint_shade(trees, ferns)
	# Un MultiMesh per settore: quelli fuori vista vengono scartati, quelli lontani semplificati.
	for cell: Vector2i in trees:
		_add_group(trees[cell], _tree_near, 0.0, TREE_LOD)
		_add_group(trees[cell], _tree_far, TREE_LOD, 0.0)
	for cell: Vector2i in ferns:
		_add_group(ferns[cell], _fern, 0.0, FERN_RANGE)


## Il sole e' fermo: le ombre degli alberi si disegnano una volta sola in una mappa.
func _paint_shade(trees: Dictionary, ferns: Dictionary) -> void:
	var map := Image.create_empty(SHADE_PIXELS, SHADE_PIXELS, false, Image.FORMAT_RGBA8)
	map.fill(Color.WHITE)
	var per_meter := SHADE_PIXELS / SIZE
	var source: Image = preload("res://textures/tree_shadow.png")
	var turned := _turned_stamp(source)
	var stamps := {}
	for cell: Vector2i in trees:
		for spot: Transform3D in trees[cell]:
			var step := snappedf(spot.basis.get_scale().x, 0.1)
			if not stamps.has(step):
				var copy: Image = turned.duplicate()
				var side := int(2.0 * STAMP_METERS * step * per_meter)
				copy.resize(side, side, Image.INTERPOLATE_BILINEAR)
				stamps[step] = copy
			_stamp(map, stamps[step], spot.origin, per_meter)
	var dot := Image.create_empty(12, 12, false, Image.FORMAT_RGBA8)
	for y in 12:
		for x in 12:
			var edge := Vector2(x - 5.5, y - 5.5).length() / 6.0
			dot.set_pixel(x, y, Color(0, 0, 0, 0.55 * smoothstep(1.0, 0.2, edge)))
	for cell: Vector2i in ferns:
		for spot: Transform3D in ferns[cell]:
			_stamp(map, dot, spot.origin, per_meter)
	map.convert(Image.FORMAT_R8)
	map.generate_mipmaps()
	shade.set_image(map)


## Ruota l'ombra nella direzione opposta al sole; la base dell'albero finisce al centro.
static func _turned_stamp(source: Image) -> Image:
	var size := source.get_width()
	var out := Image.create_empty(size * 2, size * 2, false, Image.FORMAT_RGBA8)
	var away := -Vector2(TO_SUN.x, TO_SUN.z).normalized()
	var side := Vector2(-away.y, away.x)
	for y in size * 2:
		for x in size * 2:
			var p := Vector2(x - size, y - size)
			var at := Vector2i(int(size * 0.5 + p.dot(side)), int(size - 1 - p.dot(away)))
			if at.x >= 0 and at.y >= 0 and at.x < size and at.y < size:
				out.set_pixel(x, y, source.get_pixelv(at))
	return out


static func _stamp(map: Image, stamp: Image, origin: Vector3, per_meter: float) -> void:
	var half := stamp.get_width() / 2
	var at := Vector2i(int((origin.x + SIZE * 0.5) * per_meter) - half, int((origin.z + SIZE * 0.5) * per_meter) - half)
	map.blend_rect(stamp, Rect2i(0, 0, half * 2, half * 2), at)


func _add_group(spots: Array, mesh: Mesh, from: float, to: float) -> void:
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
	_plants.add_child(node)


func _add_sky() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.715, 0.762, 0.769)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	var node := WorldEnvironment.new()
	node.environment = env
	add_child(node)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 24
	var rows := 8
	for r in rows:
		for s in sides:
			for corner: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var k := float(r + corner[0]) / rows
				var turn := TAU * float(s + corner[1]) / sides
				var rise := k * PI * 0.5
				st.set_uv(Vector2(float(s + corner[1]) / sides, 0.999 - k * 0.998))
				st.add_vertex(Vector3(sin(turn) * cos(rise), sin(rise), cos(turn) * cos(rise)) * SKY_RADIUS)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/sky.gdshader")
	material.set_shader_parameter("panorama", preload("res://textures/sky.png"))
	# Disegnato per ultimo: si pagano solo i pixel di cielo davvero visibili.
	material.render_priority = 100
	st.set_material(material)
	sky = MeshInstance3D.new()
	sky.mesh = st.commit()
	add_child(sky)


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
	_ground = ShaderMaterial.new()
	_ground.shader = preload("res://shaders/ground.gdshader")
	_ground.set_shader_parameter("albedo", preload("res://textures/ground.png"))
	_ground.set_shader_parameter("shade", shade)
	st.set_material(_ground)
	var ground := MeshInstance3D.new()
	ground.mesh = st.commit()
	add_child(ground)


func _leaf_material(albedo: Texture2D, use_shade: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/plant.gdshader")
	material.set_shader_parameter("albedo", albedo)
	material.set_shader_parameter("shade", shade)
	material.set_shader_parameter("use_shade", use_shade)
	return material


## Conifera alta circa 15 m: tronco con corteccia e rami a palchi, in stile araucaria.
func _tree_mesh(sides: int, tiers: int, per_tier: int, width: float) -> ArrayMesh:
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
	trunk.index()
	var bark := ShaderMaterial.new()
	bark.shader = preload("res://shaders/solid.gdshader")
	bark.set_shader_parameter("albedo", preload("res://textures/bark.png"))
	trunk.set_material(bark)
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
	leaves.set_material(_leaf_material(preload("res://textures/branch.png"), 0.0))
	return leaves.commit(trunk.commit())


func _fern_mesh() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 11:
		var reach := rng.randf_range(1.15, 1.8)
		_frond(st, Vector3(0, 0.05, 0), TAU * (i + rng.randf() * 0.5) / 11.0, reach, reach * 0.2, rng.randf_range(0.75, 1.15), 1.5, 4, Vector3(0, -0.7, 0))
	st.set_material(_leaf_material(preload("res://textures/fern.png"), 1.0))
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
