extends Control
## 御敌遭遇弹窗（双栏阵营对比：修仙境界/五行灵根/道心状态 + 战利品灵材预期）

signal start_battle(enemy_group: Dictionary)
signal retreat_encounter

var _enemy_group: Dictionary = {}

func setup(enemy_group: Dictionary) -> void:
	_enemy_group = enemy_group

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.05, 0.07, 0.80)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(140, 108)
	panel.size = Vector2(1000, 504)
	InkTheme.apply_ink_panel(panel, 20.0)
	add_child(panel)
	InkTheme.animate_modal_open(panel, dim)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)

	var title := Label.new()
	title.text = "御敌斗法：%s" % str(_enemy_group.get("name", ""))
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	v.add_child(title)

	var enemy_count := 0
	for sq in _enemy_group.get("squads", []):
		enemy_count += int(sq.count)
	var ally_count := GameState.get_total_disciples()
	var p_pwr := GameState.estimate_player_power()
	var e_pwr := GameState.estimate_enemy_power(_enemy_group)
	var threat := GameState.get_threat_label(_enemy_group)
	var dh := GameState.get_dao_heart_buff()
	var realm := GameState.get_realm_info()

	# 中部三栏对称：我方立绘卡 | 神识战书对比 | 敌方立绘卡
	var mid_h := HBoxContainer.new()
	mid_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_h.add_theme_constant_override("separation", 16)
	v.add_child(mid_h)

	var p_card := PanelContainer.new()
	p_card.custom_minimum_size = Vector2(196, 0)
	InkTheme.apply_paper_panel(p_card, 10.0)
	mid_h.add_child(p_card)
	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 8)
	p_card.add_child(pv)
	var p_tex := TextureRect.new()
	p_tex.custom_minimum_size = Vector2(160, 180)
	p_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p_tex.texture = PixelArtGen.get_portrait_texture("portrait_female" if GameState.player_gender == "female" else "portrait_male")
	pv.add_child(p_tex)
	var p_lbl := Label.new()
	p_lbl.text = "%s\n%s %s" % [GameState.player_name, realm.name, GameState.spirit_root.short]
	p_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_lbl.add_theme_color_override("font_color", InkTheme.INK_DARK)
	p_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	pv.add_child(p_lbl)

	var center_paper := PanelContainer.new()
	center_paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	InkTheme.apply_paper_panel(center_paper, 14.0)
	mid_h.add_child(center_paper)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 12)
	center_paper.add_child(cv)

	var vs_row := HBoxContainer.new()
	vs_row.add_theme_constant_override("separation", 12)
	cv.add_child(vs_row)

	var left_c := PanelContainer.new()
	left_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	InkTheme.apply_ink_panel(left_c, 10.0)
	vs_row.add_child(left_c)
	var ll := Label.new()
	ll.text = "本宗\n出战：%d 人  战力：%d\n道心：%d (%s)" % [ally_count, p_pwr, GameState.dao_heart, dh.label]
	ll.add_theme_color_override("font_color", InkTheme.JADE_LIGHT)
	left_c.add_child(ll)

	var right_c := PanelContainer.new()
	right_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	InkTheme.apply_ink_panel(right_c, 10.0)
	vs_row.add_child(right_c)
	var rl := Label.new()
	rl.text = "来敌（%s）\n出战：%d 人  战力：%d\n威胁：%s  灵石：%d" % [
		str(_enemy_group.get("faction", "妖邪")),
		enemy_count, e_pwr, str(threat.text), int(_enemy_group.get("reward_stones", 150))
	]
	rl.add_theme_color_override("font_color", threat.color)
	right_c.add_child(rl)

	var loot_names: Array[String] = []
	for lid in _enemy_group.get("loot_pool", []):
		if GameState.ITEM_DEFS.has(lid):
			loot_names.append(str(GameState.ITEM_DEFS[lid].name))
	var loot_str := "、".join(loot_names) if loot_names.size() > 0 else "灵材"

	var quote_card := PanelContainer.new()
	quote_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	InkTheme.apply_card_panel(quote_card, InkTheme.GOLD, 12.0)
	cv.add_child(quote_card)
	var q_bb := (
		"[b][color=#e4be73]神识侦查[/color][/b]\n"
		+ "[color=#efe6d5]%s[/color]\n\n"
		+ "[b][color=#e4be73]预期战利品[/color][/b]  "
		+ "[color=#f2c96b]%d 灵石[/color]   [color=#6eb5a0]修为灵气[/color]   [color=#9cdcf2]%s[/color]"
	) % [
		str(_enemy_group.get("formation_hint", "")),
		int(_enemy_group.get("reward_stones", 150)),
		loot_str
	]
	quote_card.add_child(InkTheme.make_rich(q_bb, 14))

	var rk := str(_enemy_group.get("role_key", "demon"))
	var e_port_key := "portrait_demon" if rk == "demon" else ("portrait_enemy_sect" if rk == "enemy_sect" else "portrait_beast")
	var e_card := PanelContainer.new()
	e_card.custom_minimum_size = Vector2(196, 0)
	InkTheme.apply_paper_panel(e_card, 10.0)
	mid_h.add_child(e_card)
	var ev := VBoxContainer.new()
	ev.alignment = BoxContainer.ALIGNMENT_CENTER
	ev.add_theme_constant_override("separation", 8)
	e_card.add_child(ev)
	var e_tex := TextureRect.new()
	e_tex.custom_minimum_size = Vector2(160, 180)
	e_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	e_tex.texture = PixelArtGen.get_portrait_texture(e_port_key)
	ev.add_child(e_tex)
	var e_lbl := Label.new()
	e_lbl.text = "%s\n%s" % [str(_enemy_group.get("faction", "魔道")), str(_enemy_group.get("name", "敌修"))]
	e_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	e_lbl.add_theme_color_override("font_color", InkTheme.INK_DARK)
	e_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	ev.add_child(e_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 16)
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(btn_row)

	var flee_btn := Button.new()
	flee_btn.text = "遁法撤离"
	flee_btn.custom_minimum_size = Vector2(150, 44)
	InkTheme.bind_button_juice(flee_btn)
	flee_btn.pressed.connect(func(): retreat_encounter.emit(); queue_free())
	btn_row.add_child(flee_btn)

	var fight_btn := Button.new()
	fight_btn.text = "结阵斗法"
	fight_btn.custom_minimum_size = Vector2(180, 44)
	InkTheme.apply_button_variant(fight_btn, "danger")
	InkTheme.bind_button_juice(fight_btn)
	fight_btn.pressed.connect(func(): start_battle.emit(_enemy_group); queue_free())
	btn_row.add_child(fight_btn)
