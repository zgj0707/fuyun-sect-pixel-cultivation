extends Control
## 四大核心玉简弹窗：法宝(5大本命法位+祭炼温养) / 功法(破境台+四大道脉) / 宗门(名册+5层晋升树) / 红颜 / 仙途

const StoryDialogScript = preload("res://scripts/ui/story_dialog.gd")

var _tab: String = "items"
var _sub_item_cat: String = "all" # all | artifact | pill | material
var _sect_sub_mode: String = "lineage" # lineage | squads | tree

var _body: VBoxContainer
var _frame: PanelContainer
var _title_lbl: Label
var _nav_btns: Dictionary = {}
var _selected_spell: String = "sword_art"
var _selected_item: String = "iron_sword"
var _selected_slot: String = "weapon"
var _selected_unit: String = "outer_disciple"
var _selected_beauty: String = "su_qingli"
var _selected_lineage_id: String = ""
var _selected_master_id: String = "leader"
var _recruit_candidates: Array[Dictionary] = []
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
	for spec in [["法宝", "items"], ["功法", "spells"], ["宗门", "sect"], ["红颜", "beauty"], ["仙途", "quests"]]:
		var nb := Button.new()
		nb.text = spec[0]
		nb.custom_minimum_size = Vector2(74, 36)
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
		"spells": _title_lbl.text = "破境台与道脉悟道"; _render_spells()
		"sect": _title_lbl.text = "宗门传承与谱系"; _render_sect()
		"beauty": _title_lbl.text = "红颜阁与双修仙缘"; _render_beauty()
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
	left.custom_minimum_size = Vector2(268, 0)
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

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	cols.add_child(right)

	# 上方：4 大道脉 × 3 阶梯共 12 节点悟道盘
	var grid_p := PanelContainer.new()
	grid_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(grid_p)
	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 6)
	grid_p.add_child(gv)

	var path_cols := HBoxContainer.new()
	path_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	path_cols.add_theme_constant_override("separation", 8)
	gv.add_child(path_cols)

	for path_name in ["剑道", "体道", "符道", "阵道"]:
		var col_p := PanelContainer.new()
		col_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col_p.custom_minimum_size = Vector2(180, 0)
		path_cols.add_child(col_p)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		col_p.add_child(cv)

		var p_pts := GameState.get_path_points(path_name)
		var hdr := Label.new()
		hdr.text = "%s (%d重)" % [path_name, p_pts]
		hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hdr.add_theme_font_size_override("font_size", 14)
		hdr.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
		cv.add_child(hdr)

		for s in GameState.SPELL_DEFS:
			if str(s.path) != path_name:
				continue
			var lv_cur: int = int(GameState.spell_levels.get(s.id, 0))
			var req_pts: int = int(s.get("req_path_pts", 0))
			var unlocked: bool = (p_pts >= req_pts)
			var b := Button.new()
			var lock_txt := "" if unlocked else (" [需%d]" % req_pts)
			b.text = "%s\n%d/%d重%s" % [s.name, lv_cur, int(s.max_lv), lock_txt]
			b.icon = PixelArtGen.get_icon_texture(s.icon)
			b.clip_text = true
			b.custom_minimum_size = Vector2(0, 56)
			b.size_flags_vertical = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 12)
			var var_name := "gold" if _selected_spell == s.id else ("primary" if lv_cur > 0 else "default")
			InkTheme.apply_button_variant(b, var_name)
			if not unlocked:
				b.modulate = Color(0.68, 0.70, 0.74, 0.92)
			InkTheme.bind_button_juice(b)
			b.pressed.connect(func(): _selected_spell = s.id; _render())
			cv.add_child(b)

	# 中部：当前激活的流派道韵共鸣徽章 + 悟道残页与重修洗点
	var res_info := GameState.get_build_resonances()
	var res_bar := HBoxContainer.new()
	res_bar.add_theme_constant_override("separation", 8)
	right.add_child(res_bar)

	var res_lbl := Label.new()
	res_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_lbl.add_theme_font_size_override("font_size", 13)
	res_lbl.add_theme_color_override("font_color", InkTheme.PAPER)
	var rtags: Array = res_info.get("tags", [])
	res_lbl.text = ("道韵共鸣：" + "  ".join(rtags)) if rtags.size() > 0 else "道韵共鸣：任一道脉达5重或双脉各3重可激活流派共鸣（当前残页 %d）" % GameState.dao_pages
	res_bar.add_child(res_lbl)

	var reset_btn := Button.new()
	reset_btn.text = "重修洗点"
	reset_btn.custom_minimum_size = Vector2(96, 30)
	InkTheme.bind_button_juice(reset_btn)
	reset_btn.pressed.connect(func():
		_feedback_lbl.text = GameState.reset_spells()
		_render()
	)
	res_bar.add_child(reset_btn)

	# 下方：选中功法详情与高阶消耗升级区
	var det_p := PanelContainer.new()
	det_p.custom_minimum_size = Vector2(0, 118)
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
	var scost := GameState.get_spell_upgrade_cost(str(s_def.id))
	var page_txt := ("  残页 %d" % int(scost.pages)) if int(scost.pages) > 0 else ""
	var s_lbl := Label.new()
	s_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s_lbl.add_theme_font_size_override("font_size", 13)
	s_lbl.text = "【%s %d阶 %s】第 %d / %d 重\n%s\n参悟消耗：悟道点 %d  灵石 %d  修为 %d%s" % [
		s_def.path, int(s_def.get("tier", 1)), s_def.name, cur_slv, int(s_def.max_lv),
		s_def.desc, int(scost.pts), int(scost.stones), int(scost.qi), page_txt
	]
	dhbox.add_child(s_lbl)

	var up_btn := Button.new()
	up_btn.text = "圆满" if cur_slv >= int(s_def.max_lv) else "参悟升重"
	up_btn.custom_minimum_size = Vector2(150, 48)
	up_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	up_btn.disabled = cur_slv >= int(s_def.max_lv)
	InkTheme.apply_button_variant(up_btn, "gold" if GameState.can_upgrade_spell(str(s_def.id)) else "default")
	InkTheme.bind_button_juice(up_btn)
	up_btn.pressed.connect(func():
		var res := GameState.upgrade_spell_msg(str(s_def.id))
		if bool(res.ok):
			AudioMgr.play_sfx("level_up", -6.0, 0.04)
		_feedback_lbl.text = str(res.msg)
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
	panel.position = Vector2(210, 96)
	panel.size = Vector2(860, 528)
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
	var sel_tier := ["human"]
	var tier_row := HBoxContainer.new()
	tier_row.add_theme_constant_override("separation", 10)
	tier_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(tier_row)

	var tier_btns: Dictionary = {}
	var detail_lbl := Label.new()
	var pill_btn := Button.new()

	var refresh_trib := func() -> void:
		var opts := GameState.get_tribulation_options(bool(use_pill[0]))
		for opt in opts:
			var tid: String = str(opt.id)
			if tier_btns.has(tid):
				var tb: Button = tier_btns[tid]
				InkTheme.apply_button_variant(tb, "gold" if sel_tier[0] == tid else "default")
				var cost_s := "灵石 %d  残页 %d" % [int(opt.stones), int(opt.pages)] if int(opt.stones) > 0 else "无额外耗材"
				tb.text = "%s\n成功率 %d%%\n%s\n%s" % [opt.name, int(opt.rate), cost_s, opt.bonus_desc]
		var cur_rate := GameState.get_tribulation_rate(bool(use_pill[0]), str(sel_tier[0]))
		var lose_qi := GameState.cultivation_qi - int(float(GameState.cultivation_qi) * 0.55)
		detail_lbl.text = (
			"当前选中成功率：%d%%（含劫火保底 +%d%%  灵石 %d  悟道残页 %d）\n"
			+ "若失败：损折修为 %d 点，道心 -8，下次渡劫保底额外 +20%%。"
		) % [cur_rate, GameState.tribulation_pity, GameState.spirit_stones, GameState.dao_pages, lose_qi]
		if pill_cnt <= 0:
			pill_btn.text = "天劫护脉丹：无（山门炼丹阁第2重可炼）"
			InkTheme.apply_button_variant(pill_btn, "default")
		elif bool(use_pill[0]):
			pill_btn.text = "已启用天劫护脉丹×1 (+20%%成功率，持有 %d)" % pill_cnt
			InkTheme.apply_button_variant(pill_btn, "primary")
		else:
			pill_btn.text = "点击启用天劫护脉丹 (+20%%成功率，持有 %d)" % pill_cnt
			InkTheme.apply_button_variant(pill_btn, "default")

	for tid in ["human", "earth", "heaven"]:
		var tb := Button.new()
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		InkTheme.bind_button_juice(tb)
		tb.pressed.connect(func(): sel_tier[0] = tid; refresh_trib.call())
		tier_btns[tid] = tb
		tier_row.add_child(tb)

	var info_card := PanelContainer.new()
	InkTheme.apply_paper_panel(info_card, 10.0)
	v.add_child(info_card)
	detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_lbl.add_theme_font_size_override("font_size", 14)
	detail_lbl.add_theme_color_override("font_color", InkTheme.INK_DARK)
	detail_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	info_card.add_child(detail_lbl)

	pill_btn.custom_minimum_size = Vector2(0, 38)
	pill_btn.disabled = (pill_cnt <= 0)
	InkTheme.bind_button_juice(pill_btn)
	pill_btn.pressed.connect(func(): use_pill[0] = not bool(use_pill[0]); refresh_trib.call())
	v.add_child(pill_btn)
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
		var res := GameState.attempt_tribulation(str(sel_tier[0]), bool(use_pill[0]))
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
	for mspec in [["师徒谱系传承", "lineage"], ["战阵弟子编队", "squads"], ["五阶晋升星图", "tree"]]:
		var mb := Button.new()
		mb.text = mspec[0]
		mb.custom_minimum_size = Vector2(150, 36)
		InkTheme.apply_button_variant(mb, "gold" if _sect_sub_mode == mspec[1] else "default")
		InkTheme.bind_button_juice(mb)
		mb.pressed.connect(func(): _sect_sub_mode = mspec[1]; _render())
		mode_row.add_child(mb)

	var sr := GameState.get_sect_rank_def()
	var stat_tag := Label.new()
	stat_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stat_tag.text = "%s  全宗战力 %d  威望 %d" % [sr.name, GameState.estimate_player_power(), GameState.sect_prestige]
	stat_tag.add_theme_color_override("font_color", InkTheme.JADE_LIGHT)
	mode_row.add_child(stat_tag)

	if _sect_sub_mode == "tree":
		_render_sect_tree()
		return
	if _sect_sub_mode == "lineage":
		_render_sect_lineage()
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
		b.pressed.connect(func(): _selected_unit = uid; _sect_sub_mode = "squads"; _render())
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

	var sc_box := ScrollContainer.new()
	sc_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(sc_box)
	var txt := Label.new()
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt.add_theme_color_override("font_color", InkTheme.INK_DARK)
	txt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	var out_lines := ["【九州传闻】"]
	for r in GameState.rumors:
		out_lines.append("[传闻] " + r)
	out_lines.append("\n【修行纪事】")
	for c in GameState.chronicle:
		out_lines.append(c)
	txt.text = "\n".join(out_lines)
	sc_box.add_child(txt)

	var story_row := HBoxContainer.new()
	story_row.add_theme_constant_override("separation", 6)
	rv.add_child(story_row)
	for st_spec in [["序章 浮云残灯", "story_prologue"], ["灵脉初开", "story_vein"], ["镇妖初鸣", "story_tower_intro"], ["赤阳问剑", "story_rival"]]:
		var sb := Button.new()
		sb.text = st_spec[0]
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.custom_minimum_size = Vector2(0, 34)
		InkTheme.bind_button_juice(sb)
		sb.pressed.connect(func(): _open_story_modal(st_spec[1], GameState.has_seen_story(st_spec[1])))
		story_row.add_child(sb)

func _render_sect_lineage() -> void:
	if _recruit_candidates.is_empty():
		_recruit_candidates = GameState.roll_disciple_candidates()
	if _selected_lineage_id == "" and GameState.lineage_disciples.size() > 0:
		_selected_lineage_id = str(GameState.lineage_disciples[0].id)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 12)
	_body.add_child(cols)

	# 左栏：宗门大殿品阶 + 师徒谱系树
	var left_v := VBoxContainer.new()
	left_v.custom_minimum_size = Vector2(580, 0)
	left_v.add_theme_constant_override("separation", 10)
	cols.add_child(left_v)

	var sr := GameState.get_sect_rank_def()
	var chk := GameState.can_upgrade_sect_rank()
	var nxt: Dictionary = chk.get("next", {})
	var rank_p := PanelContainer.new()
	InkTheme.apply_paper_panel(rank_p, 12.0)
	left_v.add_child(rank_p)
	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 12)
	rank_p.add_child(rh)

	var r_lbl := Label.new()
	r_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r_lbl.add_theme_font_size_override("font_size", 13)
	r_lbl.add_theme_color_override("font_color", InkTheme.INK_DARK)
	r_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	if nxt.is_empty():
		r_lbl.text = "【%s】亲传 %d/%d 人  全宗攻血 +%d%%" % [
			sr.name, GameState.lineage_disciples.size(), int(sr.max_disciples), int(float(sr.atk_pct) * 100.0)
		]
	else:
		var req_r_name: String = str(GameState.REALMS[int(nxt.req_realm_idx)].name)
		r_lbl.text = "【%s】亲传 %d/%d 人  下阶【%s】需灵石 %d  古塔 %d/%d层  %d/%d名%s弟子" % [
			sr.name, GameState.lineage_disciples.size(), int(sr.max_disciples),
			nxt.name, int(nxt.req_stones), GameState.tower_best_floor, int(nxt.req_tower),
			int(chk.get("qual_cnt", 0)), int(nxt.req_realm_cnt), req_r_name
		]
	rh.add_child(r_lbl)

	if not nxt.is_empty():
		var up_r_btn := Button.new()
		up_r_btn.text = "晋升宗门"
		up_r_btn.custom_minimum_size = Vector2(110, 40)
		InkTheme.apply_button_variant(up_r_btn, "gold" if bool(chk.ok) else "default")
		InkTheme.bind_button_juice(up_r_btn)
		up_r_btn.pressed.connect(func():
			_feedback_lbl.text = GameState.upgrade_sect_rank()
			_render()
		)
		rh.add_child(up_r_btn)

	# 师徒谱系树画板
	var tree_p := PanelContainer.new()
	tree_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_v.add_child(tree_p)
	var canvas := Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	tree_p.add_child(canvas)

	var gen2: Array[Dictionary] = []
	var gen3: Array[Dictionary] = []
	for d in GameState.lineage_disciples:
		if str(d.get("master_id", "leader")) == "leader":
			gen2.append(d)
		else:
			gen3.append(d)

	var pos_map: Dictionary = {"leader": Vector2(278, 36)}
	for i in range(gen2.size()):
		var x := 70.0 + float(i) * (420.0 / maxf(1.0, float(gen2.size() - 1))) if gen2.size() > 1 else 278.0
		pos_map[str(gen2[i].id)] = Vector2(x, 165.0)
	for j in range(gen3.size()):
		var gx := 70.0 + float(j) * (420.0 / maxf(1.0, float(gen3.size() - 1))) if gen3.size() > 1 else 278.0
		pos_map[str(gen3[j].id)] = Vector2(gx, 295.0)

	canvas.draw.connect(func():
		for d in GameState.lineage_disciples:
			var did := str(d.id)
			var mid := str(d.get("master_id", "leader"))
			if pos_map.has(did) and pos_map.has(mid):
				canvas.draw_line(pos_map[mid], pos_map[did], InkTheme.GOLD, 2.0)
	)

	var leader_btn := Button.new()
	leader_btn.text = "掌门 %s\n%s" % [GameState.player_name, GameState.get_realm_info().name]
	leader_btn.size = Vector2(150, 48)
	leader_btn.position = pos_map["leader"] - Vector2(75, 24)
	InkTheme.apply_button_variant(leader_btn, "gold")
	canvas.add_child(leader_btn)

	for d in GameState.lineage_disciples:
		var did := str(d.id)
		var rname := str(GameState.REALMS[clampi(int(d.realm_idx), 0, GameState.REALMS.size() - 1)].name)
		var db := Button.new()
		db.text = "%s\n%s" % [d.name, rname]
		db.size = Vector2(118, 48)
		db.position = pos_map[did] - Vector2(59, 24)
		InkTheme.apply_button_variant(db, "gold" if _selected_lineage_id == did else "primary")
		InkTheme.bind_button_juice(db)
		db.pressed.connect(func(): _selected_lineage_id = did; _render())
		canvas.add_child(db)

	# 右栏：选中弟子传功 + 广收门徒
	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 10)
	cols.add_child(right_v)

	var sel_d: Dictionary = {}
	for d in GameState.lineage_disciples:
		if str(d.id) == _selected_lineage_id:
			sel_d = d
			break

	var det_p := PanelContainer.new()
	InkTheme.apply_paper_panel(det_p, 12.0)
	right_v.add_child(det_p)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	det_p.add_child(dv)

	if not sel_d.is_empty():
		var r_idx := int(sel_d.get("realm_idx", 0))
		var rname := str(GameState.REALMS[r_idx].name)
		var root_nm := "天灵根"
		for sr_item in GameState.SPIRIT_ROOTS:
			if sr_item.id == str(sel_d.root_id):
				root_nm = str(sr_item.short)
				break
		var tr_name := ""
		var tr_desc := ""
		for tr in GameState.DISCIPLE_TRAITS:
			if tr.id == str(sel_d.trait_id):
				tr_name = str(tr.name)
				tr_desc = str(tr.desc)
				break
		var stone_c := 65 + r_idx * 45
		var qi_c := 35 + r_idx * 25
		var dlbl := Label.new()
		dlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dlbl.add_theme_font_size_override("font_size", 13)
		dlbl.add_theme_color_override("font_color", InkTheme.INK_DARK)
		dlbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		dlbl.text = "【%s】%s  %s  悟性 %d  寿元 %d/%d\n命格【%s】：%s\n师尊传功消耗：灵石 %d  修为 %d（破境反哺悟道点 +1）" % [
			sel_d.name, rname, root_nm, int(sel_d.aptitude), int(sel_d.age), int(sel_d.lifespan),
			tr_name, tr_desc, stone_c, qi_c
		]
		dv.add_child(dlbl)

		var imp_btn := Button.new()
		imp_btn.text = "师尊灌顶传功"
		imp_btn.custom_minimum_size = Vector2(0, 38)
		InkTheme.apply_button_variant(imp_btn, "gold")
		InkTheme.bind_button_juice(imp_btn)
		imp_btn.pressed.connect(func():
			_feedback_lbl.text = GameState.impart_disciple(str(sel_d.id))
			AudioMgr.play_sfx("level_up", -5.0, 0.04)
			_render()
		)
		dv.add_child(imp_btn)

	var rec_p := PanelContainer.new()
	rec_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_v.add_child(rec_p)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	rec_p.add_child(rv)

	var rec_top := HBoxContainer.new()
	rv.add_child(rec_top)
	var rec_t := Label.new()
	rec_t.text = "山门广收门徒"
	rec_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rec_t.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	rec_top.add_child(rec_t)

	var ref_b := Button.new()
	ref_b.text = "寻访灵童"
	ref_b.custom_minimum_size = Vector2(96, 30)
	InkTheme.bind_button_juice(ref_b)
	ref_b.pressed.connect(func():
		_recruit_candidates = GameState.roll_disciple_candidates()
		_render()
	)
	rec_top.add_child(ref_b)

	var master_row := HBoxContainer.new()
	master_row.add_theme_constant_override("separation", 6)
	rv.add_child(master_row)
	var m_lbl := Label.new()
	m_lbl.text = "拜师："
	m_lbl.add_theme_font_size_override("font_size", 12)
	master_row.add_child(m_lbl)

	var m_lead := Button.new()
	m_lead.text = "掌门"
	m_lead.custom_minimum_size = Vector2(64, 28)
	InkTheme.apply_button_variant(m_lead, "gold" if _selected_master_id == "leader" else "default")
	m_lead.pressed.connect(func(): _selected_master_id = "leader"; _render())
	master_row.add_child(m_lead)

	for d in gen2:
		if int(d.get("realm_idx", 0)) >= 2:
			var d_btn := Button.new()
			d_btn.text = str(d.name)
			d_btn.custom_minimum_size = Vector2(76, 28)
			InkTheme.apply_button_variant(d_btn, "gold" if _selected_master_id == str(d.id) else "default")
			d_btn.pressed.connect(func(): _selected_master_id = str(d.id); _render())
			master_row.add_child(d_btn)

	for cand in _recruit_candidates:
		var ch := HBoxContainer.new()
		ch.add_theme_constant_override("separation", 8)
		rv.add_child(ch)
		var tr_nm := ""
		for tr in GameState.DISCIPLE_TRAITS:
			if tr.id == str(cand.trait_id):
				tr_nm = str(tr.name)
				break
		var cl := Label.new()
		cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cl.add_theme_font_size_override("font_size", 12)
		cl.text = "%s  悟性%d  %s  (%d灵石)" % [cand.name, int(cand.aptitude), tr_nm, int(cand.cost)]
		ch.add_child(cl)

		var cb := Button.new()
		cb.text = "收徒"
		cb.custom_minimum_size = Vector2(74, 32)
		InkTheme.apply_button_variant(cb, "primary")
		InkTheme.bind_button_juice(cb)
		cb.pressed.connect(func():
			_feedback_lbl.text = GameState.recruit_lineage_disciple(cand, _selected_master_id)
			_recruit_candidates.erase(cand)
			_render()
		)
		ch.add_child(cb)

func _render_beauty() -> void:
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	_body.add_child(cols)

	# 左栏：4 位红颜列表
	var left := PanelContainer.new()
	left.custom_minimum_size = Vector2(270, 0)
	cols.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left.add_child(lv)

	var sel_b := GameState.BEAUTY_DEFS[0]
	for b in GameState.BEAUTY_DEFS:
		var bid := str(b.id)
		var bst := GameState.get_beauty_state(bid)
		var unlocked := bool(bst.get("unlocked", false))
		var met := bool(bst.get("met", false))
		var bonded := bool(bst.get("bonded_story_done", false))
		var is_act := (GameState.active_beauty_id == bid and unlocked)
		if bid == _selected_beauty:
			sel_b = b
		var btn := Button.new()
		var tag := "主护道" if is_act else (GameState.get_beauty_stage(int(bst.get("affinity", 0))) if unlocked else ("已相识" if met else "未相识"))
		if bonded and not is_act:
			tag += " 盛装"
		btn.text = "%s  %s\n%s" % [b.name, tag, b.title]
		btn.icon = PixelArtGen.get_portrait_texture(GameState.get_beauty_portrait_key(bid))
		btn.expand_icon = true
		btn.custom_minimum_size = Vector2(0, 76)
		InkTheme.apply_button_variant(btn, "gold" if _selected_beauty == bid else ("primary" if unlocked else "default"))
		InkTheme.bind_button_juice(btn)
		btn.pressed.connect(func(): _selected_beauty = bid; _render())
		lv.add_child(btn)

	# 中栏：大幅水墨像素立绘展示
	var mid := PanelContainer.new()
	mid.custom_minimum_size = Vector2(330, 0)
	InkTheme.apply_paper_panel(mid, 14.0)
	cols.add_child(mid)
	var mv := VBoxContainer.new()
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_theme_constant_override("separation", 8)
	mid.add_child(mv)

	var sbst := GameState.get_beauty_state(str(sel_b.id))
	var s_met := bool(sbst.get("met", false))
	var s_unlocked := bool(sbst.get("unlocked", false))
	var s_bonded := bool(sbst.get("bonded_story_done", false))
	var aff := int(sbst.get("affinity", 0))

	var port := TextureRect.new()
	port.custom_minimum_size = Vector2(196, 196)
	port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	port.texture = PixelArtGen.get_portrait_texture(GameState.get_beauty_portrait_key(str(sel_b.id)))
	if not s_unlocked:
		port.modulate = Color(0.72, 0.75, 0.78, 0.92) if s_met else Color(0.50, 0.54, 0.58, 0.85)
	mv.add_child(port)

	var bname := Label.new()
	bname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bname.add_theme_font_size_override("font_size", 20)
	bname.add_theme_color_override("font_color", InkTheme.CINNABAR)
	bname.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	bname.text = "%s  %s" % [sel_b.name, sel_b.title]
	mv.add_child(bname)

	var aff_bar := ProgressBar.new()
	aff_bar.custom_minimum_size = Vector2(0, 18)
	aff_bar.max_value = 180.0
	aff_bar.value = minf(180.0, float(aff))
	aff_bar.show_percentage = false
	InkTheme.style_progress(aff_bar, InkTheme.CINNABAR)
	mv.add_child(aff_bar)

	var aff_lbl := Label.new()
	aff_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aff_lbl.add_theme_font_size_override("font_size", 13)
	aff_lbl.add_theme_color_override("font_color", InkTheme.INK_DARK)
	aff_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	aff_lbl.text = "%s (好感 %d)" % [GameState.get_beauty_stage(aff), aff] if s_unlocked else str(sel_b.unlock_desc)
	mv.add_child(aff_lbl)

	if s_bonded:
		var skin_b := Button.new()
		skin_b.text = "换回初识常服" if bool(sbst.get("use_bonded_skin", true)) else "换上道侣盛装"
		skin_b.custom_minimum_size = Vector2(150, 32)
		InkTheme.bind_button_juice(skin_b)
		skin_b.pressed.connect(func():
			_feedback_lbl.text = GameState.toggle_beauty_skin(str(sel_b.id))
			_render()
		)
		mv.add_child(skin_b)

	# 右栏：护道光环 + 战场[G]援护绝学 + 双修赠礼互动
	var right := PanelContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	right.add_child(rv)

	var info := Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.add_theme_font_size_override("font_size", 14)
	info.text = (
		"【护道仙侣光环】\n%s\n（好感越高光环加成随之提升）\n\n"
		+ "【战场 [G] 同心援护技：%s】\n%s\n\n"
		+ "【同心玉佩持有】%d 枚   【灵石】%d"
	) % [sel_b.aura_desc, sel_b.skill_name, sel_b.skill_desc, GameState.love_tokens, GameState.spirit_stones]
	rv.add_child(info)

	if not s_met:
		var meet_btn := Button.new()
		meet_btn.text = "前往初遇相识剧情任务"
		meet_btn.custom_minimum_size = Vector2(0, 48)
		InkTheme.apply_button_variant(meet_btn, "gold")
		InkTheme.bind_button_juice(meet_btn)
		meet_btn.pressed.connect(func(): _open_story_modal(str(sel_b.get("meet_story_id", "story_meet_su_qingli")), false))
		rv.add_child(meet_btn)
	elif not s_unlocked:
		var chk := GameState.can_unlock_beauty(str(sel_b.id))
		var chk_lbl := Label.new()
		chk_lbl.add_theme_font_size_override("font_size", 13)
		chk_lbl.add_theme_color_override("font_color", InkTheme.JADE_LIGHT if bool(chk.ok) else InkTheme.CINNABAR)
		chk_lbl.text = "结缘校验：" + str(chk.msg)
		rv.add_child(chk_lbl)

		var row_un := HBoxContainer.new()
		row_un.add_theme_constant_override("separation", 8)
		rv.add_child(row_un)

		var un_btn := Button.new()
		un_btn.text = "正式迎娶结缘"
		un_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		un_btn.custom_minimum_size = Vector2(0, 46)
		InkTheme.apply_button_variant(un_btn, "gold" if bool(chk.ok) else "default")
		InkTheme.bind_button_juice(un_btn)
		un_btn.pressed.connect(func():
			_feedback_lbl.text = GameState.unlock_beauty(str(sel_b.id))
			if _feedback_lbl.text.find("正式") >= 0:
				AudioMgr.play_sfx("beauty_chime", -4.0, 0.03)
			_render()
		)
		row_un.add_child(un_btn)

		var re_meet := Button.new()
		re_meet.text = "重温初遇"
		re_meet.custom_minimum_size = Vector2(110, 46)
		InkTheme.bind_button_juice(re_meet)
		re_meet.pressed.connect(func(): _open_story_modal(str(sel_b.get("meet_story_id", "story_meet_su_qingli")), true))
		row_un.add_child(re_meet)
	else:
		var row1 := HBoxContainer.new()
		row1.add_theme_constant_override("separation", 8)
		rv.add_child(row1)

		var act_btn := Button.new()
		act_btn.text = "当前主护道" if GameState.active_beauty_id == str(sel_b.id) else "设为主护道"
		act_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		act_btn.custom_minimum_size = Vector2(0, 42)
		act_btn.disabled = (GameState.active_beauty_id == str(sel_b.id))
		InkTheme.apply_button_variant(act_btn, "primary")
		InkTheme.bind_button_juice(act_btn)
		act_btn.pressed.connect(func():
			_feedback_lbl.text = GameState.set_active_beauty(str(sel_b.id))
			_render()
		)
		row1.add_child(act_btn)

		var dual_btn := Button.new()
		dual_btn.text = "每日双修吐纳"
		dual_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dual_btn.custom_minimum_size = Vector2(0, 42)
		InkTheme.apply_button_variant(dual_btn, "gold")
		InkTheme.bind_button_juice(dual_btn)
		dual_btn.pressed.connect(func():
			_feedback_lbl.text = GameState.dual_cultivate_beauty(str(sel_b.id))
			AudioMgr.play_sfx("beauty_chime", -5.0, 0.03)
			_render()
		)
		row1.add_child(dual_btn)

		var row2 := HBoxContainer.new()
		row2.add_theme_constant_override("separation", 8)
		rv.add_child(row2)
		for gspec in [["赠灵石钗环 (80)", "stones"], ["赠九叶灵草", "herb"], ["赠同心玉佩", "token"]]:
			var gb := Button.new()
			gb.text = gspec[0]
			gb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			gb.custom_minimum_size = Vector2(0, 38)
			InkTheme.bind_button_juice(gb)
			gb.pressed.connect(func():
				_feedback_lbl.text = GameState.gift_beauty(str(sel_b.id), gspec[1])
				_render()
			)
			row2.add_child(gb)

		var row3 := HBoxContainer.new()
		row3.add_theme_constant_override("separation", 8)
		rv.add_child(row3)

		var st_btn := Button.new()
		var st_id := "story_" + str(sel_b.id)
		st_btn.text = "重温仙缘往事" if GameState.has_seen_story(st_id) else "仙缘剧情 (+好感)"
		st_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		st_btn.custom_minimum_size = Vector2(0, 38)
		InkTheme.apply_button_variant(st_btn, "default")
		InkTheme.bind_button_juice(st_btn)
		st_btn.pressed.connect(func(): _open_story_modal(st_id, GameState.has_seen_story(st_id)))
		row3.add_child(st_btn)

		var bond_btn := Button.new()
		var bond_id := str(sel_b.get("bond_story_id", "story_bond_su_qingli"))
		bond_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bond_btn.custom_minimum_size = Vector2(0, 38)
		if s_bonded:
			bond_btn.text = "重温同心大典"
			InkTheme.apply_button_variant(bond_btn, "primary")
		elif aff >= 80:
			bond_btn.text = "开启同心大典 (觉醒盛装)"
			InkTheme.apply_button_variant(bond_btn, "gold")
		else:
			bond_btn.text = "同心大典 (需好感80)"
			bond_btn.disabled = true
		InkTheme.bind_button_juice(bond_btn)
		bond_btn.pressed.connect(func(): _open_story_modal(bond_id, s_bonded))
		row3.add_child(bond_btn)

func _open_story_modal(story_id: String, replay: bool = false) -> void:
	if _frame != null:
		_frame.visible = false
	var sd := Control.new()
	sd.set_script(StoryDialogScript)
	sd.setup(story_id, replay)
	sd.story_finished.connect(func(_sid: String, msg: String):
		if _frame != null:
			_frame.visible = true
		if msg != "":
			_feedback_lbl.text = msg
		_render()
	)
	add_child(sd)
