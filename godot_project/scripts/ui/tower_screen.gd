extends Control
## 镇妖古塔 (Rogue 爬塔)：9 层 3 重天分支节点、6 种战场环境法则、三选一天道赐福、塔外资源反哺

signal back_to_world
signal enter_tower_battle(enemy_group: Dictionary)

var _top_lbl: Label
var _diff_box: HBoxContainer
var _status_lbl: Label
var _nodes_box: HBoxContainer
var _blessings_lbl: Label
var _modal_layer: Control
var _returning_from_battle: bool = false
var _battle_won: bool = true

func setup_return(from_battle: bool, won: bool) -> void:
	_returning_from_battle = from_battle
	_battle_won = won

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.active_tower_run.is_empty() or not bool(GameState.active_tower_run.get("active", false)):
		GameState.start_tower_run()

	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture = PixelArtGen.get_bg_texture("bg_loading_battle")
	add_child(bg)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.07, 0.10, 0.72)
	add_child(dim)

	var root_v := VBoxContainer.new()
	root_v.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_v.offset_left = 44
	root_v.offset_top = 28
	root_v.offset_right = -44
	root_v.offset_bottom = -28
	root_v.add_theme_constant_override("separation", 14)
	add_child(root_v)

	# 顶部状态条
	var top_p := PanelContainer.new()
	InkTheme.apply_ink_panel(top_p, 12.0)
	root_v.add_child(top_p)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 12)
	top_p.add_child(th)

	var t_ico := TextureRect.new()
	t_ico.custom_minimum_size = Vector2(36, 36)
	t_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t_ico.texture = PixelArtGen.get_icon_texture("tower")
	th.add_child(t_ico)

	_top_lbl = Label.new()
	_top_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_lbl.add_theme_font_size_override("font_size", InkTheme.fs(18))
	_top_lbl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	th.add_child(_top_lbl)

	_diff_box = HBoxContainer.new()
	_diff_box.add_theme_constant_override("separation", 6)
	th.add_child(_diff_box)

	var retreat_btn := Button.new()
	retreat_btn.text = "携宝归宗（结算撤离）"
	retreat_btn.custom_minimum_size = Vector2(150, 40)
	InkTheme.apply_button_variant(retreat_btn, "gold")
	InkTheme.bind_button_juice(retreat_btn)
	retreat_btn.pressed.connect(func(): _show_summary_modal(false))
	th.add_child(retreat_btn)

	# 提示与状态区
	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 16)
	_status_lbl.add_theme_color_override("font_color", InkTheme.PAPER)
	root_v.add_child(_status_lbl)

	# 中央分支节点区
	_nodes_box = HBoxContainer.new()
	_nodes_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_nodes_box.add_theme_constant_override("separation", 18)
	root_v.add_child(_nodes_box)

	# 底部赐福与战利品预览栏
	var bot_p := PanelContainer.new()
	InkTheme.apply_ink_panel(bot_p, 10.0)
	root_v.add_child(bot_p)
	_blessings_lbl = Label.new()
	_blessings_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_blessings_lbl.add_theme_font_size_override("font_size", 14)
	_blessings_lbl.add_theme_color_override("font_color", InkTheme.PAPER)
	bot_p.add_child(_blessings_lbl)

	_modal_layer = Control.new()
	_modal_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_layer)

	_refresh_view()

	if _returning_from_battle:
		if not _battle_won:
			_show_summary_modal(false)
		else:
			if bool(GameState.active_tower_run.get("pending_blessing", false)):
				_open_blessing_modal(bool(GameState.active_tower_run.get("pending_rare", false)))
	elif not GameState.has_seen_story("story_tower_intro"):
		var sd := Control.new()
		sd.set_script(load("res://scripts/ui/story_dialog.gd"))
		sd.setup("story_tower_intro", false)
		sd.story_finished.connect(func(_sid: String, _msg: String): _refresh_view())
		_modal_layer.add_child(sd)

func _get_realm_tier_name(floor_num: int) -> String:
	if floor_num <= 3:
		return "凡尘外阁"
	elif floor_num <= 6:
		return "灵脉中殿"
	elif floor_num <= 9:
		return "九幽深渊"
	return "太古无尽劫"

func _refresh_view() -> void:
	var run := GameState.active_tower_run
	var floor_num: int = int(run.get("floor", 1))
	var dinfo := GameState.get_tower_diff_info()
	_top_lbl.text = "镇妖古塔[%s 无尽] 第 %d 层  %s  道心 %d  最高纪录 %d 层" % [
		dinfo.name, floor_num, _get_realm_tier_name(floor_num), GameState.dao_heart, GameState.tower_best_floor
	]
	for c in _diff_box.get_children():
		c.queue_free()
	if floor_num == 1 and run.get("blessings", []).is_empty():
		for dspec in [["凡劫", "normal"], ["灵劫", "spirit"], ["天劫", "heaven"]]:
			var db := Button.new()
			db.text = dspec[0]
			db.custom_minimum_size = Vector2(64, 34)
			InkTheme.apply_button_variant(db, "gold" if str(dinfo.id) == dspec[1] else "default")
			InkTheme.bind_button_juice(db)
			db.pressed.connect(func():
				GameState.start_tower_run(dspec[1])
				_refresh_view()
			)
			_diff_box.add_child(db)
	_status_lbl.text = "择一节点破关前行，同流派赐福可触发羁绊共鸣，战后三选一天道赐福（收益倍率 x%.1f）" % float(dinfo.loot_mult)

	for c in _nodes_box.get_children():
		c.queue_free()

	GameState.ensure_tower_floor(floor_num)
	var floors: Array = run.get("floors", [])
	if floor_num - 1 >= 0 and floor_num - 1 < floors.size():
		var fdata: Dictionary = floors[floor_num - 1]
		var nodes: Array = fdata.get("nodes", [])
		for nd in nodes:
			_nodes_box.add_child(_build_node_card(floor_num, nd))

	var b_names: Array[String] = []
	for bid in run.get("blessings", []):
		for bd in GameState.TOWER_BLESSINGS:
			if bd.id == str(bid):
				b_names.append(str(bd.name))
				break
	var b_str := "  ".join(b_names) if b_names.size() > 0 else "暂无（破阵后三选一获取）"
	var syn := GameState.get_tower_synergies()
	var syn_tags: Array = syn.get("tags", [])
	var syn_str := ("  |  流派共鸣：" + " / ".join(syn_tags)) if syn_tags.size() > 0 else ""
	_blessings_lbl.text = "本趟暂存战利品：灵石 %d  修为 %d  悟道残页 %d  同心玉佩 %d%s\n已携天道赐福：%s" % [
		int(run.get("loot_stones", 0)), int(run.get("loot_qi", 0)),
		int(run.get("loot_pages", 0)), int(run.get("loot_tokens", 0)), syn_str, b_str
	]

func _build_node_card(floor_num: int, nd: Dictionary) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	InkTheme.apply_paper_panel(p, 16.0)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)

	var ntype := str(nd.get("type", "battle"))
	var type_tag := "妖阵死斗"
	var ico_key := "sword"
	var btn_var := "primary"
	if ntype == "boss":
		type_tag = "守关妖王"
		ico_key = "tribulation"
		btn_var = "danger"
	elif ntype == "elite":
		type_tag = "魔道精英"
		ico_key = "talisman"
		btn_var = "danger"
	elif ntype == "event":
		type_tag = "古修奇遇"
		ico_key = "event"
		btn_var = "gold"
	elif ntype == "rest":
		type_tag = "灵泉休整"
		ico_key = "lotus"
		btn_var = "primary"
	elif ntype == "shop":
		type_tag = "妖商秘阁"
		ico_key = "furnace"
		btn_var = "gold"

	var hdr := Label.new()
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 14)
	hdr.add_theme_color_override("font_color", InkTheme.CINNABAR)
	hdr.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	hdr.text = "[ %s ]" % type_tag
	v.add_child(hdr)

	var ico := TextureRect.new()
	ico.custom_minimum_size = Vector2(96, 96)
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture = PixelArtGen.get_icon_texture(ico_key)
	v.add_child(ico)

	var ttl := Label.new()
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.add_theme_font_size_override("font_size", 20)
	ttl.add_theme_color_override("font_color", InkTheme.INK_DARK)
	ttl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	ttl.text = str(nd.get("title", "未知节点"))
	v.add_child(ttl)

	var mod_id := str(nd.get("mod_id", ""))
	var mod_txt := ""
	if mod_id != "" and GameState.TOWER_MODIFIERS.has(mod_id):
		var md: Dictionary = GameState.TOWER_MODIFIERS[mod_id]
		mod_txt = "【环境法则 %s】\n%s\n\n" % [md.name, md.desc]

	var desc := Label.new()
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", InkTheme.INK_DARK)
	desc.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	desc.text = mod_txt + str(nd.get("desc", ""))
	v.add_child(desc)

	var go := Button.new()
	go.text = "踏入此路"
	go.custom_minimum_size = Vector2(0, 46)
	InkTheme.apply_button_variant(go, btn_var)
	InkTheme.bind_button_juice(go)
	go.pressed.connect(func(): _on_select_node(floor_num, nd))
	v.add_child(go)
	return p

func _on_select_node(floor_num: int, nd: Dictionary) -> void:
	var ntype := str(nd.get("type", "battle"))
	if ntype in ["battle", "elite", "boss"]:
		AudioMgr.play_sfx("tower_gong", -4.0, 0.02)
		var eg := GameState.build_tower_enemy_group(floor_num, nd)
		enter_tower_battle.emit(eg)
	elif ntype == "event":
		AudioMgr.play_sfx("event_chime", -4.0, 0.03)
		_open_tower_event_modal(str(nd.get("event_id", "tev_stele")))
	elif ntype == "rest":
		AudioMgr.play_sfx("alchemy_done", -5.0, 0.03)
		_open_rest_modal()
	elif ntype == "shop":
		AudioMgr.play_sfx("event_chime", -4.0, 0.03)
		_open_shop_modal()

func _advance_floor_after_non_battle() -> void:
	var f: int = int(GameState.active_tower_run.get("floor", 1))
	GameState.active_tower_run["floor"] = f + 1
	_refresh_view()

func _open_blessing_modal(guaranteed_rare: bool, rerolled: bool = false) -> void:
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.06, 0.88)
	_modal_layer.add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(140, 175)
	panel.size = Vector2(1000, 360)
	InkTheme.apply_ink_panel(panel, 20.0)
	dim.add_child(panel)
	InkTheme.animate_modal_open(panel, dim)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)

	var ttl := Label.new()
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.add_theme_font_size_override("font_size", 24)
	ttl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	ttl.text = "破阵天道赐福 三择其一"
	v.add_child(ttl)

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)

	var reroll_btn: Button = Button.new()
	reroll_btn.text = "观仙影 重刷天道赐福 (%d/%d)" % [GameState.get_ad_remaining("tower_reroll"), GameState.get_ad_limit("tower_reroll")]
	reroll_btn.disabled = rerolled or GameState.get_ad_remaining("tower_reroll") <= 0
	InkTheme.apply_button_variant(reroll_btn, "gold")
	v.add_child(reroll_btn)
	reroll_btn.pressed.connect(func():
		AdMgr.show_rewarded("tower_reroll", func():
			dim.queue_free()
			_open_blessing_modal(guaranteed_rare, true)
		, func(msg: String): ttl.text = msg)
	)

	var choices: Array[Dictionary] = GameState.get_tower_blessing_choices(3, guaranteed_rare)
	for b in choices:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		InkTheme.apply_paper_panel(card, 14.0)
		row.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 10)
		card.add_child(cv)

		var rar := Label.new()
		rar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rar.add_theme_font_size_override("font_size", 14)
		rar.add_theme_color_override("font_color", InkTheme.CINNABAR if str(b.rarity) == "绝品" else InkTheme.JADE)
		rar.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		rar.text = "[%s] %s道韵" % [b.rarity, b.path]
		cv.add_child(rar)

		var nm := Label.new()
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.add_theme_font_size_override("font_size", 20)
		nm.add_theme_color_override("font_color", InkTheme.INK_DARK)
		nm.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		nm.text = str(b.name)
		cv.add_child(nm)

		var ds := Label.new()
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ds.add_theme_font_size_override("font_size", 15)
		ds.add_theme_color_override("font_color", InkTheme.INK_DARK)
		ds.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		ds.text = str(b.desc)
		cv.add_child(ds)

		var pick := Button.new()
		pick.text = "领受此赐福"
		pick.custom_minimum_size = Vector2(0, 44)
		InkTheme.apply_button_variant(pick, "gold" if str(b.rarity) == "绝品" else "primary")
		InkTheme.bind_button_juice(pick)
		pick.pressed.connect(func():
			GameState.apply_tower_blessing(str(b.id))
			AudioMgr.play_sfx("level_up", -5.0, 0.04)
			var cur_f: int = int(GameState.active_tower_run.get("floor", 1))
			GameState.active_tower_run["floor"] = cur_f + 1
			dim.queue_free()
			_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_refresh_view()
		)
		cv.add_child(pick)

func _open_tower_event_modal(event_id: String) -> void:
	var ev: Dictionary = GameState.TOWER_EVENTS[0]
	for e in GameState.TOWER_EVENTS:
		if e.id == event_id:
			ev = e
			break
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.06, 0.86)
	_modal_layer.add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(320, 170)
	panel.size = Vector2(640, 380)
	InkTheme.apply_ink_panel(panel, 18.0)
	dim.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	var ttl := Label.new()
	ttl.add_theme_font_size_override("font_size", 22)
	ttl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	ttl.text = str(ev.title)
	v.add_child(ttl)

	var story := Label.new()
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.size_flags_vertical = Control.SIZE_EXPAND_FILL
	story.text = str(ev.story)
	v.add_child(story)

	for ch in ev.choices:
		var cb := Button.new()
		cb.text = str(ch.label)
		cb.custom_minimum_size = Vector2(0, 46)
		InkTheme.apply_button_variant(cb, "gold")
		InkTheme.bind_button_juice(cb)
		cb.pressed.connect(func():
			var ctype := str(ch.type)
			dim.queue_free()
			_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			match ctype:
				"blessing_cost_heart":
					GameState.dao_heart = maxi(15, GameState.dao_heart - 6)
					_open_blessing_modal(true)
					return
				"stones_qi":
					GameState.active_tower_run["loot_stones"] = int(GameState.active_tower_run.get("loot_stones", 0)) + 120
					GameState.active_tower_run["loot_qi"] = int(GameState.active_tower_run.get("loot_qi", 0)) + 45
				"heal_heart":
					GameState.heal_wounded(999)
					GameState.dao_heart = mini(100, GameState.dao_heart + 10)
				"page_stones":
					GameState.active_tower_run["loot_pages"] = int(GameState.active_tower_run.get("loot_pages", 0)) + 1
					GameState.active_tower_run["loot_stones"] = int(GameState.active_tower_run.get("loot_stones", 0)) + 80
				"token_stones":
					GameState.active_tower_run["loot_tokens"] = int(GameState.active_tower_run.get("loot_tokens", 0)) + 1
					GameState.active_tower_run["loot_stones"] = int(GameState.active_tower_run.get("loot_stones", 0)) + 60
				"heart_qi":
					GameState.dao_heart = mini(100, GameState.dao_heart + 15)
					GameState.active_tower_run["loot_qi"] = int(GameState.active_tower_run.get("loot_qi", 0)) + 60
			_advance_floor_after_non_battle()
		)
		v.add_child(cb)

func _open_rest_modal() -> void:
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.06, 0.86)
	_modal_layer.add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(340, 190)
	panel.size = Vector2(600, 340)
	InkTheme.apply_ink_panel(panel, 18.0)
	dim.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	var ttl := Label.new()
	ttl.add_theme_font_size_override("font_size", 22)
	ttl.add_theme_color_override("font_color", InkTheme.JADE_LIGHT)
	ttl.text = "灵泉石室 调息养伤"
	v.add_child(ttl)

	for spec in [
		["灵泉洗伤：治愈全宗重伤弟子并稳固道心 +8", "heal"],
		["吐纳聚气：汲取古塔灵气，修为 +95 灵石 +60", "qi"],
		["静心参悟：直接获悟道残页 +1", "page"]
	]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(0, 48)
		InkTheme.apply_button_variant(b, "primary")
		InkTheme.bind_button_juice(b)
		b.pressed.connect(func():
			match spec[1]:
				"heal":
					GameState.heal_wounded(999)
					GameState.dao_heart = mini(100, GameState.dao_heart + 8)
				"qi":
					GameState.active_tower_run["loot_qi"] = int(GameState.active_tower_run.get("loot_qi", 0)) + 95
					GameState.active_tower_run["loot_stones"] = int(GameState.active_tower_run.get("loot_stones", 0)) + 60
				"page":
					GameState.active_tower_run["loot_pages"] = int(GameState.active_tower_run.get("loot_pages", 0)) + 1
			dim.queue_free()
			_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_advance_floor_after_non_battle()
		)
		v.add_child(b)

func _open_shop_modal() -> void:
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.06, 0.86)
	_modal_layer.add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(310, 165)
	panel.size = Vector2(660, 400)
	InkTheme.apply_ink_panel(panel, 18.0)
	dim.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	var ttl := Label.new()
	ttl.add_theme_font_size_override("font_size", InkTheme.fs(22))
	ttl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	ttl.text = "妖商秘阁 塔内交易（塔内暂存灵石 %d）" % int(GameState.active_tower_run.get("loot_stones", 0))
	v.add_child(ttl)

	var msg_lbl := Label.new()
	msg_lbl.add_theme_font_size_override("font_size", InkTheme.fs(14))
	msg_lbl.add_theme_color_override("font_color", InkTheme.PAPER)
	msg_lbl.text = "塔中散修只认本趟塔内暂存灵石，所购镇妖弱化符将在下场塔战立即生效"
	v.add_child(msg_lbl)

	for spec in [
		["天道赐福残卷（耗 120 塔内灵石，随机得一道赐福）", "blessing"],
		["镇妖弱化符（耗 80 塔内灵石，下场妖敌气血 -20%）", "debuff"],
		["回春生肌散（耗 70 塔内灵石，治愈重伤弟子并稳固道心）", "heal"]
	]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(0, 48)
		InkTheme.apply_button_variant(b, "gold")
		InkTheme.bind_button_juice(b)
		b.pressed.connect(func():
			var res := GameState.tower_shop_buy(spec[1])
			msg_lbl.text = res
			ttl.text = "妖商秘阁 塔内交易（塔内暂存灵石 %d）" % int(GameState.active_tower_run.get("loot_stones", 0))
			_refresh_view()
		)
		v.add_child(b)

	var leave_b := Button.new()
	leave_b.text = "离开秘阁，继续登塔"
	leave_b.custom_minimum_size = Vector2(0, 46)
	InkTheme.apply_button_variant(leave_b, "primary")
	InkTheme.bind_button_juice(leave_b)
	leave_b.pressed.connect(func():
		dim.queue_free()
		_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_advance_floor_after_non_battle()
	)
	v.add_child(leave_b)

func _show_summary_modal(victory: bool) -> void:
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.06, 0.90)
	_modal_layer.add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(360, 180)
	panel.size = Vector2(560, 360)
	InkTheme.apply_ink_panel(panel, 20.0)
	dim.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)

	var ttl := Label.new()
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.add_theme_font_size_override("font_size", 24)
	ttl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT if victory else InkTheme.PAPER)
	ttl.text = "镇妖古塔 通关凯旋" if victory else "镇妖古塔 携宝凯旋"
	v.add_child(ttl)

	var body := Label.new()
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("font_size", 16)
	body.text = "本趟征战至第 %d 层\n归返后结算本趟战利品。" % int(GameState.active_tower_run.get("floor", 1))
	v.add_child(body)

	if not victory and _returning_from_battle and not _battle_won and not bool(GameState.active_tower_run.get("ad_revived", false)) and GameState.get_ad_remaining("tower_revive") > 0:
		var revive_btn: Button = Button.new()
		revive_btn.text = "观仙影 满血续命再战本层 (%d/%d)" % [GameState.get_ad_remaining("tower_revive"), GameState.get_ad_limit("tower_revive")]
		InkTheme.apply_button_variant(revive_btn, "gold")
		v.add_child(revive_btn)
		revive_btn.pressed.connect(func():
			AdMgr.show_rewarded("tower_revive", func():
				GameState.active_tower_run["ad_revived"] = true
				GameState.heal_wounded(999)
				GameState.dao_heart = mini(100, GameState.dao_heart + 25)
				_returning_from_battle = false
				dim.queue_free()
				_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_refresh_view()
			, func(msg: String): body.text = msg)
		)

	var ok_b := Button.new()
	ok_b.text = "归返九州山门"
	ok_b.custom_minimum_size = Vector2(0, 48)
	InkTheme.apply_button_variant(ok_b, "gold")
	InkTheme.bind_button_juice(ok_b)
	ok_b.pressed.connect(func():
		GameState.finish_tower_run(victory)
		dim.queue_free()
		_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back_to_world.emit()
	)
	v.add_child(ok_b)

