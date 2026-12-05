class_name RoueTypes
extends Node2D
## Roue des types autour d'un perso (règle choisir_type_debut, ex. Rosie saine).
## Gauche/droite (ou haut/bas) tourne, valider choisit. On ne peut pas annuler.

signal choisi(element: String)

const RAYON := 26.0
var types: Array = []
var index := 0
var _nom := Label.new()


static func choisir(parent: Node, centre: Vector2, p_types: Array, depart := "") -> String:
	var roue := RoueTypes.new()
	roue.types = p_types
	roue.index = maxi(0, p_types.find(depart))
	roue.position = centre
	roue.z_index = 30
	parent.add_child(roue)
	var e: String = await roue.choisi
	roue.queue_free()
	return e


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nom.size = Vector2(96, 10)
	_nom.position = Vector2(-48, RAYON + 8)
	add_child(_nom)
	_rafraichir()


func _rafraichir() -> void:
	_nom.text = Interface.nom(types[index])
	queue_redraw()


func _couleur(element: String) -> Color:
	return Color.html(Donnees.registre.obtenir(element).get("couleur_rgb", "#ffffff"))


func _draw() -> void:
	for i in types.size():
		var angle := TAU * (i - index) / types.size() - PI / 2
		var p := Vector2(cos(angle), sin(angle)) * RAYON
		var rayon := 6.0 if i == index else 4.0
		draw_circle(p, rayon, _couleur(types[i]))
		draw_arc(p, rayon, 0, TAU, 16, Color(1, 0.9, 0.3) if i == index else Color(0, 0, 0, 0.6), 1.0)


func _unhandled_input(ev: InputEvent) -> void:
	var pas := 0
	if ev.is_action_pressed("droite") or ev.is_action_pressed("bas"):
		pas = 1
	elif ev.is_action_pressed("gauche") or ev.is_action_pressed("haut"):
		pas = -1
	elif ev.is_action_pressed("valider"):
		choisi.emit(types[index])
	else:
		return
	if pas != 0:
		index = wrapi(index + pas, 0, types.size())
		Audio.evenement("menu_curseur")
		_rafraichir()
	get_viewport().set_input_as_handled()
