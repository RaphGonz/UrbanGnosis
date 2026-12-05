extends Node
## Captures d'écran du jeu (fenêtre, pas headless) : godot res://tests/fumee/captures.tscn -- <dossier>

var dossier := ""


func _ready() -> void:
	get_tree().current_scene = null
	dossier = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://captures"
	DirAccess.make_dir_recursive_absolute(dossier)
	Jeu.nouvelle_partie()
	await _attendre(1.0)
	_capturer("1_hub")
	Jeu.commencer_chapitre("chapitre.test")
	await _attendre(1.5)
	Interface.suite.emit()
	_capturer("2_carte")
	await _attendre(0.3)
	Interface.jouer_scene("scene.test_intro")
	await _attendre(0.3)
	_capturer("2a_dialogue")
	await _attendre(0.1)
	Interface.suite.emit()
	Interface.suite.emit()
	await _attendre(1.0)
	Jeu.carte.marqueur("Recrue").entrer()
	await _attendre(1.0)
	Interface.suite.emit()
	await _attendre(0.3)
	var m2: Marqueur = Jeu.carte.marqueur("Combat2")
	Jeu.carte.joueur.global_position = m2.global_position
	await _attendre(7.0)
	_capturer("3_combat_menu")
	Input.action_press("bas")
	Input.action_release("bas")
	var ev := InputEventAction.new()
	ev.action = "valider"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _attendre(0.5)
	_capturer("4_combat_cible")
	Jeu.combat_auto = true
	await _attendre(0.6)
	_capturer("5_combat_action")
	get_tree().quit()


func _attendre(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _capturer(nom: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dossier.path_join(nom + ".png"))
