extends Control
## 四大核心玉简弹窗：法宝(5大本命法位+祭炼温养) / 功法(破境台+四大道脉) / 宗门(名册+5层晋升树) / 仙途(目标+悬赏+传闻+纪事)

var _tab: String = "items"
var _sub_item_cat: String = "all" # all | artifact | pill | material
var _sect_tree_mode: bool = false

var _body: VBoxContainer
var _frame: PanelContainer
var _title_lbl: Label
var _nav_btns: Dictionary = {}
var _selected_spell: String = "sword_art"
var _selected_item: String = "iron_sword"
var _selected_slot: String = "weapon"
var _selected_unit: String = "outer_disciple"
var _feedback_lbl: Label

func open_tab(tab: String, _unused: Callable = Callable()) -> void:
	_tab = tab

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.05, 0.07, 0.88)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var frame := PanelContainer.new()
	_frame = frame
	frame.position = Vector2(56, 36)
	frame.size = Vector2(1168, 648)
	InkTheme.apply_ink_panel(frame, 18.0)
	add_child(frame)
	InkTheme.animate_modal_open(frame, dim)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	frame.add_child(root_v)

	# 顶部统一导航栏：标题 + 4大玉简一键切换 + 反馈提示 + 关闭
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	root_v.add_child(top)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	_title_lbl.custom_minimum_size = Vector2(210, 0)
	top.add_child(_title_lbl)

	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 6)
	top.add_child(nav_row)
	for spec in [["法宝", "items"], ["功法", "spells"], ["宗门", "sect"], ["仙途", "quests"]]:
		var nb := Button.new()
		nb.text = spec[0]
		nb.custom_minimum_size = Vector2(82, 36)
		InkTheme.bind_button_juice(nb)
		nb.pressed.connect(func(): _tab = spec[1]; _feedback_lbl.text = ""; _render())
		_nav_btns[spec[1]] = nb
		nav_row.add_child(nb)

	_feedback_lbl = Label.new()
	_feedback_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_feedback_lbl.add_theme_color_override("font_color", InkTheme.JADE_LIGHT)
	top.add_child(_feedback_lbl)

	var close_btn := Button.new()
	close_btn.text = "返回九州"
	close_btn.custom_minimum_size = Vector2(118, 36)
	InkTheme.apply_button_variant(close_btn, "gold")
	InkTheme.bind_button_juice(close_btn)
	close_btn.pressed.connect(func(): queue_free())
	top.add_child(close_btn)

	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	root_v.add_child(_body)

	_render()

func _render() -> void:
	for k in _nav_btns:
		InkTheme.apply_button_variant(_nav_btns[k], "gold" if k == _tab else "default")
	for c in _body.get_children():
		c.queue_free()
	match _tab:
		"items": _title_lbl.text = "本命法位与乾坤袋"; _render_items()
		"spells": _title_lbl.text = "破境台与道脉功法"; _render_spells()
		"sect": _title_lbl.text = "宗门谱系与晋升"; _render_sect()
		"quests": _title_lbl.text = "仙途录"; _render_quests()

func _make_equip_slot_btn(slot_key: String, short_name: String) -> Button:
	var iid: String = GameState.equipped.get(slot_key, "")
	var ref_lv: int = int(GameState.artifact_refine.get(slot_key, 0))
	var is_sel := (_selected_slot == slot_key)
	var b := Button.new()
	b.custom_minimum_size = Vector2(96, 96)
	InkTheme.apply_button_variant(b, "gold" if is_sel else ("primary" if iid != "" else "default"))
	InkTheme.bind_button_juice(b)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 3)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(vb)

	var ico := TextureRect.new()
	ico.custom_minimum_size = Vector2(48, 48)
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if iid != "" and GameState.ITEM_DEFS.has(iid):
		ico.texture = PixelArtGen.get_icon_texture(GameState.ITEM_DEFS[iid].icon)
	else:
		ico.modulate = Color(1, 1, 1, 0.22)
		ico.texture = PixelArtGen.get_icon_texture("array")
	vb.add_child(ico)

	var lbl := Label.new()
	var base_txt: String = short_name if iid == "" else str(GameState.ITEM_DEFS[iid].name).substr(0, 4)
	if iid == "":
		lbl.text = short_name + "\n空置"
	else:
		lbl.text = ("%s +%d" % [base_txt, ref_lv]) if ref_lv > 0 else base_txt
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT if is_sel else (InkTheme.PAPER if iid != "" else InkTheme.PAPER_DIM))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(lbl)

	b.pressed.connect(func():
		_selected_slot = slot_key
		if iid != "":
			_selected_item = iid
		_render()
	)
	return b

func _render_items() -> void:
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	_body.add_child(cols)

	# 左栏：掌门境界战力 + 选中法宝详情 + 祭炼温养 / 卸下 / 服用
	var left := PanelContainer.new()
	left.custom_minimum_size = Vector2(280, 0)
	cols.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	left.add_child(lv)

	var l_stats := GameState.get_leader_combat_stats()
	var realm := GameState.get_realm_info()
	var slot_titles := {
		"weapon": "本命飞剑", "array": "护道阵盘", "robe": "仙衣道袍", "pet": "护法灵兽", "talisman": "镇魂符宝"
	}
	var stat_lbl := Label.new()
	stat_lbl.text = "掌门：%s (%s)\n气血 %d  攻击 %d  防御 %d\n灵石余额：%d" % [
		GameState.player_name, realm.name, l_stats.hp, l_stats.atk, l_stats.def, GameState.spirit_stones
	]
	stat_lbl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	lv.add_child(stat_lbl)

	var det_box := PanelContainer.new()
	det_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	InkTheme.apply_paper_panel(det_box, 10.0)
	lv.add_child(det_box)

	var det := Label.new()
	det.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	det.add_theme_color_override("font_color", InkTheme.INK_DARK)
	det.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	var slot_iid: String = GameState.equipped.get(_selected_slot, "") if _selected_slot != "" else ""
	if _selected_slot != "" and slot_iid == "":
		det.text = "【%s】\n当前法位虚位以待。\n\n请从右侧乾坤袋点击法宝查看详情并祭炼入体。" % slot_titles.get(_selected_slot, "")
	else:
		var show_id := slot_iid if (_selected_slot != "" and slot_iid != "") else _selected_item
		var d: Dictionary = GameState.ITEM_DEFS.get(show_id, GameState.ITEM_DEFS["iron_sword"])
		var ref_lv: int = int(GameState.artifact_refine.get(_selected_slot, 0)) if (_selected_slot != "" and slot_iid != "") else 0
		var ref_str := (" +%d重" % ref_lv) if ref_lv > 0 else ""
		var cmp_str := ""
		if d.slot not in ["consumable", "material"] and _selected_slot == "":
			var cur_id: String = GameState.equipped.get(d.slot, "")
			var cur_d: Dictionary = GameState.ITEM_DEFS.get(cur_id, {"atk": 0, "def": 0, "hp": 0, "name": "空槽"})
			if cur_id != d.id:
				cmp_str = "\n对比(%s)：攻%+d 防%+d 血%+d" % [
					cur_d.name, int(d.atk) - int(cur_d.atk), int(d.def) - int(cur_d.def), int(d.hp) - int(cur_d.hp)
				]
		var mult := 1.0 + float(ref_lv) * 0.25
		det.text = "【%s%s】(%s)\n攻 +%d  防 +%d  血 +%d%s\n\n%s" % [
			d.name, ref_str, d.get("rarity", "法宝"),
			int(round(float(d.atk) * mult)), int(round(float(d.def) * mult)), int(round(float(d.hp) * mult)),
			cmp_str, d.desc
		]
	det_box.add_child(det)

	if _selected_slot != "" and slot_iid != "":
		var cur_ref: int = int(GameState.artifact_refine.get(_selected_slot, 0))
		var ref_btn := Button.new()
		if cur_ref >= 5:
			ref_btn.text = "祭炼已圆满 (+5重)"
			ref_btn.disabled = true
			InkTheme.apply_button_variant(ref_btn, "default")
		else:
			var sc := 60 + cur_ref * 55
			var mat_id := "wolf_fang" if cur_ref < 2 else "blood_core"
			var mat_name: String = GameState.ITEM_DEFS[mat_id].name
			var have_mat := 0
			for en in GameState.inventory:
				if en.item_id == mat_id:
					have_mat = int(en.count)
					break
			var can_ref := (GameState.spirit_stones >= sc and have_mat >= 1)
			ref_btn.text = "祭炼 +%d→+%d重 (%d灵石 %s %d/1)" % [cur_ref, cur_ref + 1, sc, mat_name.substr(0, 2), have_mat]
			ref_btn.disabled = not can_ref
			InkTheme.apply_button_variant(ref_btn, "gold" if can_ref else "default")
		ref_btn.custom_minimum_size = Vector2(0, 40)
		InkTheme.bind_button_juice(ref_btn)
		ref_btn.pressed.connect(func():
			_feedback_lbl.text = GameState.refine_equipped_slot(_selected_slot)
			_render()
		)
		lv.add_child(ref_btn)

		var un_btn := Button.new()
		un_btn.text = "卸下【%s】" % GameState.ITEM_DEFS[slot_iid].name
		un_btn.custom_minimum_size = Vector2(0, 38)
		InkTheme.apply_button_variant(un_btn, "danger")
		InkTheme.bind_button_juice(un_btn)
		un_btn.pressed.connect(func():
			_feedback_lbl.text = GameState.unequip_slot(_selected_slot)
			_render()
		)
		lv.add_child(un_btn)
	elif _selected_slot == "" and GameState.ITEM_DEFS.has(_selected_item):
		var sel_d: Dictionary = GameState.ITEM_DEFS[_selected_item]
		var has_in_bag := false
		for en in GameState.inventory:
			if en.item_id == _selected_item and int(en.count) > 0:
				has_in_bag = true
				break
		if has_in_bag and sel_d.slot != "material":
			var eq_btn := Button.new()
			eq_btn.text = ("服用【%s】" if sel_d.slot == "consumable" else "祭炼装备【%s】") % sel_d.name
			eq_btn.custom_minimum_size = Vector2(0, 42)
			InkTheme.apply_button_variant(eq_btn, "gold")
			InkTheme.bind_button_juice(eq_btn)
			eq_btn.pressed.connect(func():
				_selected_slot = "" if sel_d.slot == "consumable" else sel_d.slot
				_feedback_lbl.text = GameState.equip_or_use(_selected_item)
				_render()
			)
			lv.add_child(eq_btn)

	# 中栏：人物居中 + 左右各2法位对称 + 正下方第5本命符位
	var mid := PanelContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(mid)
	var mid_v := VBoxContainer.new()
	mid_v.alignment = BoxContainer.ALIGNMENT_CENTER
	mid_v.add_theme_constant_override("separation", 18)
	mid.add_child(mid_v)

	var mh := HBoxContainer.new()
	mh.alignment = BoxContainer.ALIGNMENT_CENTER
	mh.add_theme_constant_override("separation", 28)
	mid_v.add_child(mh)

	var left_slots := VBoxContainer.new()
	left_slots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left_slots.add_theme_constant_override("separation", 24)
	mh.add_child(left_slots)
	for slot in [["weapon", "本命飞剑"], ["array", "护道阵盘"]]:
		left_slots.add_child(_make_equip_slot_btn(slot[0], slot[1]))

	var center_char := VBoxContainer.new()
	center_char.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	center_char.alignment = BoxContainer.ALIGNMENT_CENTER
	center_char.add_theme_constant_override("separation", 8)
	mh.add_child(center_char)
	var ptex := TextureRect.new()
	ptex.custom_minimum_size = Vector2(168, 168)
	ptex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ptex.texture = PixelArtGen.get_cultivator_texture("leader")
	center_char.add_child(ptex)
	var p_lbl := Label.new()
	p_lbl.text = "%s\n%s" % [GameState.player_name, GameState.player_title]
	p_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_lbl.add_theme_font_size_override("font_size", 14)
	p_lbl.add_theme_color_override("font_color", InkTheme.GOLD)
	center_char.add_child(p_lbl)

	var right_slots := VBoxContainer.new()
	right_slots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right_slots.add_theme_constant_override("separation", 24)
	mh.add_child(right_slots)
	for slot in [["robe", "仙衣道袍"], ["pet", "护法灵兽"]]:
		right_slots.add_child(_make_equip_slot_btn(slot[0], slot[1]))

	var bot_center := CenterContainer.new()
	bot_center.add_child(_make_equip_slot_btn("talisman", "镇魂符宝"))
	mid_v.add_child(bot_center)

	# 右栏：无负重乾坤袋，以图标为主的 3 列紧凑网格
	var right := PanelContainer.new()
	right.custom_minimum_size = Vector2(348, 0)
	cols.add_child(right)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right.add_child(rv)

	var cat_row := HBoxContainer.new()
	cat_row.add_theme_constant_override("separation", 6)
	rv.add_child(cat_row)
	for cspec in [["全部", "all"], ["法宝", "artifact"], ["丹药", "pill"], ["灵材", "material"]]:
		var cb := Button.new()
		cb.text = cspec[0]
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		InkTheme.apply_button_variant(cb, "gold" if _sub_item_cat == cspec[1] else "default")
		InkTheme.bind_button_juice(cb)
		cb.pressed.connect(func(): _sub_item_cat = cspec[1]; _render())
		cat_row.add_child(cb)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(sc)
	var bag_grid := GridContainer.new()
	bag_grid.columns = 3
	bag_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_grid.add_theme_constant_override("h_separation", 8)
	bag_grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(bag_grid)

	for en in GameState.inventory:
		var iid: String = en.item_id
		if not GameState.ITEM_DEFS.has(iid):
			continue
		var d: Dictionary = GameState.ITEM_DEFS[iid]
		if _sub_item_cat != "all" and d.cat != _sub_item_cat:
			continue
		var is_bag_sel: bool = (_selected_slot == "" and _selected_item == iid)
		var ib := Button.new()
		ib.custom_minimum_size = Vector2(96, 86)
		InkTheme.apply_button_variant(ib, "gold" if is_bag_sel else "default")
		InkTheme.bind_button_juice(ib)

		var iv := VBoxContainer.new()
		iv.set_anchors_preset(Control.PRESET_FULL_RECT)
		iv.alignment = BoxContainer.ALIGNMENT_CENTER
		iv.add_theme_constant_override("separation", 2)
		iv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ib.add_child(iv)

		var i_tex := TextureRect.new()
		i_tex.custom_minimum_size = Vector2(40, 40)
		i_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		i_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		i_tex.texture = PixelArtGen.get_icon_texture(d.icon)
		iv.add_child(i_tex)

		var i_lbl := Label.new()
		var short_nm: String = str(d.name).replace("养脉", "").replace("宁神", "").replace("破境", "")
		i_lbl.text = "%s×%d" % [short_nm.substr(0, 5), int(en.count)]
		i_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		i_lbl.add_theme_font_size_override("font_size", 11)
		i_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		iv.add_child(i_lbl)

		ib.pressed.connect(func():
			_selected_slot = ""
			_selected_item = iid
			_render()
		)
		bag_grid.add_child(ib)

func _render_spells() -> void:
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	_body.add_child(cols)

	# 左栏：掌门破境台（境界、五行灵根、修为灵气进度、一键破境）
	var left := PanelContainer.new()
	left.custom_minimum_size = Vector2(320, 0)
	InkTheme.apply_paper_panel(left, 14.0)
	cols.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	left.add_child(lv)

	var realm := GameState.get_realm_info()
	var dh := GameState.get_dao_heart_buff()

	var lotus_row := HBoxContainer.new()
	lotus_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lotus_row.add_theme_constant_override("separation", 10)
	lv.add_child(lotus_row)
	var l_ico := TextureRect.new()
	l_ico.custom_minimum_size = Vector2(56, 56)
	l_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	l_ico.texture = PixelArtGen.get_icon_texture("lotus")
	lotus_row.add_child(l_ico)
	var r_lbl := Label.new()
	r_lbl.text = "%s\n%s" % [realm.name, GameState.spirit_root.name]
	r_lbl.add_theme_font_size_override("font_size", 18)
	r_lbl.add_theme_color_override("font_color", InkTheme.CINNABAR)
	r_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	lotus_row.add_child(r_lbl)

	var qi_bar := ProgressBar.new()
	qi_bar.custom_minimum_size = Vector2(0, 20)
	qi_bar.max_value = float(realm.req_qi)
	qi_bar.value = minf(float(GameState.cultivation_qi), float(realm.req_qi))
	qi_bar.show_percentage = false
	InkTheme.style_progress(qi_bar, InkTheme.JADE)
	lv.add_child(qi_bar)

	var next_r: Dictionary = GameState.REALMS[mini(GameState.realm_idx + 1, GameState.REALMS.size() - 1)]
	var is_max_r := (GameState.realm_idx >= GameState.REALMS.size() - 1)
	var next_gain_str := "已至绝巅" if is_max_r else "破境至%s：气血+%d 攻击+%d 防御+%d 悟道点+2" % [
		next_r.name, int(next_r.hp) - int(realm.hp), int(next_r.atk) - int(realm.atk), int(next_r.def) - int(realm.def)
	]

	var info_lbl := Label.new()
	info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_lbl.add_theme_font_size_override("font_size", 14)
	info_lbl.add_theme_color_override("font_color", InkTheme.INK_DARK)
	info_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	info_lbl.text = (
		"修为：%d / %d\n"
		+ "宗门道心：%d (%s)\n"
		+ "剩余悟道点：%d 点\n\n"
		+ "【灵根天赋】\n%s\n\n"
		+ "【破境条件】\n%s"
	) % [
		GameState.cultivation_qi, int(realm.req_qi),
		GameState.dao_heart, dh.label, GameState.skill_points, GameState.spirit_root.desc, next_gain_str
	]
	lv.add_child(info_lbl)

	var is_trib := GameState.is_major_breakthrough()
	var brk_btn := Button.new()
	if is_max_r:
		brk_btn.text = "已臻化神绝巅"
	elif GameState.can_breakthrough():
		brk_btn.text = ("引动天劫破境至%s" if is_trib else "破境至%s") % next_r.name
	else:
		brk_btn.text = "破境至%s (%d/%d)" % [next_r.name, GameState.cultivation_qi, int(realm.req_qi)]
	brk_btn.custom_minimum_size = Vector2(0, 46)
	brk_btn.disabled = not GameState.can_breakthrough()
	InkTheme.apply_button_variant(brk_btn, ("danger" if is_trib else "gold") if GameState.can_breakthrough() else "default")
	InkTheme.bind_button_juice(brk_btn)
	brk_btn.pressed.connect(func():
		if is_trib:
			_open_tribulation_modal()
		else:
			_feedback_lbl.text = GameState.attempt_breakthrough()
			AudioMgr.play_sfx("level_up", -5.0, 0.04)
			_render()
	)
	lv.add_child(brk_btn)

	# 右栏：四大道脉 8 门核心功法
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	cols.add_child(right)

	var paths_panel := PanelContainer.new()
	paths_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(paths_panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	paths_panel.add_child(pv)

	for path_name in ["剑道", "体道", "符道", "阵道"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		pv.add_child(row)
		var p_tag := Label.new()
		p_tag.text = path_name
		p_tag.custom_minimum_size = Vector2(54, 0)
		p_tag.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
		row.add_child(p_tag)

		for s in GameState.SPELL_DEFS:
			if s.path != path_name:
				continue
			var lv_cur: int = int(GameState.spell_levels.get(s.id, 0))
			var b := Button.new()
			b.text = "%s (%d/%d重)" % [s.name, lv_cur, s.max_lv]
			b.icon = PixelArtGen.get_icon_texture(s.icon)
			b.custom_minimum_size = Vector2(0, 52)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			InkTheme.apply_button_variant(b, "gold" if _selected_spell == s.id else ("primary" if lv_cur > 0 else "default"))
			InkTheme.bind_button_juice(b)
			b.pressed.connect(func(): _selected_spell = s.id; _render())
			row.add_child(b)

	var det_p := PanelContainer.new()
	det_p.custom_minimum_size = Vector2(0, 128)
	right.add_child(det_p)
	var dhbox := HBoxContainer.new()
	dhbox.add_theme_constant_override("separation", 12)
	det_p.add_child(dhbox)

	var s_def := GameState.SPELL_DEFS[0]
	for s in GameState.SPELL_DEFS:
		if s.id == _selected_spell:
			s_def = s
			break
	var cur_slv: int = int(GameState.spell_levels.get(s_def.id, 0))
	var s_lbl := Label.new()
	s_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s_lbl.text = "【%s %s】第 %d / %d 重\n\n%s" % [s_def.path, s_def.name, cur_slv, s_def.max_lv, s_def.desc]
	dhbox.add_child(s_lbl)

	var up_btn := Button.new()
	up_btn.text = "消耗1悟道点参悟"
	up_btn.custom_minimum_size = Vector2(180, 48)
	up_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	up_btn.disabled = GameState.skill_points <= 0 or cur_slv >= s_def.max_lv
	InkTheme.apply_button_variant(up_btn, "gold")
	InkTheme.bind_button_juice(up_btn)
	up_btn.pressed.connect(func():
		if GameState.upgrade_spell(s_def.id):
			_feedback_lbl.text = "参悟【%s】成功！" % s_def.name
			_render()
	)
	dhbox.add_child(up_btn)

func _open_tribulation_modal() -> void:
	if _frame != null:
		_frame.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.06, 0.90)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(310, 140)
	panel.size = Vector2(660, 440)
	InkTheme.apply_ink_panel(panel, 20.0)
	dim.add_child(panel)
	InkTheme.animate_modal_open(panel, dim)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	var realm := GameState.get_realm_info()
	var next_r: Dictionary = GameState.REALMS[mini(GameState.realm_idx + 1, GameState.REALMS.size() - 1)]
	var title := Label.new()
	title.text = "九霄天劫渡劫：%s → %s" % [realm.name, next_r.name]
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	v.add_child(title)

	var pill_cnt := 0
	for en in GameState.inventory:
		if en.item_id == "trib_pill":
			pill_cnt = int(en.count)
			break

	var use_pill := [pill_cnt > 0]
	var info_card := PanelContainer.new()
	info_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	InkTheme.apply_paper_panel(info_card, 14.0)
	v.add_child(info_card)

	var ih := HBoxContainer.new()
	ih.add_theme_constant_override("separation", 16)
	info_card.add_child(ih)

	var t_ico := TextureRect.new()
	t_ico.custom_minimum_size = Vector2(88, 88)
	t_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t_ico.texture = PixelArtGen.get_icon_texture("tribulation")
	ih.add_child(t_ico)

	var detail_lbl := Label.new()
	detail_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_lbl.add_theme_font_size_override("font_size", 15)
	detail_lbl.add_theme_color_override("font_color", InkTheme.INK_DARK)
	detail_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	ih.add_child(detail_lbl)

	var pill_btn := Button.new()
	pill_btn.custom_minimum_size = Vector2(0, 40)
	pill_btn.disabled = (pill_cnt <= 0)
	InkTheme.bind_button_juice(pill_btn)
	v.add_child(pill_btn)

	var refresh_trib := func() -> void:
		var rate := GameState.get_tribulation_rate(bool(use_pill[0]))
		var arr_lv := int(GameState.sect_halls.get("spirit_array", 1))
		var arr_b := (arr_lv - 1) * 5
		var pill_b := 20 if bool(use_pill[0]) else 0
		var dh_b := 8 if GameState.dao_heart >= 80 else (0 if GameState.dao_heart >= 40 else -10)
		var ref_sum := 0
		for rk in GameState.artifact_refine:
			ref_sum += int(GameState.artifact_refine[rk])
		var ref_b := mini(12, ref_sum * 2)
		var lose_qi := GameState.cultivation_qi - int(float(GameState.cultivation_qi) * 0.55)
		var rem_qi := GameState.cultivation_qi - lose_qi
		detail_lbl.text = (
			"当前渡劫成功率：%d%%\n"
			+ "算式：基础 62%% + 聚灵阵 +%d%% + 护脉丹 +%d%% + 保底 +%d%% + 道心法宝 %+d%%\n"
			+ "若渡劫成功：踏入【%s】，悟道点 +3，劫火保底清零。\n"
			+ "若渡劫失利：损折当前修为 %d 点（余 %d 点），道心 -8，下次保底 +20%%。"
		) % [rate, arr_b, pill_b, GameState.tribulation_pity, dh_b + ref_b, next_r.name, lose_qi, rem_qi]
		if pill_cnt <= 0:
			pill_btn.text = "天劫护脉丹：无（可于山门炼丹阁第2重炼制）"
			InkTheme.apply_button_variant(pill_btn, "default")
		elif bool(use_pill[0]):
			pill_btn.text = "▶ 引劫时消耗天劫护脉丹×1 (+20%%成功率，持有 %d)" % pill_cnt
			InkTheme.apply_button_variant(pill_btn, "primary")
		else:
			pill_btn.text = "点击启用天劫护脉丹 (+20%%成功率，持有 %d)" % pill_cnt
			InkTheme.apply_button_variant(pill_btn, "default")

	pill_btn.pressed.connect(func():
		use_pill[0] = not bool(use_pill[0])
		refresh_trib.call()
	)
	refresh_trib.call()

	var bot := HBoxContainer.new()
	bot.alignment = BoxContainer.ALIGNMENT_END
	bot.add_theme_constant_override("separation", 12)
	v.add_child(bot)

	var cancel_b := Button.new()
	cancel_b.text = "暂缓渡劫"
	cancel_b.custom_minimum_size = Vector2(130, 44)
	InkTheme.bind_button_juice(cancel_b)
	cancel_b.pressed.connect(func():
		if _frame != null:
			_frame.visible = true
		dim.queue_free()
	)
	bot.add_child(cancel_b)

	var go_b := Button.new()
	go_b.text = "引动九霄天雷"
	go_b.custom_minimum_size = Vector2(180, 44)
	InkTheme.apply_button_variant(go_b, "danger")
	InkTheme.bind_button_juice(go_b)
	go_b.pressed.connect(func():
		AudioMgr.play_sfx("tribulation_thunder", -3.0, 0.03)
		var res := GameState.attempt_tribulation(bool(use_pill[0]))
		if bool(res.ok):
			AudioMgr.play_sfx("level_up", -4.0, 0.02)
		_feedback_lbl.text = str(res.msg)
		if _frame != null:
			_frame.visible = true
		dim.queue_free()
		_render()
	)
	bot.add_child(go_b)

func _render_sect() -> void:
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	_body.add_child(mode_row)
	for mspec in [["宗门弟子名册", false], ["五阶晋升星图", true]]:
		var mb := Button.new()
		mb.text = mspec[0]
		mb.custom_minimum_size = Vector2(180, 38)
		InkTheme.apply_button_variant(mb, "gold" if _sect_tree_mode == mspec[1] else "default")
		InkTheme.bind_button_juice(mb)
		mb.pressed.connect(func(): _sect_tree_mode = mspec[1]; _render())
		mode_row.add_child(mb)

	var rank_p := GameState.get_sect_rank_progress()
	var stat_tag := Label.new()
	stat_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stat_tag.text = "全宗战力 %d  |  当前位阶：%s（距%s %d/%d）" % [
		GameState.estimate_player_power(), rank_p.cur, rank_p.next, rank_p.rep, rank_p.req
	]
	stat_tag.add_theme_color_override("font_color", InkTheme.JADE_LIGHT)
	mode_row.add_child(stat_tag)

	if _sect_tree_mode:
		_render_sect_tree()
		return

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	_body.add_child(cols)

	var left := PanelContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left.add_child(lv)

	var l_row := Button.new()
	l_row.text = "掌门 %s  【%s】" % [GameState.player_name, GameState.get_realm_info().name]
	l_row.icon = PixelArtGen.get_cultivator_texture("leader")
	l_row.custom_minimum_size = Vector2(0, 52)
	InkTheme.apply_button_variant(l_row, "gold")
	lv.add_child(l_row)

	for sq in GameState.squads:
		var d: Dictionary = GameState.UNIT_DEFS[sq.unit_id]
		var w := int(sq.get("wounded", 0))
		var sb := Button.new()
		sb.text = "%s  可战%d  伤%d  历练%d" % [d.name, int(sq.count), w, int(sq.xp)]
		sb.icon = PixelArtGen.get_cultivator_texture(sq.unit_id)
		sb.custom_minimum_size = Vector2(0, 48)
		InkTheme.apply_button_variant(sb, "primary" if _selected_unit == sq.unit_id else "default")
		InkTheme.bind_button_juice(sb)
		sb.pressed.connect(func(): _selected_unit = sq.unit_id; _render())
		lv.add_child(sb)

	var right := PanelContainer.new()
	right.custom_minimum_size = Vector2(400, 0)
	InkTheme.apply_paper_panel(right, 14.0)
	cols.add_child(right)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	right.add_child(rv)

	var udef: Dictionary = GameState.UNIT_DEFS.get(_selected_unit, GameState.UNIT_DEFS["outer_disciple"])
	var det := Label.new()
	det.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	det.add_theme_color_override("font_color", InkTheme.INK_DARK)
	det.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	det.text = "【%s】第 %d 阶\n气血 %d  攻击 %d  防御 %d  射程 %d\n\n%s" % [
		udef.name, int(udef.tier), int(udef.hp), int(udef.atk), int(udef.def), int(udef.range), udef.get("desc", "")
	]
	rv.add_child(det)

	var next_ids: Array = udef.get("next", [])
	if next_ids.size() > 0:
		var pt := Label.new()
		pt.text = "晋升需历练 %d 点、灵石 %d 枚：" % [int(udef.promo_xp), int(udef.promo_cost)]
		pt.add_theme_color_override("font_color", InkTheme.CINNABAR)
		pt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		rv.add_child(pt)
		for nid in next_ids:
			var ndef: Dictionary = GameState.UNIT_DEFS[nid]
			var pb := Button.new()
			pb.text = "晋升为【%s】" % ndef.name
			pb.icon = PixelArtGen.get_cultivator_texture(nid)
			pb.custom_minimum_size = Vector2(0, 44)
			InkTheme.apply_button_variant(pb, "primary")
			InkTheme.bind_button_juice(pb)
			pb.pressed.connect(func():
				_feedback_lbl.text = GameState.promote_disciple(_selected_unit, nid)
				_render()
			)
			rv.add_child(pb)

func _render_sect_tree() -> void:
	var tree_box := PanelContainer.new()
	tree_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(tree_box)

	var canvas := Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	tree_box.add_child(canvas)

	var nodes_pos := {
		"outer_disciple": Vector2(465, 420),
		"inner_sword": Vector2(180, 320),
		"inner_tank": Vector2(465, 320),
		"inner_talisman": Vector2(750, 320),
		"outer_elder": Vector2(280, 215),
		"inner_elder": Vector2(650, 215),
		"guardian_elder": Vector2(465, 118),
		"ancestor": Vector2(465, 22)
	}
	var node_btns := {}
	for uid in nodes_pos:
		var def: Dictionary = GameState.UNIT_DEFS[uid]
		var cnt: int = GameState.get_squad_count(uid)
		var b := Button.new()
		b.position = nodes_pos[uid]
		b.size = Vector2(190, 56)
		b.text = "%s (%d人)" % [def.name, cnt]
		b.icon = PixelArtGen.get_cultivator_texture(uid)
		InkTheme.apply_button_variant(b, "gold" if _selected_unit == uid else ("primary" if cnt > 0 else "default"))
		InkTheme.bind_button_juice(b)
		b.pressed.connect(func(): _selected_unit = uid; _sect_tree_mode = false; _render())
		canvas.add_child(b)
		node_btns[uid] = b

	var line_layer := Control.new()
	line_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	line_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(line_layer)
	line_layer.move_to_front()
	line_layer.draw.connect(func():
		for from_id in nodes_pos:
			var from_def: Dictionary = GameState.UNIT_DEFS[from_id]
			var p1: Vector2 = nodes_pos[from_id] + Vector2(95, 0)
			for to_id in from_def.get("next", []):
				if not nodes_pos.has(to_id):
					continue
				var p2: Vector2 = nodes_pos[to_id] + Vector2(95, 56)
				if from_id == "inner_elder" and to_id == "ancestor":
					var p_mid1 := Vector2(nodes_pos["inner_elder"].x + 190, nodes_pos["inner_elder"].y + 28)
					var p_mid2 := Vector2(nodes_pos["inner_elder"].x + 225, nodes_pos["inner_elder"].y + 28)
					var p_mid3 := Vector2(nodes_pos["inner_elder"].x + 225, nodes_pos["ancestor"].y + 28)
					var p_end := Vector2(nodes_pos["ancestor"].x + 190, nodes_pos["ancestor"].y + 28)
					line_layer.draw_polyline(PackedVector2Array([p_mid1, p_mid2, p_mid3, p_end]), InkTheme.GOLD, 2.2)
				else:
					line_layer.draw_line(p1, p2, InkTheme.GOLD, 2.2)
	)
	get_tree().create_timer(0.26).timeout.connect(func():
		if is_instance_valid(line_layer):
			line_layer.queue_redraw()
	)

func _render_quests() -> void:
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	_body.add_child(cols)

	# 左栏：仙途目标 + 除魔悬赏
	var left := PanelContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left.add_child(lv)

	var qt := Label.new()
	qt.text = "宗门仙途目标"
	qt.add_theme_font_size_override("font_size", 18)
	qt.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	lv.add_child(qt)

	for spec in [
		["招收弟子壮大浮云山门", GameState.quests.recruit_10],
		["于山门炼丹房炼制一颗灵丹", GameState.quests.craft_pill],
		["破阵斩妖取得首场斗法胜利", GameState.quests.first_win],
		["掌门引气突破一重修仙境界", GameState.quests.breakthrough],
		["接取并完成一桩除魔悬赏", GameState.quests.finish_bounty]
	]:
		var ql := Label.new()
		ql.text = ("%s %s" % ["[已成]" if spec[1] else "[待行]", spec[0]])
		ql.add_theme_color_override("font_color", InkTheme.JADE_LIGHT if spec[1] else InkTheme.PAPER)
		lv.add_child(ql)

	var bt := Label.new()
	bt.text = "\n除魔悬赏追踪"
	bt.add_theme_font_size_override("font_size", 18)
	bt.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	lv.add_child(bt)

	for b in GameState.bounties:
		var st := "可领赏" if (b.done and b.accepted) else ("讨伐中" if b.accepted else "未接取")
		var bl := Label.new()
		bl.text = "[%s] %s (%d灵石 声望+%d)" % [st, b.title, b.reward, b.rep]
		bl.add_theme_color_override("font_color", InkTheme.GOLD if b.done else InkTheme.PAPER_DIM)
		lv.add_child(bl)

	# 右栏：九州传闻 + 修行纪事
	var right := PanelContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	InkTheme.apply_paper_panel(right, 14.0)
	cols.add_child(right)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right.add_child(rv)

	var rt := Label.new()
	rt.text = "九州传闻与修行纪事"
	rt.add_theme_font_size_override("font_size", 18)
	rt.add_theme_color_override("font_color", InkTheme.CINNABAR)
	rt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	rv.add_child(rt)

	var txt := Label.new()
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	txt.add_theme_color_override("font_color", InkTheme.INK_DARK)
	txt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	var out_lines := ["【九州传闻】"]
	for r in GameState.rumors:
		out_lines.append("• " + r)
	out_lines.append("\n【修行纪事】")
	for c in GameState.chronicle:
		out_lines.append(c)
	txt.text = "\n".join(out_lines)
	rv.add_child(txt)
