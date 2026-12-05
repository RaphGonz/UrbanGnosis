class_name Sauvegarde
extends RefCounted
## Sauvegarde versionnée en JSON (IDs et valeurs seulement).

const DOSSIER := "user://sauvegardes"


static func chemin(emplacement: int) -> String:
	return DOSSIER.path_join("partie_%d.json" % emplacement)


static func ecrire(etat: EtatPartie, emplacement := 1) -> bool:
	DirAccess.make_dir_recursive_absolute(DOSSIER)
	var f := FileAccess.open(chemin(emplacement), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(etat.vers_dict(), "\t"))
	return true


static func existe(emplacement := 1) -> bool:
	return FileAccess.file_exists(chemin(emplacement))


static func lire(emplacement := 1) -> EtatPartie:
	if not existe(emplacement):
		return null
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(chemin(emplacement)))
	if not d is Dictionary:
		return null
	return EtatPartie.depuis_dict(migrer(d))


## Fait passer une vieille sauvegarde à la version actuelle (une étape par version).
static func migrer(d: Dictionary) -> Dictionary:
	var v := int(d.get("version", 1))
	# while v < EtatPartie.VERSION: ... (aucune migration pour l'instant)
	d.version = v
	return d
