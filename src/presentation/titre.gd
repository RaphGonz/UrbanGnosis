extends Control
## Écran titre : nouvelle partie, continuer, options, quitter.


func _ready() -> void:
	var fond := ColorRect.new()
	fond.color = Color(0.06, 0.07, 0.09)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	var titre := Label.new()
	titre.text = Interface.t("texte.ui.titre_jeu")
	titre.set_anchors_preset(Control.PRESET_CENTER_TOP)
	titre.position.y = 60
	titre.scale = Vector2(2, 2)
	add_child(titre)
	titre.position.x = (get_viewport_rect().size.x - titre.get_combined_minimum_size().x * 2) / 2
	Audio.musique(Jeu.regles_presentation().get("musiques", {}).get("titre", ""))
	_menu.call_deferred()


func _menu() -> void:
	while true:
		var i := await Interface.choisir("", [{texte = Interface.t("texte.ui.nouvelle_partie")},
				{texte = Interface.t("texte.ui.continuer"), actif = Sauvegarde.existe(1)},
				{texte = Interface.t("texte.ui.options")}, {texte = Interface.t("texte.ui.quitter")}],
				1 if Sauvegarde.existe(1) else 0, false)
		match i:
			0:
				Jeu.nouvelle_partie()
				return
			1:
				Jeu.continuer()
				return
			2:
				await Menus.options()
			3:
				get_tree().quit()
