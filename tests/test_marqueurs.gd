extends GutTest

const DOSSIER := "res://src/presentation/carte/marqueurs/"


func test_une_scene_par_type() -> void:
	for t in Marqueur.TYPES:
		var scene: PackedScene = load(DOSSIER + t + ".tscn")
		assert_not_null(scene, t)
		var m := scene.instantiate() as Marqueur
		assert_not_null(m, t)
		if m:
			assert_eq(m.type, t)
			m.free()


func test_modele_de_carte() -> void:
	var carte := (load("res://cartes/modele.tscn") as PackedScene).instantiate() as Carte
	assert_not_null(carte)
	assert_eq((carte.get_node("Marqueurs/Depart") as Marqueur).type, "depart")
	carte.free()
