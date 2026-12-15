extends Control
## 独立城池场景地图：城池实景底图 + 建筑地标交互 + 右侧常驻快捷导航

signal back_to_world

var _settlement: Dictionary = {}
var _modal_layer: Control
var _stones_lbl: Label
var _disciple_lbl: Label
var _heart_lbl: Label
var _qi_lbl: Label
var _city_desc_lbl: Label

func setup_city(settlement: Dictionary) -> void:
	_settlement = settlement

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if _settlement.is_empty() and GameState.settlements.size() > 0:
		_settlement = GameState.settlements[0]

	var sid := str(_settlement.get("id", "fuyun"))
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
			{"id": "bounty", "title": "斩妖悬赏阁", "sub": "接取并交付除魔悬赏", "icon": "talisman", "pos": Vector2(725, 360)}
		]
	return [
		{"id": "market", "title": "珍宝阁", "sub": "购置丹药与本命法宝", "icon": "jade_sword", "pos": Vector2(175, 315)},
		{"id": "sell_market", "title": "灵材行", "sub": "每日波动行情收购灵材", "icon": "herb", "pos": Vector2(465, 260)},
		{"id": "bounty", "title": "除魔悬赏榜", "sub": "接取并交付除魔悬赏", "icon": "talisman", "pos": Vector2(725, 365)}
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
		var discount := 1.0 - float(GameState.destiny.get("recruit_discount", 0.0))
		var hire_cost := int(35 * discount)
		match fac_id:
			"recruit":
				var b1 := Button.new()
				b1.text = "招收外门弟子 (+2名 %d灵石)" % (hire_cost * 2)
				b1.custom_minimum_size = Vector2(0, 48)
				InkTheme.bind_button_juice(b1)
				b1.pressed.connect(func():
					if GameState.spirit_stones >= hire_cost * 2:
						GameState.spirit_stones -= hire_cost * 2
						GameState.add_disciple("outer_disciple", 2)
						GameState.quests.recruit_10 = true
						msg.text = "成功招收 2 名外门弟子！"
					else:
						msg.text = "灵石不足！"
				)
				content.add_child(b1)
				var b2 := Button.new()
				var c := int(85 * discount)
				b2.text = "招收内门剑修 (+1名 %d灵石)" % c
				b2.custom_minimum_size = Vector2(0, 48)
				InkTheme.bind_button_juice(b2)
				b2.pressed.connect(func():
					if GameState.spirit_stones >= c:
						GameState.spirit_stones -= c
						GameState.add_disciple("inner_sword", 1)
						msg.text = "迎入 1 名内门剑修！"
					else:
						msg.text = "灵石不足！"
				)
				content.add_child(b2)
				var preach_lv := int(GameState.sect_halls.get("preach_hall", 1))
				for extra_u in [["inner_tank", "内门体修", 90], ["inner_talisman", "内门符修", 95]]:
					var eb := Button.new()
					var ec := int(float(extra_u[2]) * discount)
					eb.text = "特招%s (+1名 %d灵石 %s)" % [extra_u[1], ec, "可招募" if preach_lv >= 2 else "需传功堂2级"]
					eb.custom_minimum_size = Vector2(0, 46)
					eb.disabled = (preach_lv < 2 or GameState.spirit_stones < ec)
					InkTheme.bind_button_juice(eb)
					eb.pressed.connect(func():
						if GameState.spirit_stones >= ec:
							GameState.spirit_stones -= ec
							GameState.add_disciple(extra_u[0], 1)
							msg.text = "迎入 1 名%s！" % extra_u[1]
							rebuild_ref[0].call()
					)
					content.add_child(eb)
			"alchemy":
				var al_lv := int(GameState.sect_halls.get("alchemy_pavilion", 1))
				var head_al := Label.new()
				head_al.text = "炼丹阁 第 %d 重 (灵石消耗-%d%%) | 灵草×%d 妖狼利齿×%d 凝煞丹核×%d" % [
					al_lv, (al_lv - 1) * 15, _count_item("spirit_herb"), _count_item("wolf_fang"), _count_item("blood_core")
				]
				head_al.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
				content.add_child(head_al)
				for rec in GameState.ALCHEMY_RECIPES:
					var m_cnt := _count_item(str(rec.mat_id))
					var mat_name: String = GameState.ITEM_DEFS[rec.mat_id].name
					var req_lv := int(rec.get("req_lv", 1))
					var cost_st := GameState.get_alchemy_stone_cost(int(rec.get("stone_cost", 40)))
					var ab := Button.new()
					var lock_txt := "" if al_lv >= req_lv else " [需炼丹阁%d重]" % req_lv
					ab.text = "炼制%s (%s %s + %d灵石)%s" % [rec.name, mat_name, "%d/%d" % [m_cnt, int(rec.mat_cnt)], cost_st, lock_txt]
					ab.icon = PixelArtGen.get_icon_texture("pill")
					ab.custom_minimum_size = Vector2(0, 48)
					var can_craft := (al_lv >= req_lv and m_cnt >= int(rec.mat_cnt) and GameState.spirit_stones >= cost_st)
					ab.disabled = not can_craft
					InkTheme.apply_button_variant(ab, "primary" if can_craft else "default")
					InkTheme.bind_button_juice(ab)
					ab.pressed.connect(func():
						msg.text = GameState.craft_alchemy(str(rec.id))
						rebuild_ref[0].call()
					)
					content.add_child(ab)
			"halls":
				for hdef in GameState.SECT_HALL_DEFS:
					var hid := str(hdef.id)
					var lv := int(GameState.sect_halls.get(hid, 1))
					var hcost := GameState.get_hall_upgrade_cost(hid)
					var is_max := bool(hcost.get("maxed", false))
					var req_st := int(hcost.get("stones", 0))
					var mat_id := str(hcost.get("mat_id", "spirit_herb"))
					var mat_name: String = GameState.ITEM_DEFS.get(mat_id, {}).get("name", "灵材")
					var have_mat := _count_item(mat_id)
					var hrow := HBoxContainer.new()
					hrow.add_theme_constant_override("separation", 10)
					content.add_child(hrow)
					var hico := TextureRect.new()
					hico.custom_minimum_size = Vector2(32, 32)
					hico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					hico.texture = PixelArtGen.get_icon_texture(str(hdef.icon))
					hrow.add_child(hico)
					var hl := Label.new()
					hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					var cost_str := "已至巅峰" if is_max else "消耗 %d 灵石 与 %s×1（持有 %d）" % [req_st, mat_name, have_mat]
					hl.text = "%s (第 %d/%d 重)  %s\n%s" % [hdef.name, lv, int(hdef.max_lv), hdef.desc, cost_str]
					hrow.add_child(hl)
					var hb := Button.new()
					hb.text = "已至巅峰" if is_max else "扩建升级"
					hb.custom_minimum_size = Vector2(140, 44)
					hb.disabled = is_max or GameState.spirit_stones < req_st or have_mat < 1
					InkTheme.apply_button_variant(hb, "gold" if not is_max else "default")
					InkTheme.bind_button_juice(hb)
					hb.pressed.connect(func():
						msg.text = GameState.upgrade_sect_hall(hid)
						rebuild_ref[0].call()
					)
					hrow.add_child(hb)
			"spring":
				var w := GameState.get_total_wounded()
				var hl := Label.new()
				hl.text = "当前重伤弟子：%d 名   宗门道心：%d / 100" % [w, GameState.dao_heart]
				content.add_child(hl)
				var hb := Button.new()
				hb.text = "沐浴护山灵泉 (30灵石 治愈全部重伤弟子，道心 +10)"
				hb.custom_minimum_size = Vector2(0, 50)
				InkTheme.apply_button_variant(hb, "primary")
				InkTheme.bind_button_juice(hb)
				hb.pressed.connect(func():
					if GameState.spirit_stones >= 30:
						GameState.spirit_stones -= 30
						var cured := GameState.heal_wounded(999)
						GameState.dao_heart = mini(100, GameState.dao_heart + 10)
						GameState.state_changed.emit()
						msg.text = "灵泉沐浴完毕，治愈 %d 名伤员，道心 +10！" % cured
						rebuild_ref[0].call()
					else:
						msg.text = "灵石不足！"
				)
				content.add_child(hb)
			"vein":
				var claimed := bool(GameState.controlled_veins.get(_settlement.id, {}).get("claimed", false))
				var vb := Button.new()
				vb.custom_minimum_size = Vector2(0, 56)
				vb.text = "领取护脉聚灵产出（每日自动积累灵石与修为）" if claimed else "布设护脉符阵 (150灵石 需先清剿附近血煞门残党)"
				InkTheme.apply_button_variant(vb, "primary" if claimed else "gold")
				InkTheme.bind_button_juice(vb)
				vb.pressed.connect(func():
					msg.text = GameState.claim_vein(str(_settlement.id))
					rebuild_ref[0].call()
				)
				content.add_child(vb)
			"market":
				var grid := GridContainer.new()
				grid.columns = 2
				grid.add_theme_constant_override("h_separation", 10)
				grid.add_theme_constant_override("v_separation", 10)
				content.add_child(grid)
				for item_id in ["heal_pill", "calm_pill", "qi_pill", "jade_sword", "array_plate", "wind_robe", "spirit_pet", "fire_talisman"]:
					var item: Dictionary = GameState.ITEM_DEFS[item_id]
					var ib := Button.new()
					ib.text = "%s (%d灵石)" % [item.name, item.price]
					ib.icon = PixelArtGen.get_icon_texture(item.icon)
					ib.custom_minimum_size = Vector2(430, 46)
					InkTheme.bind_button_juice(ib)
					ib.pressed.connect(func():
						if GameState.spirit_stones >= item.price:
							GameState.spirit_stones -= item.price
							GameState.add_item(item_id, 1)
							msg.text = "已购入【%s】放入乾坤袋！" % item.name
						else:
							msg.text = "灵石不足！"
					)
					grid.add_child(ib)
			"sell_market":
				var mkt_hdr := Label.new()
				mkt_hdr.text = "今日坊市灵材收购行情（每日换日波动，紧俏高价可多卖灵石）："
				mkt_hdr.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
				content.add_child(mkt_hdr)
				for mid in ["spirit_herb", "wolf_fang", "blood_core"]:
					var cnt := _count_item(mid)
					var mdef: Dictionary = GameState.ITEM_DEFS[mid]
					var unit_p := GameState.get_market_sell_price(mid)
					var trend := GameState.get_market_trend_label(mid)
					var mrow := HBoxContainer.new()
					mrow.add_theme_constant_override("separation", 10)
					content.add_child(mrow)
					var m_ico := TextureRect.new()
					m_ico.custom_minimum_size = Vector2(28, 28)
					m_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					m_ico.texture = PixelArtGen.get_icon_texture(str(mdef.icon))
					mrow.add_child(m_ico)
					var ml := Label.new()
					ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					ml.text = "%s [%s] 单价 %d 灵石 (持有 %d)" % [mdef.name, trend, unit_p, cnt]
					mrow.add_child(ml)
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
					var brow := HBoxContainer.new()
					content.add_child(brow)
					var bl := Label.new()
					bl.text = "%s（赏金 %d灵石 声望+%d）" % [b.title, b.reward, b.rep]
					bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					brow.add_child(bl)
					var bb := Button.new()
					bb.custom_minimum_size = Vector2(150, 40)
					if b.done and b.accepted:
						bb.text = "交付领赏"
						InkTheme.apply_button_variant(bb, "gold")
						bb.pressed.connect(func():
							b.accepted = false
							var mult := 1.2 if GameState.destiny.id == "qingyun" else 1.0
							GameState.spirit_stones += int(float(b.reward) * mult)
							GameState.reputation += int(float(b.rep) * mult)
							msg.text = "悬赏交付！获赏金 %d 灵石！" % int(float(b.reward) * mult)
							rebuild_ref[0].call()
						)
					elif b.accepted:
						bb.text = "已接取 讨伐中"
						bb.disabled = true
					else:
						bb.text = "接取悬赏"
						InkTheme.apply_button_variant(bb, "primary")
						bb.pressed.connect(func(): b.accepted = true; msg.text = "已接下【%s】！" % b.title; rebuild_ref[0].call())
					brow.add_child(bb)

	rebuild_ref[0] = rebuild
	rebuild.call()
