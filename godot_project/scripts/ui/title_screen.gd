extends Control
## 主菜单：无遮挡水墨雪山全景 + 深墨楷宋题字 + 朱砂宗门印章 + 九宫格宣纸/描金按钮

signal start_new_game
signal continue_game

var _snow: Array[Dictionary] = []
var _clouds: Array[Dictionary] = []
var _bg_tex: ImageTexture
var _modal_layer: Control

func _ready() -> void:
	_bg_tex = PixelArtGen.get_bg_texture("bg_title")
	for i in range(40):
		_snow.append({
			"x": randf_range(0, 1280), "y": randf_range(0, 720),
			"vx": randf_range(-16, -5), "vy": randf_range(16, 36), "sz": randi_range(2, 4)
		})
	for i in range(5):
		_clouds.append({
			"x": randf_range(0, 1280), "y": randf_range(140, 480),
			"w": randf_range(220, 380), "spd": randf_range(8, 16)
		})
	_build_ui()
	_play_intro_anim()

func _play_intro_anim() -> void:
	for i in range(get_child_count()):
		var c := get_child(i)
		if c is VBoxContainer or c is Label:
			var orig_x: float = c.position.x
			c.modulate.a = 0.0
			c.position.x = orig_x - 18.0
			var tw := create_tween().set_parallel(true)
			tw.tween_property(c, "modulate:a", 1.0, 0.35).set_delay(float(i) * 0.06).set_ease(Tween.EASE_OUT)
			tw.tween_property(c, "position:x", orig_x, 0.38).set_delay(float(i) * 0.06).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	for s in _snow:
		s.x += s.vx * delta
		s.y += s.vy * delta
		if s.y > 725:
			s.y = -5; s.x = randf_range(0, 1320)
		if s.x < -10:
			s.x = 1290
	for c in _clouds:
		c.x += c.spd * delta
		if c.x > 1320:
			c.x = -c.w
	queue_redraw()

func _draw() -> void:
	if _bg_tex != null:
		draw_texture_rect(_bg_tex, Rect2(0, 0, 1280, 720), false)
	else:
		draw_rect(Rect2(0, 0, 1280, 720), Color("#ebe2d0"))

	# 淡墨云岚缓慢漂移
	for c in _clouds:
		draw_rect(Rect2(c.x, c.y, c.w, 18), Color(0.95, 0.92, 0.86, 0.14))

	for s in _snow:
		draw_rect(Rect2(floor(s.x), floor(s.y), s.sz, s.sz), Color(0.98, 0.96, 0.92, 0.72))

func _build_ui() -> void:
	var left_col := VBoxContainer.new()
	left_col.position = Vector2(78, 118)
	left_col.custom_minimum_size = Vector2(360, 480)
	left_col.add_theme_constant_override("separation", 12)
	add_child(left_col)

	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 10)
	left_col.add_child(title_row)

	var title := Label.new()
	title.text = "浮云宗\n像素斗法录"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color("#1b1e21"))
	title.add_theme_color_override("font_shadow_color", Color(0.96, 0.92, 0.84, 0.85))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 2)
	title_row.add_child(title)

	var seal := TextureRect.new()
	seal.custom_minimum_size = Vector2(48, 48)
	seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	seal.texture = PixelArtGen.get_ui_texture("ui_seal_red")
	title_row.add_child(seal)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 14)
	left_col.add_child(sp)

	var has_recent := GameState.has_save_slot(1) or GameState.has_save_slot(2) or GameState.has_save_slot(3)

	var b_cont := Button.new()
	b_cont.text = "继续修行"
	b_cont.custom_minimum_size = Vector2(340, 46)
	b_cont.add_theme_font_size_override("font_size", 19)
	b_cont.disabled = not has_recent
	InkTheme.apply_button_variant(b_cont, "parchment")
	InkTheme.bind_button_juice(b_cont)
	b_cont.pressed.connect(func():
		for sl in [1, 2, 3]:
			if GameState.load_from_slot(sl):
				continue_game.emit()
				return
	)
	left_col.add_child(b_cont)

	var b_new := Button.new()
	b_new.text = "踏入仙途"
	b_new.custom_minimum_size = Vector2(340, 46)
	b_new.add_theme_font_size_override("font_size", 19)
	InkTheme.apply_button_variant(b_new, "gold")
	InkTheme.bind_button_juice(b_new)
	b_new.pressed.connect(func(): start_new_game.emit())
	left_col.add_child(b_new)

	for spec in [
		["读取玉简", func(): _open_load_modal()],
		["宗门设置", func(): _open_settings_modal()],
		["归隐山林", func(): get_tree().quit()]
	]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(340, 44)
		b.add_theme_font_size_override("font_size", 18)
		InkTheme.apply_button_variant(b, "default")
		InkTheme.bind_button_juice(b)
		b.pressed.connect(spec[1])
		left_col.add_child(b)

	_modal_layer = Control.new()
	_modal_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_layer)

func _open_load_modal() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.06, 0.07, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(320, 160)
	panel.size = Vector2(640, 380)
	InkTheme.apply_ink_panel(panel, 18.0)
	dim.add_child(panel)
	InkTheme.animate_modal_open(panel, dim)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	var t := Label.new()
	t.text = "读取玉简"
	t.add_theme_font_size_override("font_size", 22)
	t.add_theme_color_override("font_color", InkTheme.GOLD)
	v.add_child(t)

	for sl in [1, 2, 3]:
		var b := Button.new()
		b.text = "玉简 %d：%s" % [sl, GameState.get_save_summary(sl)]
		b.custom_minimum_size = Vector2(0, 52)
		b.disabled = not GameState.has_save_slot(sl)
		b.pressed.connect(func():
			if GameState.load_from_slot(sl):
				dim.queue_free()
				continue_game.emit()
		)
		v.add_child(b)

	var close := Button.new()
	close.text = "返回主菜单"
	close.custom_minimum_size = Vector2(140, 40)
	close.pressed.connect(func(): dim.queue_free())
	v.add_child(close)

func _open_settings_modal() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.06, 0.07, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(300, 125)
	panel.size = Vector2(680, 470)
	InkTheme.apply_ink_panel(panel, 18.0)
	dim.add_child(panel)
	InkTheme.animate_modal_open(panel, dim)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	var t := Label.new()
	t.text = "宗门设置与操作指引"
	t.add_theme_font_size_override("font_size", InkTheme.fs(22))
	t.add_theme_color_override("font_color", InkTheme.GOLD)
	v.add_child(t)

	var sec_audio := Label.new()
	sec_audio.text = "【音效设置】"
	sec_audio.add_theme_font_size_override("font_size", InkTheme.fs(15))
	sec_audio.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	v.add_child(sec_audio)

	var sfx_btn := Button.new()
	sfx_btn.text = "古风音效：" + ("已开启" if AudioMgr.sfx_enabled else "已静音")
	sfx_btn.custom_minimum_size = Vector2(0, 40)
	InkTheme.apply_button_variant(sfx_btn, "primary" if AudioMgr.sfx_enabled else "default")
	InkTheme.bind_button_juice(sfx_btn)
	sfx_btn.pressed.connect(func():
		AudioMgr.sfx_enabled = not AudioMgr.sfx_enabled
		sfx_btn.text = "古风音效：" + ("已开启" if AudioMgr.sfx_enabled else "已静音")
		InkTheme.apply_button_variant(sfx_btn, "primary" if AudioMgr.sfx_enabled else "default")
	)
	v.add_child(sfx_btn)

	var sec_gfx := Label.new()
	sec_gfx.text = "【画质与特效】"
	sec_gfx.add_theme_font_size_override("font_size", InkTheme.fs(15))
	sec_gfx.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	v.add_child(sec_gfx)

	var gfx_row := HBoxContainer.new()
	gfx_row.add_theme_constant_override("separation", 8)
	v.add_child(gfx_row)
	var shake_btn := Button.new()
	shake_btn.text = "减弱震屏：" + ("开" if AudioMgr.reduce_shake else "关")
	shake_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	InkTheme.bind_button_juice(shake_btn)
	shake_btn.pressed.connect(func():
		AudioMgr.reduce_shake = not AudioMgr.reduce_shake
		shake_btn.text = "减弱震屏：" + ("开" if AudioMgr.reduce_shake else "关")
	)
	gfx_row.add_child(shake_btn)

	for qspec in [["高画质", "high"], ["中画质", "medium"], ["省电", "low"]]:
		var qb := Button.new()
		qb.text = qspec[0]
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		InkTheme.apply_button_variant(qb, "gold" if InkTheme.quality_level == qspec[1] else "default")
		InkTheme.bind_button_juice(qb)
		qb.pressed.connect(func():
			InkTheme.apply_settings(InkTheme.ui_mode, qspec[1])
			dim.queue_free()
			_open_settings_modal()
		)
		gfx_row.add_child(qb)

	var sec_mode := Label.new()
	sec_mode.text = "【操作与界面模式】（手机模式显著放大全游戏字号）"
	sec_mode.add_theme_font_size_override("font_size", InkTheme.fs(15))
	sec_mode.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	v.add_child(sec_mode)

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 10)
	v.add_child(mode_row)
	for mspec in [["PC 标准模式", "pc"], ["手机大字模式", "mobile"]]:
		var mb := Button.new()
		mb.text = mspec[0]
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.custom_minimum_size = Vector2(0, 42)
		InkTheme.apply_button_variant(mb, "primary" if InkTheme.ui_mode == mspec[1] else "default")
		InkTheme.bind_button_juice(mb)
		mb.pressed.connect(func():
			InkTheme.apply_settings(mspec[1], InkTheme.quality_level)
			dim.queue_free()
			_open_settings_modal()
		)
		mode_row.add_child(mb)

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", InkTheme.fs(13))
	body.text = (
		"九州大地图：点击城池步行或灵阵传送，右键拖拽镜头，滚轮缩放视角。\n"
		+ "斗法战场：战前择定五大古阵，战中聚灵施放万剑齐发、玄龟固阵、五行天雷。"
	)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)

	var close := Button.new()
	close.text = "关闭"
	close.custom_minimum_size = Vector2(140, 40)
	close.pressed.connect(func(): dim.queue_free())
	v.add_child(close)
