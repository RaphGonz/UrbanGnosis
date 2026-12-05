extends Node
## Autoload : actions de jeu (clavier + manette par défaut) et touches choisies par le joueur
## (user://options.cfg, section [touches]).

const ACTIONS := {
	"haut": [KEY_UP, KEY_W, JOY_BUTTON_DPAD_UP],
	"bas": [KEY_DOWN, KEY_S, JOY_BUTTON_DPAD_DOWN],
	"gauche": [KEY_LEFT, KEY_A, JOY_BUTTON_DPAD_LEFT],
	"droite": [KEY_RIGHT, KEY_D, JOY_BUTTON_DPAD_RIGHT],
	"valider": [KEY_ENTER, KEY_SPACE, KEY_E, JOY_BUTTON_A],
	"annuler": [KEY_BACKSPACE, KEY_X, JOY_BUTTON_B],
	"menu": [KEY_ESCAPE, KEY_TAB, JOY_BUTTON_START],
	"vitesse": [KEY_V, JOY_BUTTON_Y],
	"debug": [KEY_F1],
}
const CLAVIER_MAX := 0x1000000  # au-delà : bouton de manette (valeurs de JOY_BUTTON_*)


func _ready() -> void:
	for action in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.3)
		InputMap.action_erase_events(action)
		for code in ACTIONS[action]:
			InputMap.action_add_event(action, _evenement(action, code))
	for axe in [["gauche", JOY_AXIS_LEFT_X, -1.0], ["droite", JOY_AXIS_LEFT_X, 1.0],
			["haut", JOY_AXIS_LEFT_Y, -1.0], ["bas", JOY_AXIS_LEFT_Y, 1.0]]:
		var m := InputEventJoypadMotion.new()
		m.axis = axe[1]
		m.axis_value = axe[2]
		InputMap.action_add_event(axe[0], m)
	var cfg := ConfigFile.new()
	if cfg.load(Options.FICHIER) == OK and cfg.has_section("touches"):
		for action in cfg.get_section_keys("touches"):
			changer_touche(action, cfg.get_value("touches", action), false)


func _evenement(_action: String, code: int) -> InputEvent:
	if code in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_Y, JOY_BUTTON_START, JOY_BUTTON_DPAD_UP,
			JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT] and code < 32:
		var b := InputEventJoypadButton.new()
		b.button_index = code
		return b
	var k := InputEventKey.new()
	k.physical_keycode = code
	return k


## Remplace la première touche clavier d'une action.
func changer_touche(action: String, keycode: int, sauver := true) -> void:
	if not InputMap.has_action(action):
		return
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			InputMap.action_erase_event(action, e)
			break
	var k := InputEventKey.new()
	k.physical_keycode = keycode
	InputMap.action_add_event(action, k)
	if sauver:
		var cfg := ConfigFile.new()
		cfg.load(Options.FICHIER)
		cfg.set_value("touches", action, keycode)
		cfg.save(Options.FICHIER)


func nom_touche(action: String) -> String:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			return OS.get_keycode_string(e.physical_keycode)
	return "?"
