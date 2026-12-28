class_name Rex
extends RefCounted
## Tyrannosaurus rex adulto, lungo circa 12 m. Avanti = -Z, unita' in metri.
## Schiena orizzontale, due dita, labbra sui denti; colori e strisce sono una scelta di gioco.

const LEG_LENGTH := 3.0
const WALK_SPEED := 2.2
const RUN_SPEED := 6.8
const RADIUS := 1.1
## Cerchi solidi lungo il corpo: [distanza in avanti, raggio].
const BODY := [Vector2(0, 1.1), Vector2(2.6, 0.8), Vector2(-2.6, 0.6)]
## Distanza della bocca dal centro del corpo.
const MOUTH := 4.7
## Quanto si abbassano busto, collo e testa per bere o mangiare.
const REACH := {"hips": -0.42, "chest": -0.18, "neck": -0.62, "head": 0.25}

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


static func build(m: AnimalMesh) -> void:
	# Tronco, coda e collo
	m.loft([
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
	])
	# Cranio alto e muso profondo, con sezione quasi rettangolare
	m.loft([
		[Vector3(0, 4.5, -3.05), 0.2, 0.2, "head", "head", 0.0],
		[Vector3(0, 4.52, -3.25), 0.5, 0.42, "head", "head", 0.0],
		[Vector3(0, 4.52, -3.55), 0.57, 0.47, "head", "head", 0.0],
		[Vector3(0, 4.52, -3.85), 0.47, 0.44, "head", "head", 0.0],
		[Vector3(0, 4.47, -4.15), 0.33, 0.39, "head", "head", 0.0],
		[Vector3(0, 4.42, -4.5), 0.29, 0.34, "head", "head", 0.0],
		[Vector3(0, 4.36, -4.82), 0.25, 0.27, "head", "head", 0.0],
		[Vector3(0, 4.3, -5.02), 0.16, 0.16, "head", "head", 0.0],
		[Vector3(0, 4.26, -5.08), 0.03, 0.03, "head", "head", 0.0],
	], 0.72)
	m.loft([
		[Vector3(0, 4.12, -3.15), 0.2, 0.12, "jaw", "head", 0.5],
		[Vector3(0, 4.07, -3.4), 0.46, 0.22, "jaw", "head", 0.2],
		[Vector3(0, 4.03, -3.8), 0.42, 0.2, "jaw", "jaw", 0.0],
		[Vector3(0, 4.0, -4.3), 0.28, 0.15, "jaw", "jaw", 0.0],
		[Vector3(0, 4.0, -4.7), 0.22, 0.12, "jaw", "jaw", 0.0],
		[Vector3(0, 4.03, -4.92), 0.05, 0.05, "jaw", "jaw", 0.0],
	], 0.75)
	for side: float in [-1.0, 1.0]:
		var s := "_l" if side < 0.0 else "_r"
		var x := side * 0.72
		m.loft([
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
		], 1.0, true, m.limb())
		for toe: float in [-0.5, 0.0, 0.5]:
			var dir := Vector3(sin(toe), 0, -cos(toe))
			var reach := 0.92 if toe == 0.0 else 0.76
			var base := Vector3(x, 0.13, -0.05)
			m.loft([
				[base, 0.12, 0.13, "foot" + s, "foot" + s, 0.0],
				[base + dir * reach * 0.3, 0.12, 0.12, "foot" + s, "foot" + s, 0.0],
				[base + dir * reach * 0.5 - Vector3(0, 0.03, 0), 0.09, 0.09, "foot" + s, "foot" + s, 0.0],
				[base + dir * reach * 0.72 - Vector3(0, 0.03, 0), 0.1, 0.09, "foot" + s, "foot" + s, 0.0],
				[base + dir * reach * 0.86 - Vector3(0, 0.05, 0), 0.04, 0.04, "foot" + s, "foot" + s, 0.0],
			], 1.0, false, m.thin(), 2)
			m.spike("foot" + s, base + dir * reach * 0.78, dir * 0.3 - Vector3(0, 0.11, 0), 0.055, Color(0.07, 0.06, 0.05))
		# Braccio corto con due dita
		m.loft([
			[Vector3(side * 0.52, 2.72, -2.02), 0.06, 0.08, "chest", "chest", 0.0],
			[Vector3(side * 0.62, 2.6, -2.02), 0.14, 0.17, "chest", "chest", 0.0],
			[Vector3(side * 0.66, 2.36, -1.96), 0.09, 0.11, "chest", "chest", 0.0],
			[Vector3(side * 0.65, 2.22, -2.1), 0.07, 0.09, "chest", "chest", 0.0],
			[Vector3(side * 0.62, 2.08, -2.26), 0.05, 0.05, "chest", "chest", 0.0],
		], 1.0, true, m.thin(), 2)
		for finger: float in [-0.04, 0.05]:
			m.spike("chest", Vector3(side * 0.62 + finger, 2.12, -2.24), Vector3(0, -0.17, -0.1), 0.03, Color(0.09, 0.07, 0.06))
		# Arcata sopra l'occhio, occhio, narice
		m.loft([
			[Vector3(side * 0.3, 4.84, -3.5), 0.04, 0.03, "head", "head", 0.0],
			[Vector3(side * 0.36, 4.87, -3.7), 0.1, 0.08, "head", "head", 0.0],
			[Vector3(side * 0.32, 4.85, -3.9), 0.09, 0.09, "head", "head", 0.0],
			[Vector3(side * 0.22, 4.76, -4.2), 0.03, 0.03, "head", "head", 0.0],
		], 1.0, false, m.thin(), 2)
		m.ball("head", Vector3(side * 0.4, 4.7, -3.82), 0.075, Color(0.75, 0.42, 0.07))
		m.ball("head", Vector3(side * 0.452, 4.703, -3.845), 0.034, Color(0.01, 0.01, 0.01))
		m.ball("head", Vector3(side * 0.14, 4.46, -4.99), 0.03, Color(0.03, 0.02, 0.02))
		# Denti nascosti dalle labbra a bocca chiusa
		for i in 10:
			var k := float(i) / 9.0
			var size := 0.13 + 0.07 * sin(k * PI * 1.3 + 0.4)
			m.spike("head", Vector3(side * lerpf(0.33, 0.13, k * k), 4.16, lerpf(-3.8, -4.93, k)), Vector3(0, -size, 0.03), 0.032, Color(0.62, 0.54, 0.38))
			m.spike("jaw", Vector3(side * lerpf(0.3, 0.1, k * k), 4.12, lerpf(-3.82, -4.8, k)), Vector3(0, size * 0.75, 0.02), 0.028, Color(0.62, 0.54, 0.38))
	# Interno della bocca
	m.mouth("head", 4.155, [[0.36, -3.5], [0.33, -3.9], [0.22, -4.4], [0.14, -4.86]])
	m.mouth("jaw", 4.165, [[0.36, -3.5], [0.33, -3.9], [0.22, -4.4], [0.14, -4.86]])


static func paint(p: Vector3, up: float) -> Color:
	var back := Color(0.17, 0.14, 0.11)
	var flank := Color(0.5, 0.4, 0.28)
	var under := Color(0.74, 0.65, 0.5)
	var c := flank.lerp(back, smoothstep(0.05, 0.75, up)) if up > 0.0 else flank.lerp(under, smoothstep(0.15, 0.9, -up))
	var stripe := smoothstep(0.1, 0.9, sin(p.z * 4.6 + sin(p.y * 3.1) * 1.1 + sin(p.z * 1.7)))
	c = c.lerp(back, stripe * 0.85 * smoothstep(-0.35, 0.3, up))
	# Zampe piu' scure e sporche verso il basso
	return c.lerp(Color(0.2, 0.17, 0.13), smoothstep(1.6, 0.3, p.y) * 0.75)
