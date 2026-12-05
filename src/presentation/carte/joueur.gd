class_name Joueur
extends CharacterBody2D
## Le protagoniste sur la carte. L'équipe le suit à la queue leu leu (historique des positions).
## Vitesse, écart des suiveurs et taille de collision : feedback.json, regles.carte.

var visuel: Visuel
var suiveurs: Array[Visuel] = []
var _historique: Array[Vector2] = []
var _capteur := Area2D.new()
var _proches: Array = []
var camera := Camera2D.new()


func _ready() -> void:
	var regles: Dictionary = Jeu.regles_presentation().get("carte", {})
	var forme := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(regles.get("collision_largeur", 10), regles.get("collision_hauteur", 6))
	forme.shape = rect
	forme.position.y = -rect.size.y / 2.0
	add_child(forme)
	collision_layer = 1
	collision_mask = 1
	_capteur.collision_layer = 0
	_capteur.collision_mask = 2
	var f2 := CollisionShape2D.new()
	var cercle := CircleShape2D.new()
	cercle.radius = float(regles.get("portee_interaction", 14))
	f2.shape = cercle
	_capteur.add_child(f2)
	_capteur.area_entered.connect(func(a): _proches.append(a.get_parent()))
	_capteur.area_exited.connect(func(a): _proches.erase(a.get_parent()))
	add_child(_capteur)
	camera.position_smoothing_enabled = true
	camera.zoom = Vector2.ONE * float(regles.get("zoom", 1.0))
	add_child(camera)


func placer_equipe(equipe: Array) -> void:
	if visuel:
		visuel.queue_free()
	for s in suiveurs:
		s.queue_free()
	suiveurs.clear()
	if equipe.is_empty():
		return
	visuel = Visuel.creer(equipe[0])
	add_child(visuel)
	for p in equipe.slice(1):
		var s := Visuel.creer(p)
		s.position = position
		get_parent().add_child.call_deferred(s)
		suiveurs.append(s)
	_historique.clear()


func _physics_process(_delta: float) -> void:
	var repos := Visuel.pose("carte_repos")
	var pose_marche := Visuel.pose("carte_marche")
	var pose_course := Visuel.pose("carte_course")
	if not _peut_bouger():
		velocity = Vector2.ZERO
		for v in [visuel] + suiveurs:  # garde une pose de scène, arrête seulement la marche
			if v and v.pose_actuelle in [pose_marche, pose_course]:
				v.jouer(repos)
		return
	var dir := Input.get_vector("gauche", "droite", "haut", "bas")
	var regles: Dictionary = Jeu.regles_presentation().get("carte", {})
	var court := Input.is_action_pressed("annuler")  # maintenir Annuler pour courir
	var pose_mouvement := pose_course if court else pose_marche
	velocity = dir * float(regles.get("vitesse_course" if court else "vitesse_marche", 90))
	var avant := global_position
	move_and_slide()
	if visuel:
		visuel.orienter(dir)
		visuel.jouer(pose_mouvement if velocity.length() > 0.1 else repos)
	if global_position.distance_to(avant) > 0.1:
		_historique.push_front(global_position)
		var ecart := int(regles.get("ecart_suiveurs", 14))
		if _historique.size() > ecart * (suiveurs.size() + 1):
			_historique.resize(ecart * (suiveurs.size() + 1))
		for i in suiveurs.size():
			var k := mini((i + 1) * ecart, _historique.size() - 1)
			var cible := _historique[k]
			suiveurs[i].orienter(cible - suiveurs[i].global_position)
			suiveurs[i].global_position = cible
			suiveurs[i].jouer(pose_mouvement)
	else:
		for s in suiveurs:
			s.jouer(repos)


func _peut_bouger() -> bool:
	return not Interface.occupe and not Jeu.en_combat and not get_tree().paused


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("valider") and _peut_bouger():
		var proche: Marqueur = null
		for m in _proches:
			if m is Marqueur and m.interactif() and (proche == null or
					m.global_position.distance_to(global_position) < proche.global_position.distance_to(global_position)):
				proche = m
		if proche:
			get_viewport().set_input_as_handled()
			proche.interagir()


## Visuels de l'équipe pour le combat (protagoniste d'abord).
func visuels_equipe() -> Array:
	return [visuel] + suiveurs
