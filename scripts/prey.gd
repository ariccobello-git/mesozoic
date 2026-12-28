class_name Prey
extends Dinosaur
## Edmontosaurus del branco: bruca, beve, sta in guardia, fugge, puo' essere ferito e ucciso.

enum Mood { GRAZE, WALK, DRINK, ALERT, FLEE, DEAD }

const GIVE_UP_DISTANCE := 48.0
const SPRINT_SECONDS := 7.0

var mood := Mood.GRAZE
var health := 100.0
## Cibo rimasto nella carcassa.
var food := 0.0
var _energy := 1.0
var _clock := 0.0
var _thirst := randf_range(0.0, 90.0)
var _goal := Vector3.ZERO


func _init(size := 1.0) -> void:
	super(Edmontosaurus)
	scale = Vector3.ONE * size
	health = 100.0 * size
	food = 90.0 * size


func is_dead() -> bool:
	return mood == Mood.DEAD


## Distanza a cui si accorge del predatore: chi corre o ruggisce viene notato prima.
static func notice_distance(threat_speed: float, roaring: bool) -> float:
	if roaring:
		return 45.0
	if threat_speed > 3.0:
		return 34.0
	return 20.0 if threat_speed > 0.4 else 13.0


func hurt(damage: float) -> void:
	health -= damage
	if health <= 0.0:
		_die()
	else:
		_run()


func alarm() -> void:
	if mood != Mood.DEAD and mood != Mood.FLEE:
		_run()


func think(delta: float, threat: Dinosaur, center: Vector3, world: World) -> void:
	if mood == Mood.DEAD:
		speed = 0.0
		reach_goal = 0.0
		fallen = move_toward(fallen, 1.0, delta * 1.1)
		return
	_clock -= delta
	_thirst += delta
	_bleed(delta)
	if mood == Mood.DEAD:
		return
	var away := position - threat.position if threat != null else Vector3(999, 0, 0)
	away.y = 0.0
	var gap := away.length()
	var notice := 0.0 if threat == null else notice_distance(threat.speed, threat.is_roaring())
	if mood != Mood.FLEE:
		if gap < notice * 0.6:
			_run()
		elif gap < notice and mood != Mood.ALERT:
			mood = Mood.ALERT
			_clock = 4.0
	var target_speed := 0.0
	var heading := rotation.y
	match mood:
		Mood.GRAZE:
			reach_goal = 1.0
			if _clock <= 0.0:
				_choose_walk(center, world)
		Mood.DRINK:
			reach_goal = 1.0
			if _clock <= 0.0:
				_thirst = 0.0
				_choose_walk(center, world)
		Mood.WALK:
			reach_goal = 0.0
			target_speed = species.WALK_SPEED * scale.x
			heading = _toward(_goal - position)
			var at_water := _thirst > 120.0 and world.is_shore(mouth())
			if at_water or _clock <= 0.0 or position.distance_to(_goal) < 3.0:
				mood = Mood.DRINK if at_water else Mood.GRAZE
				_clock = randf_range(7.0, 15.0)
		Mood.ALERT:
			# Testa alta, rivolto al pericolo.
			reach_goal = 0.0
			heading = _toward(-away)
			if _clock <= 0.0:
				mood = Mood.GRAZE
				_clock = 3.0
		Mood.FLEE:
			reach_goal = 0.0
			_energy = maxf(_energy - delta / SPRINT_SECONDS, 0.0)
			target_speed = species.RUN_SPEED * lerpf(0.78, 1.0, scale.x) * (1.0 if _energy > 0.0 else 0.6)
			if health < 60.0 * scale.x:
				target_speed *= 0.7
			var escape := away.normalized()
			# Vicino al bordo della mappa o al lago devia invece di fermarsi.
			var edge := Vector3(position.x, 0, position.z)
			escape -= edge.normalized() * smoothstep(World.LIMIT * 0.65, World.LIMIT, edge.length()) * 1.4
			var lake := position - world.lake_center()
			lake.y = 0.0
			escape += lake.normalized() * smoothstep(World.LAKE_RADIUS + 14.0, World.LAKE_RADIUS, lake.length()) * 1.2
			heading = _toward(escape)
			if gap > GIVE_UP_DISTANCE:
				mood = Mood.ALERT
				_clock = 5.0
	if mood != Mood.FLEE:
		_energy = minf(_energy + delta / 20.0, 1.0)
	speed = move_toward(speed, target_speed, (6.0 if mood == Mood.FLEE else 2.0) * delta)
	rotation.y = rotate_toward(rotation.y, heading, (2.2 if mood == Mood.FLEE else 0.9) * delta)
	if speed > 0.01:
		position = world.move(position, forward() * speed * delta, body(), forward())
	set_ground(world)


## Le ferite gravi sanguinano, quelle lievi guariscono.
func _bleed(delta: float) -> void:
	if health < 60.0 * scale.x:
		health -= delta * 0.8
		if health <= 0.0:
			_die()
	else:
		health = minf(health + delta * 0.3, 100.0 * scale.x)


func _choose_walk(center: Vector3, world: World) -> void:
	mood = Mood.WALK
	_clock = randf_range(5.0, 11.0)
	if _thirst > 120.0:
		_clock = 60.0
		_goal = world.lake_center()
	else:
		_goal = center + Vector3(randf_range(-16, 16), 0, randf_range(-16, 16))


func _run() -> void:
	mood = Mood.FLEE


func _die() -> void:
	health = 0.0
	mood = Mood.DEAD


func _toward(direction: Vector3) -> float:
	return atan2(-direction.x, -direction.z)


func to_save() -> Dictionary:
	return {"x": position.x, "z": position.z, "turn": rotation.y, "size": scale.x, "health": health, "food": food}


static func from_save(data: Dictionary) -> Prey:
	var prey := Prey.new(clampf(float(data["size"]), 0.3, 1.2))
	prey.position = Vector3(float(data["x"]), 0, float(data["z"]))
	prey.rotation.y = float(data["turn"])
	prey.health = float(data["health"])
	prey.food = float(data["food"])
	if prey.health <= 0.0:
		prey.mood = Mood.DEAD
		prey.fallen = 1.0
	return prey
