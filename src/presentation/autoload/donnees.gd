extends Node
## Autoload : donne le registre à la présentation. Dans l'éditeur, recharge data/ à chaud.

signal donnees_rechargees

const DOSSIER := "res://data"
const INTERVALLE_S := 0.5  # outil de développement, pas un réglage de jeu

var registre := Registre.new()


func _ready() -> void:
	if not registre.charger(DOSSIER):
		_signaler_erreurs()
	if OS.has_feature("editor"):
		var minuteur := Timer.new()
		minuteur.wait_time = INTERVALLE_S
		minuteur.timeout.connect(_verifier)
		add_child(minuteur)
		minuteur.start()


func _verifier() -> void:
	if not registre.a_change():
		return
	if registre.recharger():
		print("data/ rechargé")
		donnees_rechargees.emit()
	else:
		_signaler_erreurs()


func _signaler_erreurs() -> void:
	for e in registre.erreurs:
		push_warning("data/ : " + e)
