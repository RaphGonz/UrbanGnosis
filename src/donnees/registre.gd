class_name Registre
extends RefCounted
## Registre de données : charge data/, vérifie les références, donne chaque définition par ID.
## Pur : aucun Node. Le dossier est injecté. Les définitions sont en lecture seule
## (définition ≠ état) : l'état copie ce dont il a besoin.

const PREFIXES := ["perso", "element", "statut", "competence", "objet", "ennemi",
		"archetype", "groupe", "chapitre", "passif", "fin", "stat", "scene", "pnj", "musique", "son", "sprite"]
const FICHIER_TEXTES := "textes/fr.json"
const FICHIER_BALANCE := "balance.json"
const DOSSIER_DIALOGUES := "dialogues/"

## Erreurs du dernier chargement. Vide s'il a réussi.
var erreurs := PackedStringArray()
## Dossier chargé (ex. "res://data").
var racine := ""

var _tables := {}      # chemin relatif → contenu du fichier
var _defs := {}        # id → définition
var _textes := {}      # id de texte → texte
var _dialogues := {}   # id de perso → fichier de dialogues
var _empreintes := {}  # chemin relatif → md5, au dernier essai de chargement

var _re_ref := RegEx.create_from_string("^(%s)\\.[a-z0-9_]+$" % "|".join(PREFIXES))
var _re_texte := RegEx.create_from_string("^texte\\.[a-z0-9_.]+$")


## Charge tout le dossier. En cas d'erreur, garde les données précédentes et renvoie false.
func charger(dossier: String) -> bool:
	racine = dossier
	_empreintes = _empreintes_de(dossier)
	var lu := _lire(dossier)
	erreurs = lu.erreurs
	if not erreurs.is_empty():
		return false
	_tables = lu.tables
	_defs = lu.defs
	_textes = lu.textes
	_dialogues = lu.dialogues
	return true


func recharger() -> bool:
	return charger(racine)


## Vrai si un fichier a été ajouté, retiré ou modifié depuis le dernier chargement.
func a_change() -> bool:
	return racine != "" and _empreintes_de(racine) != _empreintes


func contient(id: String) -> bool:
	return _defs.has(id)


func obtenir(id: String) -> Dictionary:
	if not _defs.has(id):
		push_error("Registre : ID inconnu '%s'" % id)
		return {}
	return _defs[id]


## IDs triés d'un préfixe, ex. ids("element").
func ids(prefixe: String) -> PackedStringArray:
	var sortie := PackedStringArray()
	for id in _defs:
		if id.begins_with(prefixe + "."):
			sortie.append(id)
	sortie.sort()
	return sortie


## Texte affiché ; renvoie l'ID lui-même s'il manque.
func texte(id: String) -> String:
	return _textes.get(id, id)


## Contenu brut d'un fichier, ex. table("feedback.json").
func table(chemin_relatif: String) -> Variant:
	return _tables.get(chemin_relatif)


## Constante de balance.json par chemin pointé, ex. balance("degats.k_defense").
## Les nombres JSON arrivent en float.
func balance(chemin: String) -> Variant:
	var v: Variant = _tables.get(FICHIER_BALANCE, {})
	for cle in chemin.split("."):
		if not (v is Dictionary and v.has(cle)):
			push_error("Registre : constante absente de balance.json '%s'" % chemin)
			return null
		v = v[cle]
	return v


func dialogues(perso: String) -> Dictionary:
	return _dialogues.get(perso, {})


# --- Lecture

func _lire(dossier: String) -> Dictionary:
	var r := {erreurs = PackedStringArray(), tables = {}, defs = {}, sources = {},
			textes = {}, dialogues = {}}
	var fichiers := _lister(dossier)
	if fichiers.is_empty():
		r.erreurs.append("%s : aucun fichier JSON" % dossier)
		return r
	for rel in fichiers:
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(dossier.path_join(rel))) != OK:
			r.erreurs.append("%s : JSON illisible, ligne %d : %s"
					% [rel, json.get_error_line(), json.get_error_message()])
			continue
		r.tables[rel] = _figer(json.data)
		_indexer(r.tables[rel], rel, r)
	r.textes = r.tables.get(FICHIER_TEXTES, {})
	for rel in r.tables:
		var t: Variant = r.tables[rel]
		if rel.begins_with(DOSSIER_DIALOGUES) and t is Dictionary and t.has("perso"):
			r.dialogues[t.perso] = t
		if rel != FICHIER_TEXTES:
			_verifier(t, rel, "", r)
	return r


func _indexer(v: Variant, rel: String, r: Dictionary) -> void:
	if v is Dictionary:
		var id: Variant = v.get("id")
		if id is String and _re_ref.search(id):
			if r.defs.has(id):
				r.erreurs.append("%s : ID en double '%s' (déjà dans %s)" % [rel, id, r.sources[id]])
			r.defs[id] = v
			r.sources[id] = rel
		for e in v.values():
			_indexer(e, rel, r)
	elif v is Array:
		for e in v:
			_indexer(e, rel, r)


func _verifier(v: Variant, rel: String, chemin: String, r: Dictionary) -> void:
	if v is Dictionary:
		for k in v:
			if k != "id":
				_verifier(v[k], rel, "%s.%s" % [chemin, k] if chemin else str(k), r)
	elif v is Array:
		for i in v.size():
			_verifier(v[i], rel, "%s[%d]" % [chemin, i], r)
	elif v is String:
		if _re_ref.search(v) and not r.defs.has(v):
			r.erreurs.append("%s : %s : référence inconnue '%s'" % [rel, chemin, v])
		elif _re_texte.search(v) and not r.textes.has(v):
			r.erreurs.append("%s : %s : texte manquant '%s'" % [rel, chemin, v])


static func _figer(v: Variant) -> Variant:
	if v is Dictionary or v is Array:
		for e in (v.values() if v is Dictionary else v):
			_figer(e)
		v.make_read_only()
	return v


static func _empreintes_de(dossier: String) -> Dictionary:
	var sortie := {}
	for rel in _lister(dossier):
		sortie[rel] = FileAccess.get_md5(dossier.path_join(rel))
	return sortie


static func _lister(dossier: String, sous := "") -> PackedStringArray:
	var sortie := PackedStringArray()
	var d := DirAccess.open(dossier.path_join(sous) if sous else dossier)
	if d == null:
		return sortie
	for f in d.get_files():
		if f.get_extension() == "json":
			sortie.append(sous.path_join(f) if sous else f)
	for s in d.get_directories():
		sortie.append_array(_lister(dossier, sous.path_join(s) if sous else s))
	sortie.sort()
	return sortie
