extends Control
## 水墨修仙剧场弹窗：剧场背景 + 左右对称双立绘高亮切换 + 逐字打字机对话 + 修仙抉择分支

signal story_finished(story_id: String, reward_msg: String)

const StoryData = preload("res://scripts/data/story_data.gd")

var _story: Dictionary = {}
var _line_idx: int = 0
var _char_prog: float = 0.0
var _typing_done: bool = false
var _is_replay: bool = false

var _left_port: TextureRect
var _right_port: TextureRect
var _speaker_lbl: Label
var _title_lbl: Label
var _text_lbl: Label
var _hint_lbl: Label
var _choices_box: VBoxContainer
var _next_btn: Button

func setup(story_id: String, replay: bool = false) -> void:
	_story = StoryData.get_story(story_id)
	_is_replay = replay

func _ready() -> void:
	size = Vector2(1280, 720)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if _story.is_empty():
		_story = StoryData.STORIES[0]

	var bg := TextureRect.new()
	bg.size = Vector2(1280, 720)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var bg_tex := PixelArtGen.get_bg_texture(str(_story.get("bg", "bg_story_sect")))
	if bg_tex == null:
		bg_tex = PixelArtGen.get_bg_texture("bg_loading_map")
	bg.texture = bg_tex
	add_child(bg)

	var dim := ColorRect.new()
	dim.size = Vector2(1280, 720)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.06, 0.48)
	add_child(dim)

	# 左右对称人物半身立绘（放大并下沉，由底部对话框自然压住底边）
	_left_port = TextureRect.new()
	_left_port.position = Vector2(82, 184)
	_left_port.size = Vector2(320, 320)
	_left_port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var lp_key := "portrait_female" if (str(_story.get("left_portrait", "portrait_male")) == "portrait_male" and GameState.player_gender == "female") else str(_story.get("left_portrait", "portrait_male"))
	_left_port.texture = PixelArtGen.get_portrait_texture(lp_key)
	add_child(_left_port)

	_right_port = TextureRect.new()
	_right_port.position = Vector2(878, 184)
	_right_port.size = Vector2(320, 320)
	_right_port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_right_port.texture = PixelArtGen.get_portrait_texture(str(_story.get("right_portrait", "portrait_story_elder")))
	add_child(_right_port)

	# 右上角跳过按钮
	var skip_btn := Button.new()
	skip_btn.text = "跳过剧场"
	skip_btn.position = Vector2(1130, 24)
	skip_btn.custom_minimum_size = Vector2(124, 38)
	InkTheme.bind_button_juice(skip_btn)
	skip_btn.pressed.connect(_on_skip)
	add_child(skip_btn)

	# 底部青墨描金对话卷轴框（覆盖人物立绘底边）
	var dlg_panel := PanelContainer.new()
	dlg_panel.position = Vector2(64, 466)
	dlg_panel.size = Vector2(1152, 232)
	InkTheme.apply_ink_panel(dlg_panel, 18.0)
	add_child(dlg_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	dlg_panel.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	v.add_child(hdr)

	_speaker_lbl = Label.new()
	_speaker_lbl.add_theme_font_size_override("font_size", 26)
	_speaker_lbl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	hdr.add_child(_speaker_lbl)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title_lbl.add_theme_font_size_override("font_size", 17)
	_title_lbl.add_theme_color_override("font_color", InkTheme.PAPER_DIM)
	_title_lbl.text = "%s  %s" % [str(_story.get("category", "主线")), str(_story.get("title", ""))]
	hdr.add_child(_title_lbl)

	_text_lbl = Label.new()
	_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_lbl.add_theme_font_size_override("font_size", 23)
	_text_lbl.add_theme_color_override("font_color", InkTheme.PAPER)
	v.add_child(_text_lbl)

	_choices_box = VBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 8)
	_choices_box.visible = false
	v.add_child(_choices_box)

	var bot := HBoxContainer.new()
	v.add_child(bot)

	_hint_lbl = Label.new()
	_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_lbl.add_theme_font_size_override("font_size", 14)
	_hint_lbl.add_theme_color_override("font_color", InkTheme.PAPER)
	_hint_lbl.text = "点击继续或选择修仙抉择"
	bot.add_child(_hint_lbl)

	_next_btn = Button.new()
	_next_btn.text = "继续"
	_next_btn.custom_minimum_size = Vector2(130, 38)
	InkTheme.apply_button_variant(_next_btn, "gold")
	InkTheme.bind_button_juice(_next_btn)
	_next_btn.pressed.connect(_advance_line)
	bot.add_child(_next_btn)

	_show_current_line()

func _process(delta: float) -> void:
	if not _typing_done:
		_char_prog += delta * 38.0
		var total := _text_lbl.text.length()
		var show_n := mini(total, int(_char_prog))
		_text_lbl.visible_characters = show_n
		if show_n >= total:
			_typing_done = true
			_on_line_text_complete()

func _show_current_line() -> void:
	var lines: Array = _story.get("lines", [])
	if _line_idx >= lines.size():
		_line_idx = maxi(0, lines.size() - 1)
	var line: Dictionary = lines[_line_idx]
	var spk := str(line.get("speaker", ""))
	if spk == "掌门":
		spk = GameState.player_name
	_speaker_lbl.text = spk
	_text_lbl.text = str(line.get("text", ""))
	_text_lbl.visible_characters = 0
	_char_prog = 0.0
	_typing_done = false
	_choices_box.visible = false
	_next_btn.visible = true

	var side := str(line.get("side", "left"))
	if side == "left":
		_left_port.modulate = Color.WHITE
		_left_port.position.y = 172.0
		_right_port.modulate = Color(0.74, 0.76, 0.78, 0.90)
		_right_port.position.y = 186.0
	else:
		_right_port.modulate = Color.WHITE
		_right_port.position.y = 172.0
		_left_port.modulate = Color(0.74, 0.76, 0.78, 0.90)
		_left_port.position.y = 186.0

func _on_line_text_complete() -> void:
	var lines: Array = _story.get("lines", [])
	if _line_idx >= lines.size() - 1:
		_show_choices()

func _advance_line() -> void:
	if not _typing_done:
		_typing_done = true
		_text_lbl.visible_characters = _text_lbl.text.length()
		_on_line_text_complete()
		return
	var lines: Array = _story.get("lines", [])
	if _line_idx < lines.size() - 1:
		_line_idx += 1
		AudioMgr.play_sfx("ui_click", -7.0, 0.05)
		_show_current_line()

func _show_choices() -> void:
	_next_btn.visible = false
	for c in _choices_box.get_children():
		c.queue_free()
	var sid := str(_story.get("id", ""))
	var already_seen: bool = GameState.has_seen_story(sid)
	if _is_replay or already_seen:
		var done_b := Button.new()
		done_b.text = "重温完毕 返回"
		done_b.custom_minimum_size = Vector2(0, 42)
		InkTheme.apply_button_variant(done_b, "gold")
		InkTheme.bind_button_juice(done_b)
		done_b.pressed.connect(func():
			story_finished.emit(sid, "已重温【%s】" % str(_story.get("title", "")))
			queue_free()
		)
		_choices_box.add_child(done_b)
		_choices_box.visible = true
		_hint_lbl.text = "此段仙途记忆已铭刻玉简"
		return

	var choices: Array = _story.get("choices", [])
	for ch in choices:
		var b := Button.new()
		b.text = str(ch.get("label", "继续"))
		b.custom_minimum_size = Vector2(0, 42)
		b.add_theme_font_size_override("font_size", 18)
		InkTheme.apply_button_variant(b, "gold")
		InkTheme.bind_button_juice(b)
		b.pressed.connect(func():
			GameState.mark_story_seen(sid)
			if str(_story.get("beauty_meet_id", "")) != "":
				GameState.complete_beauty_meet(str(_story.beauty_meet_id))
			if str(_story.get("beauty_bond_id", "")) != "":
				GameState.complete_beauty_bond(str(_story.beauty_bond_id))
			var msg := GameState.apply_story_reward(ch.get("reward", {}))
			AudioMgr.play_sfx("event_chime", -4.0, 0.03)
			story_finished.emit(sid, msg)
			queue_free()
		)
		_choices_box.add_child(b)
	_choices_box.visible = true
	_hint_lbl.text = "请选择掌门应对之策"

func _on_skip() -> void:
	var sid := str(_story.get("id", ""))
	var msg := ""
	if not GameState.has_seen_story(sid) and not _is_replay:
		GameState.mark_story_seen(sid)
		if str(_story.get("beauty_meet_id", "")) != "":
			GameState.complete_beauty_meet(str(_story.beauty_meet_id))
		if str(_story.get("beauty_bond_id", "")) != "":
			GameState.complete_beauty_bond(str(_story.beauty_bond_id))
		var choices: Array = _story.get("choices", [])
		if choices.size() > 0:
			msg = GameState.apply_story_reward(choices[0].get("reward", {}))
	story_finished.emit(sid, msg)
	queue_free()
