extends Node
## Autoload : musique (une boucle à la fois) et sons des retours, avec la hiérarchie de feedback.json.
## Les fichiers viennent de data/audio.json ; fichier null = silence.

var _musique := AudioStreamPlayer.new()
var _sons: Array[AudioStreamPlayer] = []
var _musique_id := ""
var _priorite_en_cours := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_musique)
	for i in 4:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sons.append(p)
	Options.change.connect(_volumes)
	_volumes()


func _volumes() -> void:
	_musique.volume_db = linear_to_db(Options.volume_musique)


func musique(id: String) -> void:
	if id == _musique_id:
		return
	_musique_id = id
	_musique.stop()
	var d := _entree("musiques", "id", id)
	var flux := _charger(d.get("fichier"))
	if flux == null:
		return
	if "loop" in flux:
		flux.loop = d.get("boucle", true)
	_musique.stream = flux
	_musique.volume_db = linear_to_db(Options.volume_musique) + float(d.get("volume_db", 0.0))
	_musique.play()


## Son d'un événement de feedback.json. Un son plus bas dans la hiérarchie n'interrompt pas un son plus haut.
func evenement(nom: String) -> void:
	var d := _entree("sons", "evenement", nom)
	var flux := _charger(d.get("fichier"))
	if flux == null:
		return
	var hierarchie: Array = Donnees.registre.table("feedback.json").get("hierarchie_sons", [])
	var prio: int = hierarchie.size() - hierarchie.find(nom) if nom in hierarchie else 0
	var libre: AudioStreamPlayer = null
	for p in _sons:
		if not p.playing:
			libre = p
			break
	if libre == null:
		if prio < _priorite_en_cours:
			return
		libre = _sons[0]
	_priorite_en_cours = prio
	libre.stream = flux
	libre.volume_db = linear_to_db(Options.volume_sons) + float(d.get("volume_db", 0.0))
	libre.pitch_scale = 1.0 + randf_range(-1.0, 1.0) * float(d.get("variation_hauteur", 0.0))
	libre.play()


func _entree(liste: String, cle: String, valeur: String) -> Dictionary:
	var t: Variant = Donnees.registre.table("audio.json")
	if t == null:
		return {}
	for e in t.get(liste, []):
		if e.get(cle) == valeur:
			return e
	return {}


func _charger(fichier: Variant) -> AudioStream:
	if fichier == null or not ResourceLoader.exists("res://" + fichier):
		return null
	return load("res://" + fichier)
