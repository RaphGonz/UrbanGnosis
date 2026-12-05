@tool
class_name Carte
extends Node2D
## Racine d'une carte de chapitre (cartes/<chapitre>.tscn).
## Les tuiles (TileMapLayer), la déco et les marqueurs sont ses descendants.

@export var chapitre: String = ""
