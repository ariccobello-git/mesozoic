class_name Edmontosaurus
extends RefCounted
## Edmontosaurus adulto, lungo circa 10 m: erbivoro vissuto con il T. rex, di cui era preda.
## Cammina su quattro zampe e corre su due. Avanti = -Z, unita' in metri.

const LEG_LENGTH := 2.4
const WALK_SPEED := 1.4
const RUN_SPEED := 8.0
const RADIUS := 0.9
const BODY := [Vector2(0, 0.9), Vector2(2.4, 0.6), Vector2(-2.3, 0.5)]
const MOUTH := 4.2
const REACH := {"hips": -0.08, "chest": -0.12, "neck": -0.75, "head": 0.1}

const BONES := {
	"hips": ["", Vector3(0, 2.6, 0)],
	"chest": ["hips", Vector3(0, 2.4, -1.5)],
	"neck": ["chest", Vector3(0, 2.4, -2.3)],
	"head": ["neck", Vector3(0, 3.0, -3.5)],
	"jaw": ["head", Vector3(0, 2.84, -3.55)],
	"tail1": ["hips", Vector3(0, 2.62, 1.0)],
	"tail2": ["tail1", Vector3(0, 2.62, 2.4)],
	"tail3": ["tail2", Vector3(0, 2.6, 3.8)],
	"thigh_l": ["hips", Vector3(-0.5, 2.4, 0.0)],
	"shin_l": ["thigh_l", Vector3(-0.56, 1.45, -0.5)],
	"foot_l": ["shin_l", Vector3(-0.56, 0.6, 0.25)],
	"thigh_r": ["hips", Vector3(0.5, 2.4, 0.0)],
	"shin_r": ["thigh_r", Vector3(0.56, 1.45, -0.5)],
	"foot_r": ["shin_r", Vector3(0.56, 0.6, 0.25)],
	"arm_l": ["chest", Vector3(-0.48, 2.0, -1.95)],
	"wrist_l": ["arm_l", Vector3(-0.5, 1.15, -1.65)],
	"arm_r": ["chest", Vector3(0.48, 2.0, -1.95)],
	"wrist_r": ["arm_r", Vector3(0.5, 1.15, -1.65)],
}


static func build(m: AnimalMesh) -> void:
	# Coda alta e stretta, dorso arcuato, collo curvo
	m.loft([
		[Vector3(0, 2.6, 5.7), 0.02, 0.04, "tail3", "tail3", 0.0],
		[Vector3(0, 2.6, 4.8), 0.07, 0.2, "tail3", "tail3", 0.0],
		[Vector3(0, 2.6, 3.8), 0.13, 0.33, "tail3", "tail2", 0.4],
		[Vector3(0, 2.6, 2.7), 0.22, 0.45, "tail2", "tail1", 0.3],
		[Vector3(0, 2.6, 1.7), 0.36, 0.58, "tail1", "tail2", 0.1],
		[Vector3(0, 2.58, 0.9), 0.54, 0.74, "tail1", "hips", 0.5],
		[Vector3(0, 2.52, 0.1), 0.7, 0.92, "hips", "hips", 0.0],
		[Vector3(0, 2.36, -0.7), 0.82, 1.0, "hips", "chest", 0.4],
		[Vector3(0, 2.24, -1.4), 0.78, 0.92, "chest", "hips", 0.2],
		[Vector3(0, 2.22, -2.0), 0.6, 0.72, "chest", "neck", 0.2],
		[Vector3(0, 2.36, -2.5), 0.38, 0.48, "neck", "chest", 0.2],
		[Vector3(0, 2.66, -2.95), 0.28, 0.35, "neck", "neck", 0.0],
		[Vector3(0, 2.96, -3.3), 0.24, 0.29, "neck", "head", 0.4],
		[Vector3(0, 3.06, -3.6), 0.2, 0.22, "head", "head", 0.0],
	])
	# Testa lunga con becco largo e piatto
	m.loft([
		[Vector3(0, 3.1, -3.22), 0.1, 0.1, "head", "head", 0.0],
		[Vector3(0, 3.1, -3.4), 0.25, 0.27, "head", "head", 0.0],
		[Vector3(0, 3.07, -3.7), 0.23, 0.26, "head", "head", 0.0],
		[Vector3(0, 3.0, -4.05), 0.15, 0.2, "head", "head", 0.0],
		[Vector3(0, 2.93, -4.35), 0.18, 0.12, "head", "head", 0.0],
		[Vector3(0, 2.89, -4.55), 0.21, 0.07, "head", "head", 0.0],
		[Vector3(0, 2.86, -4.65), 0.05, 0.03, "head", "head", 0.0],
	], 0.85)
	m.loft([
		[Vector3(0, 2.86, -3.4), 0.08, 0.06, "jaw", "head", 0.4],
		[Vector3(0, 2.83, -3.6), 0.19, 0.13, "jaw", "jaw", 0.0],
		[Vector3(0, 2.8, -4.05), 0.12, 0.08, "jaw", "jaw", 0.0],
		[Vector3(0, 2.8, -4.4), 0.16, 0.05, "jaw", "jaw", 0.0],
		[Vector3(0, 2.8, -4.54), 0.04, 0.02, "jaw", "jaw", 0.0],
	])
	for side: float in [-1.0, 1.0]:
		var s := "_l" if side < 0.0 else "_r"
		var x := side * 0.56
		m.loft([
			[Vector3(side * 0.34, 3.1, 0.1), 0.05, 0.1, "hips", "hips", 0.0],
			[Vector3(side * 0.44, 2.9, 0.06), 0.26, 0.48, "hips", "thigh" + s, 0.3],
			[Vector3(side * 0.52, 2.45, 0.0), 0.36, 0.66, "thigh" + s, "hips", 0.3],
			[Vector3(x, 1.95, -0.2), 0.31, 0.52, "thigh" + s, "thigh" + s, 0.0],
			[Vector3(x, 1.55, -0.4), 0.22, 0.33, "thigh" + s, "shin" + s, 0.4],
			[Vector3(x, 1.1, -0.15), 0.16, 0.24, "shin" + s, "shin" + s, 0.0],
			[Vector3(x, 0.65, 0.2), 0.12, 0.15, "shin" + s, "foot" + s, 0.5],
			[Vector3(x, 0.32, 0.05), 0.14, 0.15, "foot" + s, "foot" + s, 0.0],
			[Vector3(x, 0.1, -0.1), 0.2, 0.26, "foot" + s, "foot" + s, 0.0],
			[Vector3(x, 0.01, -0.12), 0.2, 0.26, "foot" + s, "foot" + s, 0.0],
		], 1.0, true, m.limb())
		for toe: float in [-0.45, 0.0, 0.45]:
			var dir := Vector3(sin(toe), 0, -cos(toe))
			var base := Vector3(x, 0.09, -0.15)
			m.loft([
				[base, 0.1, 0.09, "foot" + s, "foot" + s, 0.0],
				[base + dir * 0.3, 0.1, 0.08, "foot" + s, "foot" + s, 0.0],
				[base + dir * 0.46 - Vector3(0, 0.03, 0), 0.05, 0.04, "foot" + s, "foot" + s, 0.0],
			], 1.0, false, m.thin(), 1)
		m.loft([
			[Vector3(side * 0.4, 2.3, -1.9), 0.05, 0.08, "chest", "chest", 0.0],
			[Vector3(side * 0.46, 2.05, -1.95), 0.18, 0.26, "chest", "arm" + s, 0.5],
			[Vector3(side * 0.5, 1.6, -1.8), 0.13, 0.17, "arm" + s, "arm" + s, 0.0],
			[Vector3(side * 0.5, 1.15, -1.65), 0.09, 0.12, "arm" + s, "wrist" + s, 0.5],
			[Vector3(side * 0.5, 0.6, -1.78), 0.07, 0.08, "wrist" + s, "wrist" + s, 0.0],
			[Vector3(side * 0.5, 0.16, -1.88), 0.09, 0.1, "wrist" + s, "wrist" + s, 0.0],
			[Vector3(side * 0.5, 0.01, -1.9), 0.08, 0.1, "wrist" + s, "wrist" + s, 0.0],
		], 1.0, true, m.thin(), 2)
		m.ball("head", Vector3(side * 0.205, 3.17, -3.62), 0.055, Color(0.35, 0.2, 0.07))
		m.ball("head", Vector3(side * 0.24, 3.172, -3.63), 0.028, Color(0.01, 0.01, 0.01))


static func paint(p: Vector3, up: float) -> Color:
	var back := Color(0.21, 0.19, 0.13)
	var flank := Color(0.44, 0.38, 0.25)
	var under := Color(0.7, 0.63, 0.48)
	var c := flank.lerp(back, smoothstep(0.0, 0.7, up)) if up > 0.0 else flank.lerp(under, smoothstep(0.1, 0.85, -up))
	var patch := smoothstep(0.15, 0.7, sin(p.z * 3.1 + 1.3) * sin(p.y * 5.0 + p.z * 1.9) + 0.25 * sin(p.z * 9.0))
	c = c.lerp(Color(0.27, 0.22, 0.14), patch * 0.6 * smoothstep(-0.4, 0.3, up))
	c = c.lerp(Color(0.2, 0.18, 0.14), smoothstep(0.9, 0.1, p.y) * 0.7)
	# Becco corneo scuro
	return c.lerp(Color(0.13, 0.11, 0.09), smoothstep(-4.15, -4.4, p.z))
