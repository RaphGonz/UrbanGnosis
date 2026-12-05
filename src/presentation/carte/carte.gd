@tool
class_name Carte
extends Node2D
## Racine d'une carte : cartes/<chapitre>.tscn, ou cartes/hub.tscn (chapitre vide).
## Les tuiles (TileMapLayer), la déco et les marqueurs sont ses descendants.
## En jeu : place le protagoniste au départ (ou au marqueur d'arrivée), l'équipe le suit à la queue leu leu.

@export var chapitre: String = ""

var joueur: Joueur


func _enter_tree() -> void:
	if not Engine.is_editor_hint() and Jeu.etat == null:
		Jeu.demarrer_depuis_carte(chapitre)  # scène lancée seule depuis l'éditeur (F6)


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	y_sort_enabled = true
	joueur = Joueur.new()
	add_child(joueur)
	var arrivee := marqueur(Jeu.marqueur_arrivee)
	if arrivee == null:
		for m in marqueurs():
			if m.type == "depart":
				arrivee = m
	if arrivee:
		joueur.global_position = arrivee.global_position
	joueur.placer_equipe(Jeu.etat.equipe if Jeu.etat else [])
	Jeu.carte_prete(self)


func marqueurs() -> Array:
	return find_children("*", "Marqueur", true, false)


func marqueur(nom: String) -> Marqueur:
	if nom == "":
		return null
	for m in marqueurs():
		if m.name == nom:
			return m
	return null


## Totaux de la carte pour les conditions « egal_total_carte ».
func totaux() -> Dictionary:
	return {cables_debranches = marqueurs().filter(func(m): return m.type == "cable").size()}


func rafraichir_equipe() -> void:
	joueur.placer_equipe(Jeu.etat.equipe)
