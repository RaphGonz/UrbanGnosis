extends Node
## Génère cartes/test.tscn (chapitre de test) et cartes/hub.tscn s'ils n'existent pas.
## Ensuite, ce sont des cartes comme les autres : à modifier dans l'éditeur.
## godot --headless res://outils/creer_cartes_test.tscn [-- --forcer]

const M := "res://src/presentation/carte/marqueurs/"
const TUILES := "res://src/presentation/carte/tuiles_test.tres"
const T := 16


func _ready() -> void:
	var forcer := "--forcer" in OS.get_cmdline_user_args()
	if forcer or not FileAccess.file_exists("res://cartes/test.tscn"):
		_test()
	if forcer or not FileAccess.file_exists("res://cartes/hub.tscn"):
		_hub()
	get_tree().quit(0)


func _carte(nom: String, chapitre: String, salles: Array) -> Array:
	var racine: Node2D = Node2D.new()
	racine.name = nom
	racine.set_script(load("res://src/presentation/carte/carte.gd"))
	racine.set("chapitre", chapitre)
	var sol := TileMapLayer.new()
	sol.name = "Sol"
	sol.tile_set = load(TUILES)
	var murs := TileMapLayer.new()
	murs.name = "Murs"
	murs.tile_set = load(TUILES)
	var deco := Node2D.new()
	deco.name = "Deco"
	var marqueurs := Node2D.new()
	marqueurs.name = "Marqueurs"
	for n in [sol, murs, deco, marqueurs]:
		racine.add_child(n)
		n.owner = racine
	for s in salles:  # Rect2i en tuiles
		for x in range(s.position.x, s.end.x):
			for y in range(s.position.y, s.end.y):
				var bord: bool = x == s.position.x or y == s.position.y or x == s.end.x - 1 or y == s.end.y - 1
				if bord:
					murs.set_cell(Vector2i(x, y), 0, Vector2i(1, 0))
				else:
					sol.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))
	return [racine, marqueurs, murs, sol]


func _ouvrir(murs: TileMapLayer, sol: TileMapLayer, cellules: Array) -> void:
	for c in cellules:
		murs.erase_cell(c)
		sol.set_cell(c, 0, Vector2i(0, 0))


func _poser(racine: Node, parent: Node, type: String, nom: String, tuile: Vector2, props := {}) -> void:
	var m: Node2D = load(M + type + ".tscn").instantiate()
	m.name = nom
	m.position = tuile * T + Vector2(T, T) / 2.0
	for k in props:
		m.set(k, props[k])
	parent.add_child(m)
	m.owner = racine


func _sauver(racine: Node, chemin: String) -> void:
	var p := PackedScene.new()
	p.pack(racine)
	ResourceSaver.save(p, chemin)
	racine.free()
	print("écrit : ", chemin)


func _test() -> void:
	var a := _carte("Test", "chapitre.test", [Rect2i(0, 0, 14, 10), Rect2i(13, 2, 14, 7), Rect2i(26, 0, 12, 10)])
	var racine: Node = a[0]
	var mq: Node = a[1]
	_ouvrir(a[2], a[3], [Vector2i(13, 4), Vector2i(13, 5), Vector2i(26, 4), Vector2i(26, 5)])
	_poser(racine, mq, "depart", "Depart", Vector2(2, 5))
	_poser(racine, mq, "dialogue", "Intro", Vector2(4, 5), {cible = "scene.test_intro", taille = Vector2(16, 64)})
	_poser(racine, mq, "pnj", "Passant", Vector2(3, 2), {cible = "pnj.test_passant"})
	_poser(racine, mq, "combat", "Combat1", Vector2(9, 5), {cible = "groupe.test_1"})
	_poser(racine, mq, "coffre", "Coffre1", Vector2(11, 1), {cible = "objet.petit_soin", quantite = 2})
	_poser(racine, mq, "recrue", "Recrue", Vector2(15, 5), {cible = "scene.test_recrue", taille = Vector2(16, 64)})
	_poser(racine, mq, "distributeur", "Distributeur", Vector2(17, 3))
	_poser(racine, mq, "sauvegarde", "Sauvegarde", Vector2(19, 3))
	_poser(racine, mq, "combat", "Combat2", Vector2(22, 5), {cible = "groupe.test_2"})
	_poser(racine, mq, "coffre", "Coffre2", Vector2(24, 7), {cible = "billets", quantite = 30})
	_poser(racine, mq, "combat", "Combat3", Vector2(29, 5), {cible = "groupe.test_3"})
	_poser(racine, mq, "boss", "Boss", Vector2(34, 5), {taille = Vector2(24, 48)})
	_sauver(racine, "res://cartes/test.tscn")


func _hub() -> void:
	var a := _carte("Hub", "", [Rect2i(0, 0, 20, 12)])
	var racine: Node = a[0]
	var mq: Node = a[1]
	_poser(racine, mq, "depart", "Depart", Vector2(10, 9))
	_poser(racine, mq, "carrefour", "Carrefour", Vector2(10, 2))
	_poser(racine, mq, "sauvegarde", "Sauvegarde", Vector2(17, 9))
	var i := 0
	for p in ["perso.violette", "perso.barbe_bleue", "perso.blanchard", "perso.le_roux",
			"perso.rosie", "perso.olivier", "perso.jaunathan", "perso.brunehilde"]:
		_poser(racine, mq, "perso", p.trim_prefix("perso.").capitalize().replace(" ", ""),
				Vector2(3 + (i % 4) * 4, 5 + (i / 4) * 2), {cible = p})
		i += 1
	_sauver(racine, "res://cartes/hub.tscn")
