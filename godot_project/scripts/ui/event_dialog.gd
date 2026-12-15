extends Control
## 九州奇遇机缘弹窗（宣纸青墨双栏玉简 + 清晰标明收益与消耗的抉择）

signal event_closed(result_msg: String)

var _event_data: Dictionary = {}
var _result_lbl: Label
var _choice_box: VBoxContainer
var _close_btn: Button

func setup(event_data: Dictionary) -> void:
	_event_data = event_data

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	AudioMgr.play_sfx("event_chime", -5.0, 0.04)

	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.05, 0.07, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(220, 148)
	panel.size = Vector2(840, 424)
	InkTheme.apply_ink_panel(panel, 20.0)
	add_child(panel)
	InkTheme.animate_modal_open(panel, dim)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 14)
	panel.add_child(root_v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	root_v.add_child(head)

	var title := Label.new()
	title.text = "九州奇遇：%s" % str(_event_data.get("title", "机缘"))
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)

	var body_h := HBoxContainer.new()
	body_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_h.add_theme_constant_override("separation", 16)
	root_v.add_child(body_h)

	# 左栏：玉简徽章卡
	var left_card := PanelContainer.new()
	left_card.custom_minimum_size = Vector2(180, 0)
	InkTheme.apply_paper_panel(left_card, 12.0)
	body_h.add_child(left_card)
	var lv := VBoxContainer.new()
	lv.alignment = BoxContainer.ALIGNMENT_CENTER
	lv.add_theme_constant_override("separation", 10)
	left_card.add_child(lv)
	var ico := TextureRect.new()
	ico.custom_minimum_size = Vector2(96, 96)
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture = PixelArtGen.get_icon_texture("event")
	lv.add_child(ico)
	var tag := Label.new()
	tag.text = str(_event_data.get("title", "奇遇")).substr(0, 4)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 16)
	tag.add_theme_color_override("font_color", InkTheme.CINNABAR)
	tag.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	lv.add_child(tag)

	# 右栏：情景描述 + 抉择按钮
	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 12)
	body_h.add_child(right_v)

	var story_box := PanelContainer.new()
	story_box.custom_minimum_size = Vector2(0, 82)
	InkTheme.apply_paper_panel(story_box, 14.0)
	right_v.add_child(story_box)
	var story_lbl := Label.new()
	story_lbl.text = str(_event_data.get("story", ""))
	story_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_lbl.add_theme_font_size_override("font_size", 15)
	story_lbl.add_theme_color_override("font_color", InkTheme.INK_DARK)
	story_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	story_box.add_child(story_lbl)

	_choice_box = VBoxContainer.new()
	_choice_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_choice_box.add_theme_constant_override("separation", 8)
	right_v.add_child(_choice_box)

	var choices: Array = _event_data.get("choices", [])
	for i in range(choices.size()):
		var ch: Dictionary = choices[i]
		var req_st := int(ch.get("req_stones", 0))
		var b := Button.new()
		b.text = str(ch.get("label", "继续"))
		b.custom_minimum_size = Vector2(0, 44)
		b.disabled = (GameState.spirit_stones < req_st)
		InkTheme.apply_button_variant(b, "primary" if i == 0 else "default")
		InkTheme.bind_button_juice(b)
		var idx := i
		b.pressed.connect(func(): _on_pick(idx))
		_choice_box.add_child(b)

	var bot_h := HBoxContainer.new()
	bot_h.add_theme_constant_override("separation", 12)
	root_v.add_child(bot_h)
	_result_lbl = Label.new()
	_result_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_result_lbl.add_theme_color_override("font_color", InkTheme.JADE_LIGHT)
	bot_h.add_child(_result_lbl)

	_close_btn = Button.new()
	_close_btn.text = "收下机缘继续前行"
	_close_btn.custom_minimum_size = Vector2(180, 42)
	_close_btn.visible = false
	InkTheme.apply_button_variant(_close_btn, "gold")
	InkTheme.bind_button_juice(_close_btn)
	_close_btn.pressed.connect(func():
		event_closed.emit(_result_lbl.text)
		queue_free()
	)
	bot_h.add_child(_close_btn)

func _on_pick(choice_idx: int) -> void:
	var msg := GameState.resolve_world_event(str(_event_data.get("id", "")), choice_idx)
	_result_lbl.text = msg
	AudioMgr.play_sfx("level_up", -6.0, 0.04)
	for c in _choice_box.get_children():
		if c is Button:
			c.disabled = true
	_close_btn.visible = true
