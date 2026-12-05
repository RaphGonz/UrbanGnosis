class_name Visuel
extends Node2D
## Apparence d'un perso, d'un PNJ ou d'un ennemi.
## Si data/sprites.json a une planche pour cet ID (ou pour son archétype), on l'anime ;
## sinon, carré de la couleur de son élément, taille selon la silhouette.

var id := ""
var couleur := Color.WHITE
var taille := 16.0     ## hauteur
var largeur := 16.0
var _anim: AnimatedSprite2D = null


static func creer(p_id: String) -> Visuel:
	var v := Visuel.new()
	v.id = p_id
	v._construire()
	return v


func _construire() -> void:
	var r := Donnees.registre
	var d: Dictionary = r.obtenir(id) if r.contient(id) else {}
	var regles: Dictionary = r.table("feedback.json").get("regles", {})
	var tailles: Dictionary = regles.get("tailles_silhouette", {})
	var silhouette := "perso" if id.begins_with("perso.") or id.begins_with("pnj.") else "moyenne"
	if d.has("archetype"):
		silhouette = r.obtenir(d.archetype).get("silhouette", silhouette)
	var t: Variant = tailles.get(silhouette, 16)
	if t is Dictionary:
		largeur = float(t.largeur)
		taille = float(t.hauteur)
	else:
		largeur = float(t)
		taille = float(t)
	var element: Variant = d.get("element")
	if element != null and r.contient(element):
		couleur = Color.html(r.obtenir(element).get("couleur_rgb", "#ffffff"))
	elif id.begins_with("pnj."):
		couleur = Color(0.8, 0.8, 0.7)
	var sprite := _sprite(r, id)
	if sprite.is_empty() and d.has("archetype"):
		sprite = _sprite(r, d.archetype)
	if not sprite.is_empty() and sprite.get("fichier") != null and ResourceLoader.exists("res://" + sprite.fichier):
		_anim = AnimatedSprite2D.new()
		_anim.sprite_frames = _images(sprite)
		_anim.offset.y = -sprite.case.hauteur / 2.0
		add_child(_anim)
		jouer("repos")


static func _sprite(r: Registre, pour: String) -> Dictionary:
	var t: Variant = r.table("sprites.json")
	if t != null:
		for s in t.get("sprites", []):
			if s.pour == pour:
				return s
	return {}


static func _images(s: Dictionary) -> SpriteFrames:
	var tex: Texture2D = load("res://" + s.fichier)
	var f := SpriteFrames.new()
	f.remove_animation("default")
	var l := int(s.case.largeur)
	var h := int(s.case.hauteur)
	for a in s.animations:
		f.add_animation(a.nom)
		f.set_animation_speed(a.nom, float(a.ips))
		f.set_animation_loop(a.nom, a.get("boucle", true))
		for i in int(a.images):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * l, int(a.ligne) * h, l, h)
			f.add_frame(a.nom, at)
	return f


func jouer(animation: String) -> void:
	if _anim and _anim.sprite_frames.has_animation(animation):
		_anim.play(animation)


func regarder(direction: float) -> void:
	if _anim:
		_anim.flip_h = direction < 0


func _draw() -> void:
	if _anim == null:
		var rect := Rect2(-largeur / 2, -taille, largeur, taille)
		draw_rect(rect, couleur)
		draw_rect(rect, couleur.darkened(0.5), false, 1.0)
