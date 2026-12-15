extends Node
## 运行时全量像素资源加载器（直接加载 assets/pixel/*.png，全套水墨像素统一）

var _cache: Dictionary = {}

func _load_pixel_png(rel_name: String) -> ImageTexture:
	var key := "png_" + rel_name
	if _cache.has(key):
		return _cache[key]
	var abs_path := ProjectSettings.globalize_path("res://assets/pixel/" + rel_name + ".png")
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			var tex := ImageTexture.create_from_image(img)
			_cache[key] = tex
			return tex
	return null

func get_bg_texture(bg_key: String) -> ImageTexture:
	return _load_pixel_png(bg_key)

func get_ui_texture(ui_key: String) -> ImageTexture:
	return _load_pixel_png(ui_key)

func get_portrait_texture(portrait_key: String) -> ImageTexture:
	var tex := _load_pixel_png(portrait_key)
	if tex != null:
		return tex
	return _load_pixel_png("unit_wyrm")

func get_cultivator_texture(role_key: String, _skin: Color = Color.WHITE, _hair: Color = Color.WHITE, _robe: Color = Color.WHITE) -> ImageTexture:
	var png_map := {
		"leader": "unit_leader",
		"outer_disciple": "unit_outer",
		"inner_sword": "unit_inner_sword",
		"inner_tank": "unit_inner_tank",
		"inner_talisman": "unit_inner_talisman",
		"outer_elder": "unit_outer_elder",
		"inner_elder": "unit_inner_elder",
		"guardian_elder": "unit_guardian",
		"ancestor": "unit_ancestor",
		"beast_wolf": "unit_wolf",
		"beast_wyrm": "unit_wyrm",
		"boss_tiger": "unit_tiger_boss",
		"demon": "unit_demon",
		"enemy_sect": "unit_enemy_sect",
		"ancient_golem": "unit_golem",
		"old_taoist": "portrait_taoist"
	}
	var fname: String = png_map.get(role_key, "unit_outer")
	var tex := _load_pixel_png(fname)
	if tex != null:
		return tex
	return _load_pixel_png("unit_outer")

func get_icon_texture(icon_key: String) -> ImageTexture:
	var fname := "icon_" + icon_key
	var tex := _load_pixel_png(fname)
	if tex != null:
		return tex
	return _load_pixel_png("icon_sword")

func get_vfx_texture(vfx_key: String) -> ImageTexture:
	var fname := vfx_key if vfx_key.begins_with("vfx_") else ("vfx_" + vfx_key)
	return _load_pixel_png(fname)
