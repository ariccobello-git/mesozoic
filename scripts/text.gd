class_name Text
## Testi dell'interfaccia in italiano e inglese.

static var lang := "it"

const STRINGS := {
	"continue": ["Continua", "Continue"],
	"play": ["Gioca", "Play"],
	"new": ["Nuova partita", "New game"],
	"measure": ["Misura le prestazioni", "Measure performance"],
	"language": ["English", "Italiano"],
	"quit": ["Esci", "Quit"],
	"back": ["Torna al menu", "Back to menu"],
	"version": ["Versione %s", "Version %s"],
	"confirm_title": ["Iniziare da capo?", "Start over?"],
	"confirm_text": ["La partita salvata verrà cancellata.", "Your saved game will be deleted."],
	"confirm_yes": ["Inizia da capo", "Start over"],
	"died_food": ["Sei morto di fame", "You starved"],
	"died_water": ["Sei morto di sete", "You died of thirst"],
	"lived": ["Hai vissuto %d min e %02d s.", "You lived for %d min %02d s."],
	"health": ["Salute", "Health"],
	"energy": ["Energia", "Stamina"],
	"food": ["Cibo", "Food"],
	"water": ["Acqua", "Water"],
	"do_eat": ["A oppure OK: mangia", "A or OK: eat"],
	"do_drink": ["A oppure OK: bevi", "A or OK: drink"],
	"do_bite": ["A oppure OK: mordi", "A or OK: bite"],
	"smell_water": ["Fiuti l'acqua: %s, %d m", "You smell water: %s, %d m"],
	"smell_food": ["Fiuti una preda: %s, %d m", "You smell prey: %s, %d m"],
	"ahead": ["davanti", "ahead"],
	"behind": ["dietro", "behind"],
	"left": ["a sinistra", "to the left"],
	"right": ["a destra", "to the right"],
	"help": [
		"Muovi: levetta sinistra o frecce    Corri: RT o due volte avanti    Ruggisci: Y oppure A e OK    Esci e salva: Menu o Indietro",
		"Move: left stick or arrows    Run: RT or forward twice    Roar: Y, or A and OK    Save and exit: Menu or Back"],
	"fps": ["%d FPS a %dp", "%d FPS at %dp"],
	"no_pad": ["Nessun controller collegato", "No controller connected"],
	"pad": ["Controller: %s", "Controller: %s"],
	"measuring": ["Misura %d di %d: %s", "Test %d of %d: %s"],
	"measuring_hint": ["Dura circa un minuto. Non premere nulla.", "Takes about a minute. Do not press anything."],
	"results": ["Risultati", "Results"],
	"photo": ["Fotografa questa schermata e inviala nella chat.", "Take a photo of this screen and send it in the chat."],
	"col_test": ["Scena", "Scene"],
	"col_avg": ["FPS medi", "Average FPS"],
	"col_low": ["1% peggiore", "Worst 1%"],
	"col_cpu": ["CPU ms", "CPU ms"],
	"t_1080": ["1080p, foresta e 7 animali", "1080p, forest and 7 animals"],
	"t_720": ["720p, foresta e 7 animali", "720p, forest and 7 animals"],
	"t_540": ["540p, foresta e 7 animali", "540p, forest and 7 animals"],
	"t_alone": ["1080p, foresta e 1 animale", "1080p, forest and 1 animal"],
	"t_bare": ["1080p, 7 animali senza piante", "1080p, 7 animals, no plants"],
}


static func t(key: String) -> String:
	return STRINGS[key][0 if lang == "it" else 1]


static func toggle() -> void:
	lang = "en" if lang == "it" else "it"
