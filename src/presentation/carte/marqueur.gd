@tool
class_name Marqueur
extends Node2D
## Point ou zone posé sur une carte dans l'éditeur. Le type vient de la scène
## (marqueurs/<type>.tscn). La cible est un ID de data/, ou le nom d'une autre porte.
## Invisible en jeu. Le comportement en jeu arrive à J5.

const TYPES := ["depart", "combat", "coffre", "porte", "pnj", "distributeur",
		"sauvegarde", "activable", "cable", "embranchement", "dialogue"]
const TAILLE_REPERE := 16.0  # repère dans l'éditeur seulement

@export_enum("depart", "combat", "coffre", "porte", "pnj", "distributeur", "sauvegarde",
		"activable", "cable", "embranchement", "dialogue") var type: String = "depart":
	set(v):
		type = v
		queue_redraw()
## combat : groupe.* ; coffre : objet.* ou "billets" ; porte : nom du nœud de la porte d'arrivée ;
## pnj : pnj.* ; dialogue : scene.* ; activable : nom d'événement ; embranchement : nom du chemin.
@export var cible: String = "":
	set(v):
		cible = v
		queue_redraw()
@export_range(1, 999) var quantite: int = 1
## Zone de déclenchement (dialogue) : rectangle centré sur le marqueur, en pixels.
@export var taille: Vector2 = Vector2(TAILLE_REPERE, TAILLE_REPERE):
	set(v):
		taille = v
		queue_redraw()
## Zone de dialogue : ne se déclenche qu'une fois.
@export var une_fois: bool = true


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var couleur := Color.from_hsv(TYPES.find(type) / float(TYPES.size()), 0.7, 0.9, 0.35)
	var rect := Rect2(-taille / 2, taille)
	draw_rect(rect, couleur)
	draw_rect(rect, Color(couleur, 1.0), false, 1.0)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(0, -2),
			type + (" " + cible if cible else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
