extends SceneTree
## Crée les tuiles de test (sol, mur avec collision) : src/presentation/carte/tuiles_test.png et .tres.
## godot --headless -s outils/creer_tuiles_test.gd

const TAILLE := 16
const DOSSIER := "res://src/presentation/carte/"


func _init() -> void:
	var img := Image.create(TAILLE * 2, TAILLE, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(0, 0, TAILLE, TAILLE), Color(0.35, 0.36, 0.38))
	img.fill_rect(Rect2i(1, 1, TAILLE - 2, TAILLE - 2), Color(0.42, 0.43, 0.45))
	img.fill_rect(Rect2i(TAILLE, 0, TAILLE, TAILLE), Color(0.15, 0.16, 0.2))
	img.fill_rect(Rect2i(TAILLE + 1, 1, TAILLE - 2, TAILLE - 2), Color(0.22, 0.23, 0.28))
	img.save_png(ProjectSettings.globalize_path(DOSSIER + "tuiles_test.png"))
	var tex := ImageTexture.create_from_image(img)
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TAILLE, TAILLE)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = Vector2i(TAILLE, TAILLE)
	ts.add_source(src, 0)
	src.create_tile(Vector2i(0, 0))
	src.create_tile(Vector2i(1, 0))
	var mur := src.get_tile_data(Vector2i(1, 0), 0)
	var h := TAILLE / 2.0
	mur.add_collision_polygon(0)
	mur.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)]))
	ResourceSaver.save(ts, DOSSIER + "tuiles_test_tmp.tres")
	quit(0)
