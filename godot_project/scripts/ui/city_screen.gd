extends Control
## 独立城池场景地图：城池实景底图 + 建筑地标交互 + 右侧常驻快捷导航

signal back_to_world

const DiceTrayCanvasScript = preload("res://scripts/ui/dice_tray_canvas.gd")

var _settlement: Dictionary = {}
var _modal_layer: Control
var _stones_lbl: Label
var _disciple_lbl: Label
var _heart_lbl: Label
var _qi_lbl: Label
var _city_desc_lbl: Label
var _selected_dice_count: int = 3
var _recruit_rolling: bool = false
var _active_stage_box: VBoxContainer
var _active_modal_msg: Label
var _active_rebuild_cb: Callable

func setup_city(settlement: Dictionary) -> void:
	_settlement = settlement

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if _settlement.is_empty() and GameState.settlements.size() > 0:
		_settlement = GameState.settlements[0]

	var sid = str(_settlement.get("id", "fuyun"))
	var ckey := "city_" + sid.replace("_market", "").replace("_vein", "")
	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture = PixelArtGen.get_bg_texture(ckey)
	add_child(bg)

	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.04, 0.06, 0.08, 0.22)
	add_child(shade)

	# 顶部城池状态栏
	var top_bar := PanelContainer.new()
	top_bar.position = Vector2(14, 10)
	top_bar.size = Vector2(1252, 56)
	InkTheme.apply_ink_panel(top_bar, 8.0)
	add_child(top_bar)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 14)
	top_bar.add_child(top_h)

	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", 2)
	top_h.add_child(title_v)

	var name_lbl := Label.new()
	name_lbl.text = str(_settlement.get("name", "浮云山门"))
	name_lbl.add_theme_font_size_override("font_size", InkTheme.fs(19))
	name_lbl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	title_v.add_child(name_lbl)

	_city_desc_lbl = Label.new()
	_city_desc_lbl.text = str(_settlement.get("desc", ""))
	_city_desc_lbl.add_theme_font_size_override("font_size", InkTheme.fs(12))
	_city_desc_lbl.add_theme_color_override("font_color", InkTheme.PAPER)
	title_v.add_child(_city_desc_lbl)

	var res_row := HBoxContainer.new()
	res_row.add_theme_constant_override("separation", 14)
	top_h.add_child(res_row)
	_stones_lbl = _add_stat_chip(res_row, "stones", InkTheme.GOLD_BRIGHT)
	_disciple_lbl = _add_stat_chip(res_row, "disciple", InkTheme.PAPER)
	_heart_lbl = _add_stat_chip(res_row, "heart", InkTheme.JADE_LIGHT)
	_qi_lbl = _add_stat_chip(res_row, "qi", Color("#9cdcf2"))

	# 城内建筑地标层（左侧 0..992 区域）
	var facilities := _get_city_facilities(sid)
	for fac in facilities:
		_spawn_map_landmark(fac)

	# 屏幕右侧常驻快捷导航栏
	var nav_p := PanelContainer.new()
	nav_p.position = Vector2(1006, 76)
	nav_p.size = Vector2(260, 628)
	InkTheme.apply_ink_panel(nav_p, 14.0)
	add_child(nav_p)

	var nav_v := VBoxContainer.new()
	nav_v.add_theme_constant_override("separation", 10)
	nav_p.add_child(nav_v)

	var nav_ttl := Label.new()
	nav_ttl.text = "城内快捷导航"
	nav_ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nav_ttl.add_theme_font_size_override("font_size", InkTheme.fs(18))
	nav_ttl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	nav_v.add_child(nav_ttl)

	var nav_hint := Label.new()
	nav_hint.text = "点击城内建筑地标或下方快捷入口即可前往办理"
	nav_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nav_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nav_hint.add_theme_font_size_override("font_size", InkTheme.fs(12))
	nav_hint.add_theme_color_override("font_color", Color("#b8c0c4"))
	nav_v.add_child(nav_hint)

	var nav_sc := ScrollContainer.new()
	nav_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nav_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nav_v.add_child(nav_sc)

	var nav_list := VBoxContainer.new()
	nav_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_list.add_theme_constant_override("separation", 8)
	nav_sc.add_child(nav_list)

	for fac in facilities:
		var nb := Button.new()
		nb.text = "%s\n%s" % [fac.title, fac.sub]
		nb.icon = PixelArtGen.get_icon_texture(fac.icon)
		nb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		nb.custom_minimum_size = Vector2(0, 62)
		InkTheme.apply_button_variant(nb, "primary")
		InkTheme.bind_button_juice(nb)
		nb.pressed.connect(_open_facility_modal.bind(fac.id, fac.title))
		nav_list.add_child(nb)

	var leave_btn := Button.new()
	leave_btn.text = "出城返回九州"
	leave_btn.icon = PixelArtGen.get_icon_texture("compass")
	leave_btn.custom_minimum_size = Vector2(0, 48)
	InkTheme.apply_button_variant(leave_btn, "gold")
	InkTheme.bind_button_juice(leave_btn)
	leave_btn.pressed.connect(func(): back_to_world.emit())
	nav_v.add_child(leave_btn)

	_modal_layer = Control.new()
	_modal_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_layer)

	GameState.state_changed.connect(_refresh_stats)
	InkTheme.settings_changed.connect(_refresh_stats)
	_refresh_stats()

func _exit_tree() -> void:
	if GameState.state_changed.is_connected(_refresh_stats):
		GameState.state_changed.disconnect(_refresh_stats)
	if InkTheme.settings_changed.is_connected(_refresh_stats):
		InkTheme.settings_changed.disconnect(_refresh_stats)

func _add_stat_chip(parent: HBoxContainer, icon_key: String, col: Color) -> Label:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	parent.add_child(h)
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(20, 20)
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture = PixelArtGen.get_icon_texture(icon_key)
	h.add_child(tr)
	var lb := Label.new()
	lb.add_theme_font_size_override("font_size", InkTheme.fs(14))
	lb.add_theme_color_override("font_color", col)
	h.add_child(lb)
	return lb

func _refresh_stats() -> void:
	var realm := GameState.get_realm_info()
	if _stones_lbl != null:
		_stones_lbl.text = "灵石 %d" % GameState.spirit_stones
		_stones_lbl.add_theme_font_size_override("font_size", InkTheme.fs(14))
	if _disciple_lbl != null:
		_disciple_lbl.text = "弟子 %d" % GameState.get_total_disciples()
		_disciple_lbl.add_theme_font_size_override("font_size", InkTheme.fs(14))
	if _heart_lbl != null:
		_heart_lbl.text = "道心 %d" % GameState.dao_heart
		_heart_lbl.add_theme_font_size_override("font_size", InkTheme.fs(14))
	if _qi_lbl != null:
		_qi_lbl.text = "修为 %d/%d" % [GameState.cultivation_qi, int(realm.req_qi)]
		_qi_lbl.add_theme_font_size_override("font_size", InkTheme.fs(14))

func _get_city_facilities(sid: String) -> Array[Dictionary]:
	if sid == "fuyun":
		return [
			{"id": "recruit", "title": "收徒堂", "sub": "广纳外门与内门修士", "icon": "disciple", "pos": Vector2(140, 320)},
			{"id": "alchemy", "title": "炼丹阁", "sub": "开炉炼制各品仙丹", "icon": "furnace", "pos": Vector2(440, 215)},
			{"id": "halls", "title": "宗门建设", "sub": "扩建四堂提升底蕴", "icon": "tower", "pos": Vector2(710, 290)},
			{"id": "spring", "title": "护山灵泉", "sub": "洗伤沐浴稳固道心", "icon": "lotus", "pos": Vector2(360, 510)}
		]
	elif sid == "luoxia_vein":
		return [
			{"id": "vein", "title": "上古泉眼", "sub": "布设护脉聚灵大阵", "icon": "vein", "pos": Vector2(430, 340)}
		]
	elif sid == "shuanghua":
		return [
			{"id": "market", "title": "霜华珍宝阁", "sub": "购置丹药与高阶法宝", "icon": "jade_sword", "pos": Vector2(180, 315)},
			{"id": "sell_market", "title": "北境灵材行", "sub": "每日波动行情收购灵材", "icon": "herb", "pos": Vector2(465, 250)},
			{"id": "bounty", "title": "斩妖悬赏阁", "sub": "接取并交付除魔悬赏", "icon": "talisman", "pos": Vector2(725, 360)},
			{"id": "trade_route", "title": "商路行", "sub": "今日商路行情", "icon": "stones", "pos": Vector2(175, 490)},
			{"id": "tavern_hire", "title": "仙栈客卿", "sub": "客卿与军械整备", "icon": "disciple", "pos": Vector2(600, 490)}
		]
	return [
		{"id": "market", "title": "珍宝阁", "sub": "购置丹药与本命法宝", "icon": "jade_sword", "pos": Vector2(175, 315)},
		{"id": "sell_market", "title": "灵材行", "sub": "每日波动行情收购灵材", "icon": "herb", "pos": Vector2(465, 260)},
		{"id": "bounty", "title": "除魔悬赏榜", "sub": "接取并交付除魔悬赏", "icon": "talisman", "pos": Vector2(725, 365)},
			{"id": "trade_route", "title": "商路行", "sub": "今日商路行情", "icon": "stones", "pos": Vector2(175, 490)},
			{"id": "tavern_hire", "title": "仙栈客卿", "sub": "客卿与军械整备", "icon": "disciple", "pos": Vector2(600, 490)}
	]

func _spawn_map_landmark(fac: Dictionary) -> void:
	var holder := VBoxContainer.new()
	holder.position = fac.pos
	holder.add_theme_constant_override("separation", 3)
	add_child(holder)

	var btn := Button.new()
	btn.text = "  " + str(fac.title)
	btn.icon = PixelArtGen.get_icon_texture(str(fac.icon))
	btn.custom_minimum_size = Vector2(180, 48)
	InkTheme.apply_button_variant(btn, "gold")
	InkTheme.bind_button_juice(btn)
	btn.pressed.connect(_open_facility_modal.bind(str(fac.id), str(fac.title)))
	holder.add_child(btn)

	var pin_p := PanelContainer.new()
	InkTheme.apply_ink_panel(pin_p, 3.0)
	holder.add_child(pin_p)
	var pin := Label.new()
	pin.text = "▼ " + str(fac.sub)
	pin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pin.add_theme_font_size_override("font_size", InkTheme.fs(12))
	pin.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	pin_p.add_child(pin)

func _count_item(item_id: String) -> int:
	for entry in GameState.inventory:
		if str(entry.get("item_id", entry.get("id", ""))) == item_id:
			return int(entry.get("count", 0))
	return 0

func _open_facility_modal(fac_id: String, fac_title: String) -> void:
	_recruit_rolling = false
	for c in _modal_layer.get_children():
		c.queue_free()
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.06, 0.07, 0.76)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(dim)

	var p := PanelContainer.new()
	p.position = Vector2(150, 74)
	p.size = Vector2(980, 580)
	InkTheme.apply_ink_panel(p, 18.0)
	dim.add_child(p)
	InkTheme.animate_modal_open(p, dim)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var ttl := Label.new()
	ttl.text = "%s  %s" % [str(_settlement.get("name", "")), fac_title]
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.add_theme_font_size_override("font_size", InkTheme.fs(22))
	ttl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	hdr.add_child(ttl)

	var close_b := Button.new()
	close_b.text = "返回城内"
	close_b.custom_minimum_size = Vector2(124, 40)
	InkTheme.apply_button_variant(close_b, "gold")
	InkTheme.bind_button_juice(close_b)
	close_b.pressed.connect(func():
		_recruit_rolling = false
		dim.queue_free()
		_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	)
	hdr.add_child(close_b)

	var msg := Label.new()
	msg.add_theme_font_size_override("font_size", InkTheme.fs(14))
	msg.add_theme_color_override("font_color", InkTheme.JADE_LIGHT)
	v.add_child(msg)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)

	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	sc.add_child(content)

	var rebuild_ref := [Callable()]
	var rebuild := func() -> void:
		for ch in content.get_children():
			ch.queue_free()
		_active_modal_msg = msg
		_active_rebuild_cb = rebuild_ref[0]
		match fac_id:
			"recruit":
				var rule_card := PanelContainer.new()
				InkTheme.apply_card_panel(rule_card, InkTheme.GOLD, 10.0)
				content.add_child(rule_card)
				var rule_bb := (
					"[b][color=#e4be73]天命问仙骰[/color][/b]  每枚问仙骰 [color=#f2c96b]%d 灵石[/color]（至多购 5 枚），依掷出总点数决弟子先天品阶：\n"
					+ "[color=#6eb5ff]蓝品 1~9点[/color]（仅可入外门）  |  "
					+ "[color=#c586ff]紫品 10~16点[/color]（可直入内门）  |  "
					+ "[color=#f2c96b]金品 17~22点[/color]（天骄赠礼）  |  "
					+ "[color=#ff665c]红品 23~30点[/color]（绝世仙姿）"
				) % GameState.DICE_COST
				rule_card.add_child(InkTheme.make_rich(rule_bb, 13))

				var ctrl_card := PanelContainer.new()
				InkTheme.apply_card_panel(ctrl_card, InkTheme.JADE_LIGHT, 10.0)
				content.add_child(ctrl_card)
				var ctrl_h := HBoxContainer.new()
				ctrl_h.add_theme_constant_override("separation", 10)
				ctrl_card.add_child(ctrl_h)

				var d_lbl := Label.new()
				d_lbl.text = "选购问仙骰："
				d_lbl.add_theme_font_size_override("font_size", InkTheme.fs(15))
				d_lbl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
				ctrl_h.add_child(d_lbl)

				for dn in range(1, GameState.DICE_MAX + 1):
					var db := Button.new()
					db.text = "%d 枚" % dn
					db.custom_minimum_size = Vector2(68, 40)
					db.disabled = _recruit_rolling
					InkTheme.apply_button_variant(db, "gold" if _selected_dice_count == dn else "default")
					InkTheme.bind_button_juice(db)
					db.pressed.connect(func():
						_selected_dice_count = dn
						rebuild_ref[0].call()
					)
					ctrl_h.add_child(db)

				var total_cost := _selected_dice_count * GameState.DICE_COST
				var afford := GameState.spirit_stones >= total_cost
				var cost_col := "#6eb5a0" if afford else "#ff665c"
				var cost_rtl := InkTheme.make_rich("耗费：[color=%s][b]%d[/b] 灵石[/color]" % [cost_col, total_cost], 14)
				ctrl_h.add_child(cost_rtl)

				var roll_b := Button.new()
				roll_b.text = "投掷问仙骰"
				roll_b.icon = PixelArtGen.get_icon_texture("stones")
				roll_b.custom_minimum_size = Vector2(180, 44)
				roll_b.disabled = _recruit_rolling or not afford or not GameState.pending_recruit_res.is_empty()
				InkTheme.apply_button_variant(roll_b, "gold" if (afford and GameState.pending_recruit_res.is_empty()) else "default")
				InkTheme.bind_button_juice(roll_b)
				ctrl_h.add_child(roll_b)

				var stage_box := VBoxContainer.new()
				stage_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				stage_box.add_theme_constant_override("separation", 10)
				content.add_child(stage_box)
				_active_stage_box = stage_box

				roll_b.pressed.connect(func():
					if _recruit_rolling:
						return
					var res := GameState.roll_recruit_dice(_selected_dice_count)
					if not bool(res.get("ok", false)):
						msg.text = str(res.get("msg", "灵石不足"))
						return
					roll_b.disabled = true
					_play_dice_recruit_anim(res, stage_box, msg, rebuild_ref[0])
				)

				var ad_roll: Button = Button.new()
				ad_roll.text = "观仙影 免费五骰寻仙 (%d/%d)" % [GameState.get_ad_remaining("free_five_dice"), GameState.get_ad_limit("free_five_dice")]
				ad_roll.disabled = _recruit_rolling or not GameState.pending_recruit_res.is_empty() or GameState.get_ad_remaining("free_five_dice") <= 0
				InkTheme.apply_button_variant(ad_roll, "gold")
				content.add_child(ad_roll)
				ad_roll.pressed.connect(func():
					ad_roll.disabled = true
					roll_b.disabled = true
					_recruit_rolling = true
					AdMgr.show_rewarded("free_five_dice", func():
						GameState.spirit_stones += GameState.DICE_COST * 5
						var res: Dictionary = GameState.roll_recruit_dice(5)
						if not bool(res.get("ok", false)):
							GameState.spirit_stones -= GameState.DICE_COST * 5
							_recruit_rolling = false
							if is_instance_valid(msg):
								msg.text = str(res.get("msg", "掷骰失败"))
							return
						if is_instance_valid(stage_box) and is_instance_valid(msg):
							_play_dice_recruit_anim(res, stage_box, msg, rebuild_ref[0])
						else:
							_recruit_rolling = false
					, func(err: String):
						_recruit_rolling = false
						if is_instance_valid(msg) and is_instance_valid(content):
							msg.text = err
							rebuild_ref[0].call()
					)
				)

				if not GameState.pending_recruit_res.is_empty():
					_render_recruit_card_reveal(GameState.pending_recruit_res, stage_box, msg, rebuild_ref[0])
				else:
					var idle_tray := Control.new()
					idle_tray.set_script(DiceTrayCanvasScript)
					stage_box.add_child(idle_tray)
					idle_tray.show_idle_dice(_selected_dice_count)
					var hint_c := PanelContainer.new()
					InkTheme.apply_card_panel(hint_c, InkTheme.INK_BORDER, 10.0)
					stage_box.add_child(hint_c)
					hint_c.add_child(InkTheme.make_rich("[center][color=#c2b59d]选择问仙骰数量后点击「投掷问仙骰」，盘中玉骰将真物理抛掷翻滚[/color][/center]", 13))
			"alchemy":
				var al_lv = int(GameState.sect_halls.get("alchemy_pavilion", 1))
				var sum_card := PanelContainer.new()
				InkTheme.apply_card_panel(sum_card, InkTheme.GOLD, 10.0)
				content.add_child(sum_card)
				var head_bb := (
					"[b][color=#e4be73]炼丹阁 第 %d 重[/color][/b]（灵石消耗 [color=#6eb5a0]-%d%%[/color]）   "
					+ "九叶灵草 [color=#6eb5a0]%d[/color]   妖狼利齿 [color=#f2c96b]%d[/color]   凝煞丹核 [color=#ff665c]%d[/color]"
				) % [al_lv, (al_lv - 1) * 15, _count_item("spirit_herb"), _count_item("wolf_fang"), _count_item("blood_core")]
				sum_card.add_child(InkTheme.make_rich(head_bb, 14))

				for rec in GameState.ALCHEMY_RECIPES:
					var m_cnt := _count_item(str(rec.mat_id))
					var mat_name: String = GameState.ITEM_DEFS[rec.mat_id].name
					var req_lv: int = int(rec.get("req_lv", 1))
					var need_mat: int = int(rec.mat_cnt)
					var cost_st: int = int(GameState.get_alchemy_stone_cost(int(rec.get("stone_cost", 40))))
					var unlocked: bool = al_lv >= req_lv
					var can_craft: bool = unlocked and m_cnt >= need_mat and GameState.spirit_stones >= cost_st

					var card := PanelContainer.new()
					InkTheme.apply_card_panel(card, InkTheme.JADE_LIGHT if can_craft else InkTheme.INK_BORDER, 10.0)
					content.add_child(card)
					var row := HBoxContainer.new()
					row.add_theme_constant_override("separation", 12)
					card.add_child(row)

					var ico := TextureRect.new()
					ico.custom_minimum_size = Vector2(36, 36)
					ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					ico.texture = PixelArtGen.get_icon_texture(str(GameState.ITEM_DEFS.get(rec.id, {}).get("icon", "pill")))
					row.add_child(ico)

					var mat_col := "#6eb5a0" if m_cnt >= need_mat else "#ff665c"
					var st_col := "#f2c96b" if GameState.spirit_stones >= cost_st else "#ff665c"
					var lv_tag := "" if unlocked else "  [color=#ff665c][需炼丹阁第%d重][/color]" % req_lv
					var bb := (
						"[b][color=#e4be73]%s[/color][/b]%s\n"
						+ "[color=#6eb5a0]%s[/color]\n"
						+ "消耗：[color=%s]%s %d/%d[/color]   [color=%s]%d 灵石[/color]"
					) % [rec.name, lv_tag, rec.desc, mat_col, mat_name, m_cnt, need_mat, st_col, cost_st]
					row.add_child(InkTheme.make_rich(bb, 13))

					var ab := Button.new()
					ab.text = "开炉炼制" if can_craft else ("未解锁" if not unlocked else "材料不足")
					ab.custom_minimum_size = Vector2(132, 42)
					ab.disabled = not can_craft
					InkTheme.apply_button_variant(ab, "primary" if can_craft else "default")
					InkTheme.bind_button_juice(ab)
					ab.pressed.connect(func():
						msg.text = GameState.craft_alchemy(str(rec.id))
						rebuild_ref[0].call()
					)
					row.add_child(ab)
			"halls":
				for hdef in GameState.SECT_HALL_DEFS:
					var hid := str(hdef.id)
					var lv = int(GameState.sect_halls.get(hid, 1))
					var hcost := GameState.get_hall_upgrade_cost(hid)
					var is_max = bool(hcost.get("maxed", false))
					var req_st = int(hcost.get("stones", 0))
					var mat_id = str(hcost.get("mat_id", "spirit_herb"))
					var mat_name: String = GameState.ITEM_DEFS.get(mat_id, {}).get("name", "灵材")
					var have_mat := _count_item(mat_id)
					var can_up := not is_max and GameState.spirit_stones >= req_st and have_mat >= 1

					var card := PanelContainer.new()
					InkTheme.apply_card_panel(card, InkTheme.GOLD_BRIGHT if can_up else (InkTheme.JADE_LIGHT if is_max else InkTheme.INK_BORDER), 12.0)
					content.add_child(card)
					var hrow := HBoxContainer.new()
					hrow.add_theme_constant_override("separation", 12)
					card.add_child(hrow)

					var hico := TextureRect.new()
					hico.custom_minimum_size = Vector2(36, 36)
					hico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					hico.texture = PixelArtGen.get_icon_texture(str(hdef.icon))
					hrow.add_child(hico)

					var info_v := VBoxContainer.new()
					info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					info_v.add_theme_constant_override("separation", 4)
					hrow.add_child(info_v)

					var title_h := HBoxContainer.new()
					title_h.add_theme_constant_override("separation", 8)
					info_v.add_child(title_h)
					var hn := Label.new()
					hn.text = str(hdef.name)
					hn.add_theme_font_size_override("font_size", InkTheme.fs(16))
					hn.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
					title_h.add_child(hn)
					title_h.add_child(InkTheme.make_badge("第 %d/%d 重" % [lv, int(hdef.max_lv)], InkTheme.GOLD if not is_max else InkTheme.JADE_LIGHT))

					var cost_bb := ""
					if is_max:
						cost_bb = "[color=#6eb5a0]已至宗门巅峰重数[/color]"
					else:
						var st_c := "#f2c96b" if GameState.spirit_stones >= req_st else "#ff665c"
						var mt_c := "#6eb5a0" if have_mat >= 1 else "#ff665c"
						cost_bb = "扩建消耗：[color=%s]%d 灵石[/color]   [color=%s]%s ×1（持有 %d）[/color]" % [st_c, req_st, mt_c, mat_name, have_mat]
					var desc_bb := "[color=#efe6d5]%s[/color]\n%s" % [str(hdef.desc), cost_bb]
					info_v.add_child(InkTheme.make_rich(desc_bb, 13))

					var hb := Button.new()
					hb.text = "已至巅峰" if is_max else ("扩建升级" if can_up else "条件未足")
					hb.custom_minimum_size = Vector2(132, 44)
					hb.disabled = not can_up
					InkTheme.apply_button_variant(hb, "gold" if can_up else "default")
					InkTheme.bind_button_juice(hb)
					hb.pressed.connect(func():
						msg.text = GameState.upgrade_sect_hall(hid)
						rebuild_ref[0].call()
					)
					hrow.add_child(hb)
			"spring":
				var w := GameState.get_total_wounded()
				var card := PanelContainer.new()
				InkTheme.apply_card_panel(card, InkTheme.JADE_LIGHT, 14.0)
				content.add_child(card)
				var sv := VBoxContainer.new()
				sv.add_theme_constant_override("separation", 10)
				card.add_child(sv)
				var w_col := "#ff665c" if w > 0 else "#6eb5a0"
				var s_bb := "[b][color=#e4be73]护山灵泉洗髓养伤[/color][/b]\n当前重伤弟子：[color=%s]%d 名[/color]   宗门道心：[color=#6eb5a0]%d / 100[/color]\n沐浴灵泉可一次性治愈全宗伤员并提升 [color=#6eb5a0]道心 +10[/color]。" % [w_col, w, GameState.dao_heart]
				sv.add_child(InkTheme.make_rich(s_bb, 14))
				var hb := Button.new()
				hb.text = "沐浴护山灵泉（消耗 30 灵石）"
				hb.custom_minimum_size = Vector2(0, 48)
				hb.disabled = GameState.spirit_stones < 30
				InkTheme.apply_button_variant(hb, "primary" if GameState.spirit_stones >= 30 else "default")
				InkTheme.bind_button_juice(hb)
				hb.pressed.connect(func():
					if GameState.spirit_stones >= 30:
						GameState.spirit_stones -= 30
						var cured := GameState.heal_wounded(999)
						GameState.dao_heart = mini(100, GameState.dao_heart + 10)
						GameState.state_changed.emit()
						msg.text = "灵泉沐浴完毕，治愈 %d 名伤员，道心 +10！" % cured
						rebuild_ref[0].call()
				)
				sv.add_child(hb)
				if w > 0:
					var ad_heal: Button = Button.new()
					ad_heal.text = "观仙影 免费治愈全宗伤员 (%d/%d)" % [GameState.get_ad_remaining("full_heal"), GameState.get_ad_limit("full_heal")]
					ad_heal.disabled = GameState.get_ad_remaining("full_heal") <= 0
					InkTheme.apply_button_variant(ad_heal, "gold")
					sv.add_child(ad_heal)
					ad_heal.pressed.connect(func():
						ad_heal.disabled = true
						AdMgr.show_rewarded("full_heal", func():
							var result: String = GameState.claim_ad_full_heal()
							if is_instance_valid(msg) and is_instance_valid(content):
								msg.text = result
								rebuild_ref[0].call()
						, func(err: String):
							if is_instance_valid(msg) and is_instance_valid(content):
								msg.text = err
								rebuild_ref[0].call()
						)
					)
			"vein":
				var claimed = bool(GameState.controlled_veins.get(_settlement.id, {}).get("claimed", false))
				var card := PanelContainer.new()
				InkTheme.apply_card_panel(card, InkTheme.JADE_LIGHT if claimed else InkTheme.GOLD, 14.0)
				content.add_child(card)
				var vv := VBoxContainer.new()
				vv.add_theme_constant_override("separation", 10)
				card.add_child(vv)
				var v_bb := "[b][color=#e4be73]落霞上古灵脉泉眼[/color][/b]\n" + ("[color=#6eb5a0]护脉聚灵大阵正在运转中，可点击下方收取每日积累的灵石与修为。[/color]" if claimed else "清剿附近血煞门残党后，消耗 [color=#f2c96b]150 灵石[/color] 布设护脉符阵，此后每日自动聚灵产出。")
				vv.add_child(InkTheme.make_rich(v_bb, 14))
				var vb := Button.new()
				vb.custom_minimum_size = Vector2(0, 50)
				vb.text = "领取护脉聚灵产出" if claimed else "布设护脉符阵（150 灵石）"
				InkTheme.apply_button_variant(vb, "primary" if claimed else "gold")
				InkTheme.bind_button_juice(vb)
				vb.pressed.connect(func():
					msg.text = GameState.claim_vein(str(_settlement.id))
					rebuild_ref[0].call()
				)
				vv.add_child(vb)
			"trade_route":
				if GameState.has_method("get_trade_goods_for_location"):
					var city_id: String = str(_settlement.get("id", ""))
					var faction_label: String = "中立"
					for fid in GameState.FACTIONS:
						var faction: Dictionary = GameState.FACTIONS[fid]
						if str(faction.get("loc_id", "")) == city_id:
							faction_label = "%s %s" % [str(faction.get("name", fid)), GameState.get_faction_tier_text(str(fid))]
							break
					var buy_mult: float = GameState.get_trade_price_multiplier_by_faction(city_id, true)
					var sell_mult: float = GameState.get_trade_price_multiplier_by_faction(city_id, false)
					content.add_child(InkTheme.make_rich("[b][color=#e4be73]今日商路行情[/color][/b]  %s  买价 x%.2f  卖价 x%.2f" % [faction_label, buy_mult, sell_mult], 16))
					var goods: Variant = GameState.call("get_trade_goods_for_location", city_id)
					if goods is Array:
						for entry in goods:
							if not entry is Dictionary:
								continue
							var good: Dictionary = entry
							var good_id: String = str(good.get("id", good.get("good_id", "")))
							var box: VBoxContainer = VBoxContainer.new()
							content.add_child(box)
							var tag: String = "[color=#6eb5a0][特产低价][/color]" if bool(good.get("is_specialty", good.get("specialty", false))) else ("[color=#ff776b][紧缺高收][/color]" if bool(good.get("is_scarce", good.get("scarce", false))) else "")
							box.add_child(InkTheme.make_rich("[b]%s[/b] %s\n买 %s  卖 %s  库存 %s  持有 %s" % [str(good.get("name", good_id)), tag, str(good.get("buy_price", 0)), str(good.get("sell_price", 0)), str(good.get("stock", 0)), str(good.get("owned", good.get("inventory", 0)))], 13))
							var buttons: HBoxContainer = HBoxContainer.new()
							box.add_child(buttons)
							for spec in [["买1", "buy_trade_good", 1], ["买5", "buy_trade_good", 5], ["卖1", "sell_trade_good", 1], ["卖5", "sell_trade_good", 5]]:
								var button: Button = Button.new()
								button.text = str(spec[0])
								button.disabled = not GameState.has_method(str(spec[1]))
								buttons.add_child(button)
								button.pressed.connect(func():
									var result: Variant = GameState.call(str(spec[1]), city_id, good_id, int(spec[2]))
									msg.text = str(result.get("message", "交易完成" if bool(result.get("ok", false)) else "交易失败")) if result is Dictionary else str(result)
									rebuild_ref[0].call()
								)
					if GameState.has_method("get_best_trade_routes"):
						var routes: Variant = GameState.call("get_best_trade_routes", city_id)
						if routes is Array:
							for route in routes:
								if route is Dictionary:
									content.add_child(InkTheme.make_rich("购%s -> %s 预计每件赚 +%s 灵石" % [str(route.get("good_name", route.get("name", "商品"))), str(route.get("target_name", "邻城")), str(route.get("unit_profit", 0))], 12))
			"market":
				var grid := GridContainer.new()
				grid.columns = 2
				grid.add_theme_constant_override("h_separation", 10)
				grid.add_theme_constant_override("v_separation", 10)
				content.add_child(grid)
				for item_id in ["heal_pill", "calm_pill", "qi_pill", "jade_sword", "array_plate", "wind_robe", "spirit_pet", "fire_talisman"]:
					var item: Dictionary = GameState.ITEM_DEFS[item_id]
					var afford := GameState.spirit_stones >= int(item.price)
					var card := PanelContainer.new()
					card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					InkTheme.apply_card_panel(card, InkTheme.GOLD if afford else InkTheme.INK_BORDER, 8.0)
					grid.add_child(card)
					var ih := HBoxContainer.new()
					ih.add_theme_constant_override("separation", 8)
					card.add_child(ih)
					var ico := TextureRect.new()
					ico.custom_minimum_size = Vector2(32, 32)
					ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					ico.texture = PixelArtGen.get_icon_texture(item.icon)
					ih.add_child(ico)
					var pcol := "#f2c96b" if afford else "#ff665c"
					var ibb = "[b][color=#e4be73]%s[/color][/b]\n[color=#c2b59d]%s[/color]  [color=%s]%d 灵石[/color]" % [item.name, str(item.get("desc", "宗门珍品")), pcol, int(item.price)]
					ih.add_child(InkTheme.make_rich(ibb, 12))
					var ib := Button.new()
					ib.text = "购入"
					ib.custom_minimum_size = Vector2(76, 38)
					ib.disabled = not afford
					InkTheme.apply_button_variant(ib, "gold" if afford else "default")
					InkTheme.bind_button_juice(ib)
					ib.pressed.connect(func():
						if GameState.spirit_stones >= item.price:
							GameState.spirit_stones -= item.price
							GameState.add_item(item_id, 1)
							msg.text = "已购入【%s】放入乾坤袋！" % item.name
							rebuild_ref[0].call()
					)
					ih.add_child(ib)

			"tavern_hire":
				content.add_child(InkTheme.make_rich("客卿与军械整备", 18))
				for spec in [["蓝阶散修客卿 320 灵石", "blue"], ["紫阶散修客卿 580 灵石", "purple"], ["金阶散修客卿 920 灵石", "gold"]]:
					var hire: Button = Button.new()
					hire.text = str(spec[0])
					hire.disabled = not GameState.has_method("hire_mercenary_guest")
					content.add_child(hire)
					hire.pressed.connect(func():
						msg.text = str(GameState.call("hire_mercenary_guest", str(spec[1])))
						rebuild_ref[0].call()
					)
				var armory: Button = Button.new()
				armory.text = "升级宗门制式法器"
				armory.disabled = not GameState.has_method("upgrade_sect_armory")
				content.add_child(armory)
				armory.pressed.connect(func():
					msg.text = str(GameState.call("upgrade_sect_armory"))
					rebuild_ref[0].call()
				)
				if not GameState.has_method("hire_mercenary_guest") or not GameState.has_method("upgrade_sect_armory"):
					content.add_child(InkTheme.make_rich("相关功能暂未开放", 14))
			"sell_market":
				var hdr_c := PanelContainer.new()
				InkTheme.apply_card_panel(hdr_c, InkTheme.GOLD, 10.0)
				content.add_child(hdr_c)
				hdr_c.add_child(InkTheme.make_rich("[b][color=#e4be73]今日坊市灵材收购行情[/color][/b]（每日换日波动，[color=#ff665c]紧俏高价[/color]时抛售收益最高）", 14))
				for mid in ["spirit_herb", "wolf_fang", "blood_core"]:
					var cnt := _count_item(mid)
					var mdef: Dictionary = GameState.ITEM_DEFS[mid]
					var unit_p := GameState.get_market_sell_price(mid)
					var trend := GameState.get_market_trend_label(mid)
					var tr_col := "#ff665c" if trend == "紧俏高价" else ("#6eb5ff" if trend == "充裕低价" else "#efe6d5")
					var card := PanelContainer.new()
					InkTheme.apply_card_panel(card, Color(tr_col), 10.0)
					content.add_child(card)
					var mrow := HBoxContainer.new()
					mrow.add_theme_constant_override("separation", 10)
					card.add_child(mrow)
					var m_ico := TextureRect.new()
					m_ico.custom_minimum_size = Vector2(32, 32)
					m_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					m_ico.texture = PixelArtGen.get_icon_texture(str(mdef.icon))
					mrow.add_child(m_ico)
					var mbb := "[b][color=#e4be73]%s[/color][/b]  [[color=%s]%s[/color]]\n单价 [color=#f2c96b]%d 灵石[/color]   乾坤袋持有：[color=#6eb5a0]%d[/color]" % [mdef.name, tr_col, trend, unit_p, cnt]
					mrow.add_child(InkTheme.make_rich(mbb, 13))
					var sb := Button.new()
					sb.text = "售出 1 份 (+%d 灵石)" % unit_p
					sb.custom_minimum_size = Vector2(170, 40)
					sb.disabled = cnt <= 0
					InkTheme.apply_button_variant(sb, "gold" if cnt > 0 else "default")
					InkTheme.bind_button_juice(sb)
					sb.pressed.connect(func():
						msg.text = GameState.sell_item_at_market(mid, 1)
						rebuild_ref[0].call()
					)
					mrow.add_child(sb)
			"bounty":
				for b in GameState.bounties:
					var card := PanelContainer.new()
					InkTheme.apply_card_panel(card, InkTheme.GOLD_BRIGHT if (b.done and b.accepted) else (InkTheme.JADE_LIGHT if b.accepted else InkTheme.INK_BORDER), 10.0)
					content.add_child(card)
					var brow := HBoxContainer.new()
					brow.add_theme_constant_override("separation", 10)
					card.add_child(brow)
					var b_bb := "[b][color=#e4be73]%s[/color][/b]\n赏金：[color=#f2c96b]%d 灵石[/color]   宗门声望：[color=#6eb5a0]+%d[/color]" % [b.title, int(b.reward), int(b.rep)]
					brow.add_child(InkTheme.make_rich(b_bb, 13))
					var bb := Button.new()
					bb.custom_minimum_size = Vector2(150, 42)
					if b.done and b.accepted:
						bb.text = "交付领赏"
						InkTheme.apply_button_variant(bb, "gold")
						bb.pressed.connect(func():
							var result: Dictionary = GameState.claim_tracked_task_reward(str(b.id))
							msg.text = str(result.get("msg", ""))
							rebuild_ref[0].call()
						)
					elif b.accepted:
						bb.text = "讨伐进行中"
						bb.disabled = true
					else:
						bb.text = "接取悬赏"
						InkTheme.apply_button_variant(bb, "primary")
						bb.pressed.connect(func(): b.accepted = true; msg.text = "已接下【%s】！" % b.title; rebuild_ref[0].call())
					brow.add_child(bb)

	rebuild_ref[0] = rebuild
	rebuild.call()

func _play_dice_recruit_anim(res: Dictionary, stage_box: VBoxContainer, msg: Label, rebuild_cb: Callable) -> void:
	_recruit_rolling = true
	for c in stage_box.get_children():
		c.queue_free()

	var tier: Dictionary = res.get("tier", {})
	var tier_col = Color(str(tier.get("color_hex", "#6eb5ff")))
	var rolls: Array = res.get("rolls", [])

	var tray := Control.new()
	tray.set_script(DiceTrayCanvasScript)
	stage_box.add_child(tray)

	var sum_lbl := Label.new()
	sum_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sum_lbl.add_theme_font_size_override("font_size", InkTheme.fs(18))
	sum_lbl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	sum_lbl.text = "玉骰入盘翻滚中……"
	stage_box.add_child(sum_lbl)

	tray.dice_settled.connect(func(_idx: int, _val: int, running_sum: int):
		if is_instance_valid(sum_lbl):
			sum_lbl.text = "已定格点数合计：%d 点" % running_sum
	)
	tray.start_roll(rolls, tier_col)

	await tray.roll_finished
	if not is_instance_valid(stage_box):
		_recruit_rolling = false
		return

	var total_pts = int(res.get("total", 0))
	sum_lbl.text = "总点数 %d 点 — 天命定格【%s】！" % [total_pts, str(tier.get("name", ""))]
	sum_lbl.add_theme_color_override("font_color", tier_col)
	await get_tree().create_timer(0.38).timeout
	if not is_instance_valid(stage_box):
		_recruit_rolling = false
		return

	AudioMgr.play_sfx("beauty_chime" if bool(res.get("can_inner", false)) else "event_chime", -3.0, 0.03)
	_recruit_rolling = false
	_render_recruit_card_reveal(res, stage_box, msg, rebuild_cb, true)

func _render_recruit_card_reveal(res: Dictionary, stage_box: VBoxContainer, msg: Label, rebuild_cb: Callable, with_anim: bool = false) -> void:
	for c in stage_box.get_children():
		c.queue_free()

	var tier: Dictionary = res.get("tier", {})
	var tier_col = Color(str(tier.get("color_hex", "#6eb5ff")))
	var rolls: Array = res.get("rolls", [])
	var roll_str := " + ".join(rolls.map(func(x): return str(x)))

	var card := PanelContainer.new()
	InkTheme.apply_card_panel(card, tier_col, 14.0)
	stage_box.add_child(card)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 10)
	card.add_child(cv)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 14)
	cv.add_child(top_h)

	var pt := TextureRect.new()
	pt.custom_minimum_size = Vector2(96, 96)
	pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pt.texture = PixelArtGen.get_portrait_texture(str(res.get("portrait", "portrait_male")))
	top_h.add_child(pt)

	var info_v := VBoxContainer.new()
	info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_v.add_theme_constant_override("separation", 6)
	top_h.add_child(info_v)

	var name_h := HBoxContainer.new()
	name_h.add_theme_constant_override("separation", 8)
	info_v.add_child(name_h)
	name_h.add_child(InkTheme.make_badge(str(tier.get("name", "蓝品")), tier_col))
	var nl := Label.new()
	nl.text = str(res.get("name", "新晋弟子"))
	nl.add_theme_font_size_override("font_size", InkTheme.fs(20))
	nl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	name_h.add_child(nl)

	var tr: Dictionary = res.get("trait", {})
	var can_in = bool(res.get("can_inner", false))
	var gate_txt := "[color=#6eb5a0]达到紫品以上，可直入内门或先在外门历练[/color]" if can_in else "[color=#6eb5ff]根骨为蓝品，须先拜入外门打磨（紫品及以上方可入内门）[/color]"
	var det_bb := (
		"问仙骰点数：[color=#f2c96b]%s = %d 点[/color]\n"
		+ "先天特质：[color=#e4be73]%s[/color]（[color=#6eb5a0]%s[/color]）\n"
		+ "%s\n"
		+ "[color=#c2b59d]%s[/color]"
	) % [roll_str, int(res.get("total", 0)), str(tr.get("name", "")), str(tr.get("desc", "")), gate_txt, str(tier.get("desc", ""))]
	info_v.add_child(InkTheme.make_rich(det_bb, 13))

	cv.add_child(InkTheme.make_divider())

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	cv.add_child(btn_row)

	var specs := [["outer_disciple", "暂入外门历练" if can_in else "拜入外门弟子", "primary"]]
	if can_in:
		specs.append(["inner_sword", "直入内门剑修", "gold"])
		specs.append(["inner_tank", "直入内门体修", "gold"])
		specs.append(["inner_talisman", "直入内门符修", "gold"])

	for sp in specs:
		var ab := Button.new()
		ab.text = sp[1]
		ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ab.custom_minimum_size = Vector2(0, 44)
		InkTheme.apply_button_variant(ab, sp[2])
		InkTheme.bind_button_juice(ab)
		ab.pressed.connect(func():
			var out_msg = GameState.assign_recruited_disciple(res, sp[0])
			msg.text = out_msg
			AudioMgr.play_sfx("alchemy_done", -4.0, 0.03)
			rebuild_cb.call()
		)
		btn_row.add_child(ab)

	if with_anim:
		card.pivot_offset = Vector2(420, 120)
		card.scale = Vector2(0.72, 0.72)
		card.modulate = Color(1.3, 1.3, 1.3, 0.0)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(card, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "modulate", Color.WHITE, 0.24)

