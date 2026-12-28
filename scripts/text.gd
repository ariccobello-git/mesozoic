class_name Text
## Testi dell'interfaccia in italiano e inglese.

static var lang := "it"

const STRINGS := {
	"play": ["Gioca", "Play"],
	"measure": ["Misura le prestazioni", "Measure performance"],
	"language": ["English", "Italiano"],
	"quit": ["Esci", "Quit"],
	"back": ["Torna al menu", "Back to menu"],
	"version": ["Prova tecnica %s", "Technical test %s"],
	"hud_controls": [
		"Levetta sinistra o frecce: muovi    Levetta destra: guarda    RT: corri    A oppure OK: ruggisci    Menu oppure Indietro: esci",
		"Left stick or arrows: move    Right stick: look    RT: run    A or OK: roar    Menu or Back: exit"],
	"fps": ["%d FPS", "%d FPS"],
	"no_pad": ["Nessun controller collegato", "No controller connected"],
	"pad": ["Controller: %s", "Controller: %s"],
	"last_input": ["Ultimo comando: %s", "Last input: %s"],
	"measuring": ["Misura %d di %d: %s", "Test %d of %d: %s"],
	"measuring_hint": ["Dura circa un minuto. Non premere nulla.", "Takes about a minute. Do not press anything."],
	"results": ["Risultati", "Results"],
	"photo": ["Fotografa questa schermata e inviala nella chat.", "Take a photo of this screen and send it in the chat."],
	"col_test": ["Scena", "Scene"],
	"col_avg": ["FPS medi", "Average FPS"],
	"col_low": ["1% peggiore", "Worst 1%"],
	"t_base": ["1080p, un animale, poca vegetazione", "1080p, one animal, sparse plants"],
	"t_forest": ["1080p, 12 animali, foresta", "1080p, 12 animals, forest"],
	"t_shadow": ["1080p, foresta con ombre", "1080p, forest with shadows"],
	"t_540": ["540p, foresta senza ombre", "540p, forest without shadows"],
	"t_720": ["720p, foresta con ombre", "720p, forest with shadows"],
}


static func t(key: String) -> String:
	return STRINGS[key][0 if lang == "it" else 1]


static func toggle() -> void:
	lang = "en" if lang == "it" else "it"
