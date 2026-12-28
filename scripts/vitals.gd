class_name Vitals
extends RefCounted
## Bisogni del T. rex, da 0 a 100. I tempi sono compressi rispetto alla realta'.

const FOOD_MINUTES := 14.0
const WATER_MINUTES := 9.0
const SPRINT_SECONDS := 13.0
const REST_SECONDS := 22.0

var health := 100.0
var energy := 100.0
var food := 70.0
var water := 70.0
var seconds := 0.0
## Dopo uno sfinimento serve recuperare un po' prima di correre di nuovo.
var winded := false


func update(delta: float, running: bool) -> void:
	seconds += delta
	var effort := 2.0 if running else 1.0
	food = maxf(food - delta * effort * 100.0 / (FOOD_MINUTES * 60.0), 0.0)
	water = maxf(water - delta * effort * 100.0 / (WATER_MINUTES * 60.0), 0.0)
	if running:
		energy = maxf(energy - delta * 100.0 / SPRINT_SECONDS, 0.0)
		if energy == 0.0:
			winded = true
	else:
		# Affamato o assetato recupera piu' lentamente.
		var shape := 1.0 if minf(food, water) > 20.0 else 0.45
		energy = minf(energy + delta * shape * 100.0 / REST_SECONDS, 100.0)
		if energy > 25.0:
			winded = false
	if food == 0.0 or water == 0.0:
		health = maxf(health - delta * 1.2, 0.0)
	elif minf(food, water) > 35.0:
		health = minf(health + delta * 0.5, 100.0)


func can_run() -> bool:
	return energy > 0.0 and not winded


func is_dead() -> bool:
	return health <= 0.0


func to_save() -> Dictionary:
	return {"health": health, "energy": energy, "food": food, "water": water, "seconds": seconds}


static func from_save(data: Dictionary) -> Vitals:
	var vitals := Vitals.new()
	vitals.health = clampf(float(data["health"]), 0.0, 100.0)
	vitals.energy = clampf(float(data["energy"]), 0.0, 100.0)
	vitals.food = clampf(float(data["food"]), 0.0, 100.0)
	vitals.water = clampf(float(data["water"]), 0.0, 100.0)
	vitals.seconds = maxf(float(data["seconds"]), 0.0)
	return vitals
