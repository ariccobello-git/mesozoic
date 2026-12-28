class_name SaveGame
extends RefCounted
## Un solo salvataggio locale. Si scrive su un file temporaneo e poi si sostituisce,
## cosi' un'interruzione non rovina la partita precedente.

const PATH := "user://partita.json"
const VERSION := 1


static func exists() -> bool:
	return not read().is_empty()


## Dizionario vuoto se il file manca, e' rovinato o viene da un formato diverso.
static func read(path := PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary:
		return {}
	var data: Dictionary = parser.data
	if data.get("version") != VERSION or not data.has_all(["player", "vitals", "herd"]):
		return {}
	return data


static func write(data: Dictionary, path := PATH) -> bool:
	data["version"] = VERSION
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


static func erase(path := PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
