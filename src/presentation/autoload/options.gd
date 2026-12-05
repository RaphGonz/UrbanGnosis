extends Node
## Autoload : options du joueur (user://options.cfg). Pas dans la sauvegarde de partie.

signal change

const FICHIER := "user://options.cfg"

var volume_musique := 0.8
var volume_sons := 0.8
var vitesse_combat := 1      ## 1 ou 2
var mode_attente := true     ## les jauges s'arrêtent pendant un sous-menu
var plein_ecran := false


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(FICHIER) == OK:
		for p in ["volume_musique", "volume_sons", "vitesse_combat", "mode_attente", "plein_ecran"]:
			set(p, cfg.get_value("options", p, get(p)))
	appliquer()


func appliquer() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if plein_ecran else DisplayServer.WINDOW_MODE_WINDOWED)
	change.emit()


func sauver() -> void:
	var cfg := ConfigFile.new()
	cfg.load(FICHIER)
	for p in ["volume_musique", "volume_sons", "vitesse_combat", "mode_attente", "plein_ecran"]:
		cfg.set_value("options", p, get(p))
	cfg.save(FICHIER)
	appliquer()
