extends CanvasLayer
## Autoload : dialogues, téléphone (SMS de Spam), notifications, menus, écrans plein écran.
## Toutes les chaînes viennent de data/textes/fr.json (texte.ui.*).

signal suite

var _dialogue := PanelContainer.new()
var _qui := Label.new()
var _texte := Label.new()
var _telephone := PanelContainer.new()
var _sms := Label.new()
var _notes := VBoxContainer.new()
var _plein := ColorRect.new()
var _plein_texte := Label.new()
var occupe := false  ## un dialogue ou un menu est ouvert


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	ThemeDB.fallback_font_size = 10
	_plein.color = Color(0, 0, 0, 0.85)
	_plein.set_anchors_preset(Control.PRESET_FULL_RECT)
	_plein.visible = false
	_plein_texte.set_anchors_preset(Control.PRESET_FULL_RECT)
	_plein_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_plein_texte.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_plein_texte.autowrap_mode = TextServer.AUTOWRAP_WORD
	_plein.add_child(_plein_texte)
	add_child(_plein)

	_dialogue.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_dialogue.offset_top = -70
	_dialogue.offset_left = 8
	_dialogue.offset_right = -8
	_dialogue.offset_bottom = -8
	var v := VBoxContainer.new()
	_qui.modulate = Color(1, 0.9, 0.3)
	_texte.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(_qui)
	v.add_child(_texte)
	_dialogue.add_child(v)
	_dialogue.visible = false
	add_child(_dialogue)

	_telephone.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_telephone.offset_left = -170
	_telephone.offset_right = -6
	_telephone.offset_top = 6
	_sms.autowrap_mode = TextServer.AUTOWRAP_WORD
	_sms.custom_minimum_size.x = 156
	_telephone.add_child(_sms)
	_telephone.visible = false
	add_child(_telephone)

	_notes.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_notes.position = Vector2(6, 6)
	add_child(_notes)


func t(id: String) -> String:
	return Donnees.registre.texte(id)


## Nom affiché d'un perso, PNJ ou ennemi.
func nom(id: String) -> String:
	var r := Donnees.registre
	return t(r.obtenir(id).get("nom", id)) if r.contient(id) else id


# --- Dialogues

## lignes : [{qui, texte}] ; passables ligne par ligne.
func dire(lignes: Array) -> void:
	occupe = true
	_dialogue.visible = true
	for l in lignes:
		_qui.text = nom(l.get("qui", "")) if l.get("qui", "") != "" else ""
		_texte.text = t(l.texte)
		await suite
	_dialogue.visible = false
	occupe = false


func _unhandled_input(ev: InputEvent) -> void:
	if (_dialogue.visible or _plein.visible) and (ev.is_action_pressed("valider") or ev.is_action_pressed("annuler")):
		get_viewport().set_input_as_handled()
		suite.emit()


func jouer_scene(id: String) -> void:
	var r := Donnees.registre
	if r.contient(id):
		await dire(r.obtenir(id).lignes)


# --- Téléphone

func sms(texte_id: String) -> void:
	_telephone.visible = true
	_sms.text = t("texte.ui.sms_de") + "\n" + t(texte_id)
	Audio.evenement("sms_recu")
	var tw := create_tween()
	tw.tween_property(_telephone, "modulate", Color(1.5, 1.5, 1.5), 0.1)
	tw.tween_property(_telephone, "modulate", Color.WHITE, 0.3)


func cacher_telephone(cache: bool) -> void:
	_telephone.visible = not cache and _sms.text != ""


# --- Notifications

func notifier(texte: String, duree := 2.0) -> void:
	var l := Label.new()
	l.text = texte
	_notes.add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(duree)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)


# --- Menus

## Menu modal centré. Renvoie l'index choisi ou -1.
func choisir(titre: String, entrees: Array, index := 0, annulable := true) -> int:
	occupe = true
	var liste := Liste.new(titre, entrees, index)
	liste.annulable = annulable
	liste.set_anchors_preset(Control.PRESET_CENTER)
	add_child(liste)
	liste.position = (get_viewport().get_visible_rect().size - liste.get_combined_minimum_size()) / 2.0
	var i: int = await liste.choisir()
	liste.queue_free()
	occupe = false
	return i


func oui_non(question: String) -> bool:
	return await choisir(question, [{texte = t("texte.ui.oui")}, {texte = t("texte.ui.non")}], 0) == 0


# --- Écrans plein écran (pièce + tech, fins)

func ecran(texte: String, duree_s: float) -> void:
	_plein.visible = true
	_plein_texte.text = texte
	var minuteur := get_tree().create_timer(duree_s, true)
	minuteur.timeout.connect(func(): suite.emit())
	await suite
	_plein.visible = false


func fondu(vers_noir: bool, duree := 0.3) -> void:
	_plein_texte.text = ""
	_plein.visible = true
	_plein.modulate.a = 0.0 if vers_noir else 1.0
	var tw := create_tween()
	tw.tween_property(_plein, "modulate:a", 1.0 if vers_noir else 0.0, duree)
	await tw.finished
	if not vers_noir:
		_plein.visible = false
	_plein.modulate.a = 1.0
