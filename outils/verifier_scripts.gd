extends Node
## Charge chaque script et chaque scène de src/, cartes/ et outils/ : les erreurs de syntaxe apparaissent.
## Lancé comme scène pour que les autoloads existent :
## godot --headless res://outils/verifier_scripts.tscn  (code 1 si un fichier ne se charge pas)


func _ready() -> void:
	var echecs := 0
	for dossier in ["res://src", "res://cartes", "res://outils"]:
		for f in _fichiers(dossier):
			if f.ends_with("verifier_scripts.gd"):
				continue
			var res: Resource = load(f)
			if res == null or (res is GDScript and not res.can_instantiate()):
				printerr("ÉCHEC : ", f)
				echecs += 1
	print("%d fichier(s) en échec" % echecs)
	get_tree().quit(1 if echecs > 0 else 0)


func _fichiers(dossier: String) -> Array:
	var sortie := []
	var d := DirAccess.open(dossier)
	if d == null:
		return sortie
	for f in d.get_files():
		if f.get_extension() in ["gd", "tscn"]:
			sortie.append(dossier.path_join(f))
	for s in d.get_directories():
		sortie += _fichiers(dossier.path_join(s))
	return sortie
