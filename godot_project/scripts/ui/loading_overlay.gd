extends Control
## 水墨像素过场加载页（对标录屏「展开行军图」「开赴战场」）

func show_loading(bg_key: String, title_text: String, sub_text: String, duration: float = 0.75) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture = PixelArtGen.get_bg_texture(bg_key)
	add_child(bg)

	var grad := ColorRect.new()
	grad.set_anchors_preset(Control.PRESET_FULL_RECT)
	grad.color = Color(0.08, 0.10, 0.12, 0.45)
	add_child(grad)

	var box := VBoxContainer.new()
	box.position = Vector2(96, 280)
	box.add_theme_constant_override("separation", 10)
	add_child(box)

	var main_t := Label.new()
	main_t.text = title_text
	main_t.add_theme_font_size_override("font_size", 46)
	main_t.add_theme_color_override("font_color", InkTheme.PAPER)
	box.add_child(main_t)

	var desc := Label.new()
	desc.text = sub_text
	desc.add_theme_font_size_override("font_size", 18)
	desc.add_theme_color_override("font_color", InkTheme.PAPER_DIM)
	box.add_child(desc)

	var foot := Label.new()
	foot.text = "⏳ 正在推演灵脉……"
	foot.position = Vector2(96, 560)
	foot.add_theme_font_size_override("font_size", 15)
	foot.add_theme_color_override("font_color", InkTheme.GOLD)
	add_child(foot)

	await get_tree().create_timer(duration).timeout
	queue_free()
