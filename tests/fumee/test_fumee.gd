extends Node
## Test de fumée du jeu complet, sans écran : hub → chapitre de test → combats → recrue → boss → hub.
## godot --headless res://tests/fumee/test_fumee.tscn   (code 1 si une étape échoue)

var _echecs := 0


func _ready() -> void:
	get_tree().current_scene = null  # survit aux changements de carte
	Engine.time_scale = 8.0
	Jeu.combat_auto = true
	await _etapes()
	print("FUMÉE : %s" % ("OK" if _echecs == 0 else "%d échec(s)" % _echecs))
	get_tree().quit(1 if _echecs > 0 else 0)


func _process(_d: float) -> void:
	if Interface.occupe and Interface._dialogue.visible:
		Interface.suite.emit()  # passe les dialogues


func _verifier(ok: bool, message: String) -> void:
	print(("  ok   " if ok else "  ÉCHEC ") + message)
	if not ok:
		_echecs += 1


func _attendre(condition: Callable, limite_s := 60.0) -> bool:
	var debut := Time.get_ticks_msec()
	while not condition.call():
		if Time.get_ticks_msec() - debut > limite_s * 1000.0:
			return false
		await get_tree().process_frame
	return true


func _aller(nom: String) -> void:
	var m: Marqueur = Jeu.carte.marqueur(nom)
	Jeu.carte.joueur.global_position = m.global_position
	await get_tree().physics_frame
	await get_tree().physics_frame


func _etapes() -> void:
	var r := Donnees.registre
	Jeu.nouvelle_partie()
	_verifier(await _attendre(func(): return Jeu.carte != null and Jeu.carte.chapitre == ""), "hub chargé")
	_verifier(Jeu.carte.marqueurs().any(func(m): return m.type == "carrefour"), "carrefour présent")
	Jeu.commencer_chapitre("chapitre.test")
	_verifier(await _attendre(func(): return Jeu.carte != null and Jeu.carte.chapitre == "chapitre.test"), "chapitre de test chargé")
	_verifier(await _attendre(func(): return "sms.test.debut" in Jeu.etat.sms_recus, 5.0), "premier SMS reçu")
	for nom in ["Combat1", "Combat2"]:
		var groupe: String = Jeu.carte.marqueur(nom).cible
		await _aller(nom)
		_verifier(await _attendre(func(): return Jeu.en_combat, 5.0), "combat %s lancé" % nom)
		_verifier(await _attendre(func(): return not Jeu.en_combat, 120.0), "combat %s fini" % nom)
		_verifier(groupe in Jeu.etat.groupes_vaincus, "groupe %s vaincu" % groupe)
	await _aller("Coffre1")
	Jeu.carte.marqueur("Coffre1").interagir()
	_verifier(int(Jeu.etat.inventaire.get("objet.petit_soin", 0)) >= 2, "coffre ouvert")
	await _aller("Recrue")
	_verifier(await _attendre(func(): return "perso.violette" in Jeu.etat.equipe, 10.0), "recrue dans l'équipe")
	_verifier(Jeu.carte.joueur.suiveurs.size() == 1, "un suiveur derrière le protagoniste")
	await _aller("Boss")
	_verifier(await _attendre(func(): return Jeu.en_combat, 5.0), "boss lancé")
	_verifier(await _attendre(func(): return "chapitre.test" in Jeu.etat.chapitres_finis, 300.0), "chapitre fini")
	_verifier(await _attendre(func(): return Jeu.carte != null and Jeu.carte.chapitre == "", 30.0), "retour au hub")
	_verifier("perso.violette" in Jeu.etat.recrues, "Violette recrutée")
	_verifier(Sauvegarde.existe(1), "sauvegarde écrite")
	var lu := Sauvegarde.lire(1)
	_verifier(lu != null and "chapitre.test" in lu.chapitres_finis, "sauvegarde relue")
