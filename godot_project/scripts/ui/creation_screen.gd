extends Control
## 3 步问道玉简启程（1 测灵根 -> 2 择道脉 -> 3 定道号，双栏对称卷轴布局）

signal back_to_title
signal creation_completed

const STEP_NAMES := ["1 测灵根", "2 择道脉", "3 定道号"]
const RANDOM_NAMES := ["清虚道长", "云隐散人", "玄霄子", "青莲居士", "太微真君", "墨渊剑修", "灵犀仙子", "寒霜道姑"]

var _step: int = 0
var _step_buttons: Array[Button] = []
var _right_box: VBoxContainer
var _player_portrait: TextureRect
var _player_preview_mini: TextureRect
var _summary_lbl: Label
var _next_btn: Button
var _prev_btn: Button
var _bg_tex: ImageTexture

func _ready() -> void:
	_bg_tex = PixelArtGen.get_bg_texture("bg_creation")
	_build_ui()
	_refresh_step()

func _draw() -> void:
	if _bg_tex != null:
		draw_texture_rect(_bg_tex, Rect2(0, 0, 1280, 720), false)
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.06, 0.08, 0.10, 0.42))
	else:
		draw_rect(Rect2(0, 0, 1280, 720), Color("#172026"))

func _build_ui() -> void:
	var root_frame := PanelContainer.new()
	root_frame.position = Vector2(96, 48)
	root_frame.size = Vector2(1088, 624)
	InkTheme.apply_ink_panel(root_frame, 20.0)
	add_child(root_frame)

	var main_v := VBoxContainer.new()
	main_v.add_theme_constant_override("separation", 14)
	root_frame.add_child(main_v)

	# 顶部标题与 3 步玉简页签对齐
	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 12)
	main_v.add_child(top_h)

	var head_lbl := Label.new()
	head_lbl.text = "问道玉简"
	head_lbl.add_theme_font_size_override("font_size", 24)
	head_lbl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	head_lbl.custom_minimum_size = Vector2(140, 0)
	top_h.add_child(head_lbl)

	var step_row := HBoxContainer.new()
	step_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	step_row.add_theme_constant_override("separation", 10)
	top_h.add_child(step_row)
	for i in range(STEP_NAMES.size()):
		var sb := Button.new()
		sb.text = STEP_NAMES[i]
		sb.custom_minimum_size = Vector2(0, 40)
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		InkTheme.bind_button_juice(sb)
		sb.pressed.connect(func(): _step = i; _refresh_step())
		_step_buttons.append(sb)
		step_row.add_child(sb)

	# 中部双栏对称卷轴：左栏大立绘+道脉灵根卡，右栏抉择区
	var body_h := HBoxContainer.new()
	body_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_h.add_theme_constant_override("separation", 18)
	main_v.add_child(body_h)

	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(310, 0)
	InkTheme.apply_paper_panel(left_panel, 14.0)
	body_h.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	lv.alignment = BoxContainer.ALIGNMENT_CENTER
	left_panel.add_child(lv)

	_player_portrait = TextureRect.new()
	_player_portrait.custom_minimum_size = Vector2(220, 220)
	_player_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lv.add_child(_player_portrait)

	var mini_row := HBoxContainer.new()
	mini_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mini_row.add_theme_constant_override("separation", 12)
	lv.add_child(mini_row)

	_player_preview_mini = TextureRect.new()
	_player_preview_mini.custom_minimum_size = Vector2(64, 64)
	_player_preview_mini.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mini_row.add_child(_player_preview_mini)

	var root_ico := TextureRect.new()
	root_ico.custom_minimum_size = Vector2(44, 44)
	root_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	root_ico.texture = PixelArtGen.get_icon_texture("lotus")
	mini_row.add_child(root_ico)

	_summary_lbl = Label.new()
	_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_lbl.add_theme_font_size_override("font_size", 15)
	_summary_lbl.add_theme_color_override("font_color", InkTheme.INK_DARK)
	_summary_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	lv.add_child(_summary_lbl)

	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_h.add_child(right_panel)

	_right_box = VBoxContainer.new()
	_right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_box.add_theme_constant_override("separation", 12)
	right_panel.add_child(_right_box)

	# 底部严整对齐操作栏
	var bot_bar := HBoxContainer.new()
	bot_bar.add_theme_constant_override("separation", 12)
	main_v.add_child(bot_bar)

	var back_btn := Button.new()
	back_btn.text = "返回主菜单"
	back_btn.custom_minimum_size = Vector2(140, 44)
	InkTheme.bind_button_juice(back_btn)
	back_btn.pressed.connect(func(): back_to_title.emit())
	bot_bar.add_child(back_btn)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_bar.add_child(sp)

	_prev_btn = Button.new()
	_prev_btn.text = "上一步"
	_prev_btn.custom_minimum_size = Vector2(120, 44)
	InkTheme.bind_button_juice(_prev_btn)
	_prev_btn.pressed.connect(func(): _step = maxi(0, _step - 1); _refresh_step())
	bot_bar.add_child(_prev_btn)

	_next_btn = Button.new()
	_next_btn.text = "下一步"
	_next_btn.custom_minimum_size = Vector2(180, 44)
	InkTheme.apply_button_variant(_next_btn, "gold")
	InkTheme.bind_button_juice(_next_btn)
	_next_btn.pressed.connect(_on_next)
	bot_bar.add_child(_next_btn)

func _on_next() -> void:
	if _step < 2:
		_step += 1
		_refresh_step()
	else:
		GameState.new_game_defaults()
		creation_completed.emit()

func _refresh_summary() -> void:
	_summary_lbl.text = "道号：%s\n灵根：%s\n道脉：%s\n祖庭：%s" % [
		GameState.player_name,
		GameState.spirit_root.name,
		GameState.destiny.name,
		GameState.destiny.origin
	]

func _refresh_step() -> void:
	for i in range(_step_buttons.size()):
		InkTheme.apply_button_variant(_step_buttons[i], "gold" if i == _step else "default")
		_step_buttons[i].text = ("▶ " if i == _step else "") + STEP_NAMES[i]

	_prev_btn.disabled = (_step == 0)
	_next_btn.text = "踏入九州仙域" if _step == 2 else "下一步"

	_player_portrait.texture = PixelArtGen.get_portrait_texture("portrait_female" if GameState.player_gender == "female" else "portrait_male")
	_player_preview_mini.texture = PixelArtGen.get_cultivator_texture("leader")
	_refresh_summary()

	for c in _right_box.get_children():
		c.queue_free()

	match _step:
		0: _build_choice_step("灵根决定修士吐纳天地灵气之本源，不同五行灵根各具斗法与修行专长。", GameState.SPIRIT_ROOTS, GameState.spirit_root.id, 2, func(item): GameState.spirit_root = item)
		1: _build_choice_step("择定师门传承道脉，决定初始宗门底蕴、招募折扣与战利品倾向。", GameState.DESTINIES, GameState.destiny.id, 2, func(item): GameState.destiny = item)
		2: _build_identity_step()

func _build_choice_step(story: String, items: Array, selected_id: String, cols: int, on_pick: Callable) -> void:
	var dlg := PanelContainer.new()
	InkTheme.apply_paper_panel(dlg, 12.0)
	var lbl := Label.new()
	lbl.text = story
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", InkTheme.INK_DARK)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	dlg.add_child(lbl)
	_right_box.add_child(dlg)

	var grid := GridContainer.new()
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_right_box.add_child(grid)

	for item in items:
		var b := Button.new()
		var is_sel: bool = (item.id == selected_id)
		b.text = ("▶ " if is_sel else "") + item.name
		b.custom_minimum_size = Vector2(260, 48)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		InkTheme.apply_button_variant(b, "primary" if is_sel else "default")
		InkTheme.bind_button_juice(b)
		b.pressed.connect(func():
			on_pick.call(item)
			_refresh_step()
		)
		grid.add_child(b)

	var det_box := PanelContainer.new()
	det_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_box.add_child(det_box)
	var cur_desc := Label.new()
	for item in items:
		if item.id == selected_id:
			cur_desc.text = "【%s】\n\n%s" % [item.name, item.desc]
	cur_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cur_desc.add_theme_font_size_override("font_size", 16)
	cur_desc.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	det_box.add_child(cur_desc)

func _build_identity_step() -> void:
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	var n_lbl := Label.new()
	n_lbl.text = "掌门道号："
	n_lbl.custom_minimum_size = Vector2(96, 0)
	name_row.add_child(n_lbl)

	var edit := LineEdit.new()
	edit.text = GameState.player_name
	edit.custom_minimum_size = Vector2(0, 40)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.text_changed.connect(func(t: String):
		GameState.player_name = t if t.strip_edges() != "" else "清虚道长"
		_refresh_summary()
	)
	name_row.add_child(edit)

	var rnd := Button.new()
	rnd.text = "随机道号"
	rnd.custom_minimum_size = Vector2(110, 40)
	InkTheme.bind_button_juice(rnd)
	rnd.pressed.connect(func():
		GameState.player_name = RANDOM_NAMES[randi() % RANDOM_NAMES.size()]
		edit.text = GameState.player_name
		_refresh_summary()
	)
	name_row.add_child(rnd)
	_right_box.add_child(name_row)

	var g_row := HBoxContainer.new()
	g_row.add_theme_constant_override("separation", 10)
	_right_box.add_child(g_row)
	var g_lbl := Label.new()
	g_lbl.text = "道貌身形："
	g_lbl.custom_minimum_size = Vector2(96, 0)
	g_row.add_child(g_lbl)
	for g in [["male", "清朗男修"], ["female", "素雅女修"]]:
		var gb := Button.new()
		gb.text = g[1]
		gb.custom_minimum_size = Vector2(160, 42)
		gb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		InkTheme.apply_button_variant(gb, "primary" if GameState.player_gender == g[0] else "default")
		InkTheme.bind_button_juice(gb)
		gb.pressed.connect(func(): GameState.player_gender = g[0]; _refresh_step())
		g_row.add_child(gb)

	var sum_box := PanelContainer.new()
	sum_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	InkTheme.apply_paper_panel(sum_box, 14.0)
	_right_box.add_child(sum_box)

	var sum := Label.new()
	sum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sum.add_theme_font_size_override("font_size", 16)
	sum.add_theme_color_override("font_color", InkTheme.INK_DARK)
	sum.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	sum.text = (
		"启程总览\n\n"
		+ "掌门：%s（练气初期）\n"
		+ "灵根：%s — %s\n"
		+ "道脉：%s — %s\n"
		+ "初始家底：%d 灵石  |  12 名宗门弟子  |  青锋法剑、浮云道袍"
	) % [
		GameState.player_name,
		GameState.spirit_root.name, GameState.spirit_root.desc,
		GameState.destiny.name, GameState.destiny.desc,
		int(GameState.destiny.start_stones)
	]
	sum_box.add_child(sum)
