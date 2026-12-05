extends GutTest

const DATA := "res://data"
const TMP := "user://tests_registre"

var _n := 0


func before_all() -> void:
	_supprimer(TMP)


func after_all() -> void:
	_supprimer(TMP)


# --- Données du jeu

func test_donnees_du_jeu_valides() -> void:
	var r := Registre.new()
	assert_true(r.charger(DATA), "\n".join(r.erreurs))


func test_acces_par_id() -> void:
	var r := _charge(DATA)
	assert_eq(r.obtenir("element.foudre").nom, "texte.element.foudre")
	assert_eq(r.texte("texte.element.foudre"), "Foudre")
	assert_has(r.ids("element"), "element.foudre")
	assert_has(r.ids("chapitre"), "chapitre.prologue")
	assert_eq(r.dialogues("perso.red").perso, "perso.red")
	assert_eq(float(r.balance("degats.k_defense")), 50.0)
	assert_true(r.contient(r.obtenir("chapitre.prologue").musique))


func test_definitions_en_lecture_seule() -> void:
	var foudre := _charge(DATA).obtenir("element.foudre")
	assert_true(foudre.is_read_only())
	assert_true(foudre.bat.is_read_only())


# --- Erreurs

func test_json_illisible() -> void:
	var d := _dossier({"elements.json": "{ oups"})
	var r := Registre.new()
	assert_false(r.charger(d))
	assert_string_contains(r.erreurs[0], "elements.json : JSON illisible, ligne")


func test_dossier_sans_json() -> void:
	assert_false(Registre.new().charger(TMP.path_join("absent")))


func test_id_en_double() -> void:
	var f := _base()
	f["objets.json"] = {"objets": [{"id": "element.a"}]}
	assert_erreur(f, "ID en double 'element.a'")


func test_reference_inconnue() -> void:
	var f := _base()
	f["elements.json"].elements[1].bat = ["element.z"]
	assert_erreur(f, "référence inconnue 'element.z'")


func test_texte_manquant() -> void:
	var f := _base()
	f["elements.json"].elements[1].nom = "texte.element.z"
	assert_erreur(f, "texte manquant 'texte.element.z'")


# --- Rechargement

func test_echec_garde_les_donnees_precedentes() -> void:
	var d := _dossier(_base())
	var r := _charge(d)
	_ecrire(d, "elements.json", "{ oups")
	assert_false(r.recharger())
	assert_true(r.contient("element.a"))


func test_rechargement_a_chaud() -> void:
	var f := _base()
	var d := _dossier(f)
	var r := _charge(d)
	assert_false(r.a_change())
	f["elements.json"].elements.append({"id": "element.c"})
	_ecrire(d, "elements.json", f["elements.json"])
	assert_true(r.a_change())
	assert_true(r.recharger())
	assert_true(r.contient("element.c"))
	assert_false(r.a_change())


# --- Outils

func assert_erreur(fichiers: Dictionary, attendu: String) -> void:
	var r := Registre.new()
	assert_false(r.charger(_dossier(fichiers)))
	assert_string_contains("\n".join(r.erreurs), attendu)


func _base() -> Dictionary:
	return {
		"textes/fr.json": {"texte.element.a": "A"},
		"elements.json": {"elements": [
			{"id": "element.a", "nom": "texte.element.a"},
			{"id": "element.b", "nom": "texte.element.a", "bat": ["element.a"]},
		]},
	}


func _charge(dossier: String) -> Registre:
	var r := Registre.new()
	assert_true(r.charger(dossier), "\n".join(r.erreurs))
	return r


func _dossier(fichiers: Dictionary) -> String:
	_n += 1
	var d := TMP.path_join(str(_n))
	for rel in fichiers:
		_ecrire(d, rel, fichiers[rel])
	return d


func _ecrire(dossier: String, rel: String, contenu: Variant) -> void:
	var chemin := dossier.path_join(rel)
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	f.store_string(contenu if contenu is String else JSON.stringify(contenu))
	f.close()


func _supprimer(dossier: String) -> void:
	var d := DirAccess.open(dossier)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)
	for s in d.get_directories():
		_supprimer(dossier.path_join(s))
	DirAccess.remove_absolute(dossier)
