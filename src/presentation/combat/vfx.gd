class_name Vfx
extends Node2D
## Effet visuel par défaut, dessiné par le code : couleur = élément, forme = zone de la tech.
## cible : éclat ; cercle : anneau qui grandit ; ligne : rayon ; cone : éventail ; tous : flash sur chaque cible.

var forme := "cible"
var couleur := Color.WHITE
var depart := Vector2.ZERO
var arrivee := Vector2.ZERO
var rayon := 24.0
var angle := 60.0
var points: Array = []
var _t := 0.0


static func jouer(parent: Node, p_forme: String, p_couleur: Color, p_depart: Vector2, p_arrivee: Vector2,
		p_points: Array, p_rayon: float, p_angle: float, duree: float) -> void:
	var v := Vfx.new()
	v.forme = p_forme
	v.couleur = p_couleur
	v.depart = p_depart
	v.arrivee = p_arrivee
	v.points = p_points
	v.rayon = p_rayon
	v.angle = p_angle
	v.z_index = 50
	parent.add_child(v)
	var tw := v.create_tween()
	tw.tween_method(func(x): v._t = x; v.queue_redraw(), 0.0, 1.0, duree)
	tw.tween_callback(v.queue_free)


func _draw() -> void:
	var c := Color(couleur, 1.0 - _t)
	match forme:
		"cercle":
			draw_arc(arrivee, rayon * (0.3 + 0.7 * _t), 0, TAU, 32, c, 3.0)
			draw_circle(arrivee, rayon * 0.3 * (1.0 - _t), c)
		"ligne":
			var dir := (arrivee - depart).normalized()
			draw_line(depart, depart + dir * (arrivee - depart).length() * 1.6 * minf(1.0, _t * 2.0), c, 6.0 * (1.0 - _t) + 1.0)
		"cone":
			var axe := (arrivee - depart)
			var demi := deg_to_rad(angle / 2.0)
			var l := axe.length() * 1.3 * minf(1.0, _t * 2.0)
			var pts := PackedVector2Array([depart, depart + axe.normalized().rotated(-demi) * l,
					depart + axe.normalized().rotated(demi) * l])
			draw_colored_polygon(pts, Color(c, c.a * 0.5))
		"tous":
			for p in points:
				draw_circle(p, 6.0 + 10.0 * _t, Color(c, c.a * 0.6))
		_:
			for i in 8:
				var a := TAU * i / 8.0
				draw_line(arrivee, arrivee + Vector2.from_angle(a) * (4.0 + 10.0 * _t), c, 2.0)
