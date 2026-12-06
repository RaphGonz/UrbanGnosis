@tool
class_name Marqueur
extends Node2D
## Point ou zone posé sur une carte dans l'éditeur. Le type vient de la scène (marqueurs/<type>.tscn).
## La cible est un ID de data/, ou le nom d'une autre porte. Voir MODE_EMPLOI.md.
## En jeu : zone invisible (Area2D de la taille du marqueur) + apparence pour les objets visibles.

const TYPES := ["depart", "combat", "boss", "coffre", "porte", "pnj", "distributeur", "sauvegarde",
		"activable", "cable", "embranchement", "dialogue", "recrue", "perso", "carrefour"]
## Types qui se déclenchent en entrant dans la zone ; les autres demandent « valider ».
const A_L_ENTREE := ["combat", "boss", "porte", "embranchement", "dialogue", "recrue"]
const TAILLE_REPERE := 16.0

@export_enum("depart", "combat", "boss", "coffre", "porte", "pnj", "distributeur", "sauvegarde", "activable",
		"cable", "embranchement", "dialogue", "recrue", "perso", "carrefour") var type: String = "depart":
	set(v):
		type = v
		queue_redraw()
## combat : groupe.* ; coffre : objet.* ou "billets" ; porte : nom de la porte d'arrivée ; pnj : pnj.* ;
## dialogue : scene.* ; recrue : scene.* (facultatif) ; perso : perso.* ; activable : nom d'événement ;
## embranchement : nom du chemin (ex. "boueux", "facile").
@export var cible: String = "":
	set(v):
		cible = v
		queue_redraw()
@export_range(1, 999) var quantite: int = 1
## Taille de la zone, en pixels, centrée sur le marqueur.
@export var taille: Vector2 = Vector2(TAILLE_REPERE, TAILLE_REPERE):
	set(v):
		taille = v
		queue_redraw()
## Zone : ne se déclenche qu'une fois.
@export var une_fois: bool = true

var _zone: Area2D
var _arme := true       ## une zone se réarme quand le joueur en sort
var _replique := 0
var visuel: Visuel = null


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var couleur := Color.from_hsv(TYPES.find(type) / float(TYPES.size()), 0.7, 0.9, 0.35)
	var rect := Rect2(-taille / 2, taille)
	draw_rect(rect, couleur)
	draw_rect(rect, Color(couleur, 1.0), false, 1.0)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(0, -2),
			type + (" " + cible if cible else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 8)


# --- En jeu

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if _deja_fait():
		queue_free()
		return
	_zone = Area2D.new()
	var forme := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = taille
	forme.shape = rect
	_zone.add_child(forme)
	_zone.collision_layer = 2
	_zone.collision_mask = 1
	_zone.body_entered.connect(_corps_entre)
	_zone.body_exited.connect(func(b): if b is Joueur: _arme = true)
	add_child(_zone)
	_apparence()


func _cle() -> String:
	return "%s:%s" % [Jeu.etat.chapitre if Jeu.etat else "", get_path()]


func _deja_fait() -> bool:
	var e: EtatPartie = Jeu.etat
	if e == null:
		return false
	match type:
		"combat": return cible in e.groupes_vaincus
		"boss": return _cle_boss() in e.groupes_vaincus
		"coffre", "cable", "activable": return _cle() in e.objets_pris
		"dialogue", "recrue", "embranchement": return une_fois and _cle() in e.objets_pris
		"perso": return not cible in e.recrues
	return false


func _cle_boss() -> String:
	return "boss:" + Jeu.etat.chapitre


func _apparence() -> void:
	var r := Donnees.registre
	var id := ""
	match type:
		"combat":
			if r.contient(cible):
				id = r.obtenir(cible).ennemis[0]
		"boss":
			if Jeu.etat and Jeu.etat.chapitre != "":
				id = r.obtenir(Jeu.etat.chapitre).boss
		"pnj", "perso":
			id = cible
		"coffre", "distributeur", "sauvegarde", "cable", "activable", "carrefour":
			id = "marqueur." + type
	if id == "":
		return
	visuel = Visuel.creer(id)
	var couleurs: Dictionary = Jeu.regles_presentation().get("couleurs_marqueurs", {})
	if couleurs.has(type):
		visuel.couleur = Color.html(couleurs[type])
	add_child(visuel)


func interactif() -> bool:
	return not type in A_L_ENTREE and type != "depart"


func _corps_entre(corps: Node) -> void:
	if not corps is Joueur or not _arme or Jeu.en_combat or not type in A_L_ENTREE:
		return
	_arme = false
	entrer()


## Zones qui se déclenchent à l'entrée.
func entrer() -> void:
	var r := Donnees.registre
	match type:
		"combat":
			if await Jeu.lancer_combat(r.obtenir(cible).ennemis, cible, global_position) == Combat.VICTOIRE:
				queue_free()
		"boss":
			var boss: String = r.obtenir(Jeu.etat.chapitre).boss
			if await Jeu.lancer_combat([boss], _cle_boss(), global_position) == Combat.VICTOIRE:
				Jeu.boss_vaincu(Jeu.carte.totaux())
		"porte":
			var arrivee: Marqueur = Jeu.carte.marqueur(cible)
			if arrivee:
				arrivee._arme = false
				Jeu.carte.joueur.global_position = arrivee.global_position
				Jeu.carte.rafraichir_equipe()
		"embranchement":
			_fait()
			Jeu.bus.emettre("chemin_%s_pris" % cible, {chemin = cible})
		"dialogue":
			if une_fois:
				_fait()
			await Interface.jouer_scene(cible)
		"recrue":
			_fait()
			if cible != "":
				await Interface.jouer_scene(cible)
			var recrue: Variant = r.obtenir(Jeu.etat.chapitre).get("recrue")
			if recrue != null:
				Progression.recruter(r, Jeu.etat, recrue)
				Jeu.carte.rafraichir_equipe()
				Interface.notifier(Interface.nom(recrue) + " " + Interface.t("texte.ui.rejoint_equipe"))


## Objets qui demandent « valider ».
func interagir() -> void:
	var r := Donnees.registre
	var e: EtatPartie = Jeu.etat
	match type:
		"coffre":
			_fait()
			if cible == "billets":
				e.billets += quantite
				Interface.notifier("+%d %s" % [quantite, Interface.t("texte.ui.billets")])
			else:
				var n := Economie.ajouter_objet(r, e, cible, quantite)
				Interface.notifier("+%d %s" % [n, Interface.nom(cible)])
			if visuel:
				visuel.modulate = Color(0.5, 0.5, 0.5)
		"pnj":
			var reps: Array = r.obtenir(cible).get("repliques", [])
			if reps.is_empty():
				return
			await Interface.dire([{qui = cible, texte = reps[_replique % reps.size()]}])
			_replique += 1
		"distributeur":
			await Menus.distributeur()
		"sauvegarde":
			Progression.soigner_equipe(r, e)
			Audio.evenement("sauvegarde")
			Jeu.sauvegarder(name)
		"activable":
			_fait()
			Jeu.bus.emettre("activable", {nom = cible})
			if visuel:
				visuel.modulate = Color(0.5, 0.5, 0.5)
		"cable":
			_fait()
			Jeu.bus.emettre("cable_debranche", {})
			Interface.notifier(Interface.t("texte.ui.cable_debranche"))
			queue_free()
		"perso":
			await Menus.partenaire(cible)
		"carrefour":
			await Menus.carrefour()


func _fait() -> void:
	if not _cle() in Jeu.etat.objets_pris:
		Jeu.etat.objets_pris.append(_cle())
