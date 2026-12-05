class_name Liste
extends PanelContainer
## Menu vertical au clavier / à la manette. Entrée : {texte, droite, actif}.
## choisir() attend le choix : index, ou -1 si le joueur annule.

signal choisi(index: int)
signal deplace(index: int)

var entrees: Array = []
var index := 0
var annulable := true
var _boite := VBoxContainer.new()
var _titre := Label.new()


func _init(p_titre := "", p_entrees := [], p_index := 0) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var v := VBoxContainer.new()
	add_child(v)
	_titre.text = p_titre
	_titre.visible = p_titre != ""
	v.add_child(_titre)
	v.add_child(_boite)
	definir(p_entrees, p_index)


func definir(p_entrees: Array, p_index := 0) -> void:
	entrees = p_entrees
	index = clampi(p_index, 0, maxi(0, entrees.size() - 1))
	for n in _boite.get_children():
		n.queue_free()
	for e in entrees:
		var h := HBoxContainer.new()
		var g := Label.new()
		g.text = e.get("texte", "")
		g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var d := Label.new()
		d.text = e.get("droite", "")
		h.add_child(g)
		h.add_child(d)
		_boite.add_child(h)
	_rafraichir()


func choisir() -> int:
	grab_focus.call_deferred()
	return await choisi


func _rafraichir() -> void:
	for i in _boite.get_child_count():
		var h: HBoxContainer = _boite.get_child(i)
		var actif: bool = entrees[i].get("actif", true)
		var couleur := Color.WHITE if actif else Color(0.5, 0.5, 0.5)
		if i == index:
			couleur = Color(1, 0.9, 0.3) if actif else Color(0.7, 0.6, 0.3)
		for l in h.get_children():
			l.modulate = couleur
		(h.get_child(0) as Label).text = ("> " if i == index else "  ") + entrees[i].get("texte", "")


func _unhandled_input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or entrees.is_empty() and not ev.is_action_pressed("annuler"):
		return
	if ev.is_action_pressed("bas") or ev.is_action_pressed("haut"):
		index = wrapi(index + (1 if ev.is_action_pressed("bas") else -1), 0, entrees.size())
		_rafraichir()
		Audio.evenement("menu_curseur")
		deplace.emit(index)
	elif ev.is_action_pressed("valider") and not entrees.is_empty():
		if entrees[index].get("actif", true):
			choisi.emit(index)
		else:
			Audio.evenement("action_refusee")
			var t := create_tween()
			t.tween_property(self, "position:x", position.x + 3, 0.04)
			t.tween_property(self, "position:x", position.x, 0.04)
	elif ev.is_action_pressed("annuler") and annulable:
		choisi.emit(-1)
	else:
		return
	get_viewport().set_input_as_handled()
