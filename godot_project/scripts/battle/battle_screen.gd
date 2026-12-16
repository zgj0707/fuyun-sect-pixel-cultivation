extends Control
## 2D 实时修仙阵法战场：五大古阵真实加成 -> 宗门灵力池聚气神通 -> 战后修为与灵材详报

signal battle_finished

const BattleCanvasScript = preload("res://scripts/battle/battle_canvas.gd")

const EDICT_COSTS := {"rain": 35.0, "turtle": 25.0, "five": 45.0}

var _enemy_group: Dictionary = {}
var _canvas: Control
var _phase: String = "deploy"
var _active_array: String = "xuangui"
var _battle_order: String = "charge"
var _order_box: VBoxContainer
var _order_label: Label
var _order_buttons: Dictionary = {}

var _ally_bar: ProgressBar
var _enemy_bar: ProgressBar
var _mana_bar: ProgressBar
var _mana_lbl: Label
var _ally_heart_lbl: Label
var _enemy_evil_lbl: Label
var _count_lbl: Label
var _status_lbl: Label
var _pause_btn: Button
var _spd_btn: Button
var _log_lbl: Label
var _battle_logs: Array[String] = []

var _deploy_panel: PanelContainer
var _array_desc_lbl: Label
var _start_btn: Button
var _bottom_orders: HBoxContainer
var _squad_drawer_panel: PanelContainer
var _squad_toggle_btn: Button
var _squad_scroll: ScrollContainer
var _squad_cards_row: VBoxContainer
var _squad_mini_lbl: Label
var _squad_collapsed: bool = false
var _skill_bar_panel: PanelContainer
var _skill_detail_panel: PanelContainer
var _detail_icon: TextureRect
var _detail_title: Label
var _detail_cost: Label
var _detail_desc: Label
var _leader_skill_btn: Button
var _beauty_skill_btn: Button
var _stance_box: VBoxContainer
var _combat_array_box: VBoxContainer
var _combat_arr_btns: Dictionary = {}
var _edict_btns: Dictionary = {}
var _hold_skill_id: String = ""
var _hold_skill_time: float = 0.0
var _hold_detail_shown: bool = false

var _selected_squad_id: String = "all"
var _paused: bool = false
var _speed: float = 1.0
var _ally_heart: float = 76.0
var _enemy_evil: float = 72.0
var _enemy_routed: bool = false
var _mana: float = 40.0
var _leader_skill_cd: float = 0.0
var _beauty_skill_cd: float = 0.0
var _tower_thunder_t: float = 4.5
var _hitstop_timer: float = 0.0
var _ally_losses_by_uid: Dictionary = {}
var _lost_roster_ids: Array[String] = []
var _enemy_kills: int = 0
var _flank_kills: int = 0
var _ally_stats_dmg: Dictionary = {}
var _ally_roster_dmg: Dictionary = {}
var _enemy_stats_dmg: Dictionary = {}
var _squad_cards: Dictionary = {}
var _squad_order_keys: Array[String] = ["all"]
var _all_squad_btn: Button
var _stance_btns: Dictionary = {}
var _form_btns: Dictionary = {}

func setup_encounter(enemy_group: Dictionary) -> void:
	_enemy_group = enemy_group

func _ready() -> void:
	_ally_heart = float(GameState.dao_heart)
	var tb := GameState.get_tower_bonuses()
	_mana = minf(100.0, 30.0 + float(GameState.sect_halls.get("spirit_array", 1)) * 10.0 + float(GameState.spell_levels.get("grand_array", 0)) * 12.0 + float(tb.get("start_mana", 0.0)))
	_canvas = Control.new()
	_canvas.set_script(BattleCanvasScript)
	_canvas.tower_mod = str(_enemy_group.get("tower_mod", ""))
	_canvas.ground_clicked.connect(_on_ground_clicked)
	_canvas.ground_dragged.connect(_on_ground_dragged)
	add_child(_canvas)

	_spawn_units()
	_build_hud()
	if GameState.formation_presets.auto_reuse and not GameState.formation_presets.last.is_empty():
		_load_preset_dict(GameState.formation_presets.last)
	_apply_formation("xuangui")
	_set_phase("deploy")

func _unhandled_input(event: InputEvent) -> void:
	if _phase != "combat":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				_toggle_pause()
			KEY_1:
				_set_battle_order("charge")
			KEY_2:
				_set_battle_order("hold")
			KEY_3:
				_set_battle_order("follow")
			KEY_4:
				_set_battle_order("focus_boss")
			KEY_Q:
				_cast_edict("rain")
			KEY_W:
				_cast_edict("turtle")
			KEY_E:
				_cast_edict("five")
			KEY_F:
				_cast_leader_skill()
			KEY_G:
				_cast_beauty_skill()
			KEY_R:
				_cycle_speed()
			KEY_TAB:
				var idx := _squad_order_keys.find(_selected_squad_id)
				var next_id = _squad_order_keys[(idx + 1) % _squad_order_keys.size()]
				_select_squad(next_id)
				_push_log("切换统御：%s" % ("全军" if next_id == "all" else GameState.UNIT_DEFS[next_id].name))

func _make_unit_dict(id: String, uid: String, u_name: String, team: String, is_leader: bool,
		role: String, atk_range: float, hp: int, atk: int, def_v: int, spd: float, interval: float,
		slot: Vector2, facing: int) -> Dictionary:
	return {
		"id": id, "unit_id": uid, "name": u_name, "team": team,
		"is_leader": is_leader, "role": role, "range": atk_range, "hp": hp, "max_hp": hp,
		"hp_trail": float(hp), "atk": atk, "def": def_v, "speed": spd, "interval": interval,
		"pos": slot, "slot": slot, "facing": facing, "alive": true,
		"cooldown": randf() * 0.25, "anim_time": randf() * 2.0, "moving": false,
		"attack_anim": 0.0, "hit_flash": 0.0, "knock": Vector2.ZERO,
		"squash": Vector2.ONE, "tilt": 0.0,
		"order": "march", "stance": "engage",
		"move_target": Vector2.ZERO, "move_timer": 0.0,
		"boss_cd": 4.5, "boss_charging": false, "boss_charge_t": 0.0, "boss_charge_pos": Vector2.ZERO,
		"elite_used": false, "elite_charging": false,
		"shield_hp": 0.0, "slow_timer": 0.0, "stun_timer": 0.0, "burn_stacks": 0
	}

func _spawn_units() -> void:
	_canvas.units.clear()
	_ally_stats_dmg.clear()
	_ally_roster_dmg.clear()
	_enemy_stats_dmg.clear()
	_ally_losses_by_uid.clear()
	_lost_roster_ids.clear()
	_squad_order_keys = ["all"]

	var tb := GameState.get_tower_bonuses()
	var tsyn := GameState.get_tower_synergies()
	var lin := GameState.get_lineage_bonuses()
	var bty := GameState.get_active_beauty_bonuses()
	var res := GameState.get_build_resonances()
	var grand_lv = int(GameState.spell_levels.get("grand_array", 0))
	var imm_lv = int(GameState.spell_levels.get("immortal_body", 0))
	var shield_pct = float(imm_lv) * 0.12 + float(tb.get("shield_pct", 0.0))
	var extra_spd_mult = 1.0 + float(tb.get("atk_spd_pct", 0.0))

	var l_stats := GameState.get_leader_combat_stats()
	var l_hp = int(round(float(l_stats.hp) * (1.0 + float(tb.get("hp_pct", 0.0)) + float(tsyn.get("hp_pct", 0.0)))))
	var l_atk = int(round(float(l_stats.atk) * (1.0 + float(tb.get("all_atk_pct", 0.0)) + float(tb.get("sword_atk_pct", 0.0)) + float(tsyn.get("atk_pct", 0.0)) + float(grand_lv) * 0.06)))
	var l_def = int(l_stats.def) + int(tb.get("all_def_flat", 0)) + grand_lv * 2
	var l_unit := _make_unit_dict(
		"leader", "leader", GameState.player_name, "ally", true, "sword", 145.0,
		l_hp, l_atk, l_def, 78.0, 0.86 / extra_spd_mult, Vector2(410, 350), 1
	)
	l_unit["shield_hp"] = float(l_hp) * shield_pct
	_canvas.units.append(l_unit)

	for sq in GameState.squads:
		var uid: String = sq.unit_id
		var cnt: int = int(sq.count)
		if cnt <= 0:
			continue
		_squad_order_keys.append(uid)
		var def: Dictionary = GameState.UNIT_DEFS[uid]
		_ally_stats_dmg[uid] = {"name": def.name, "total": cnt, "losses": 0, "dmg": 0}
		_ally_losses_by_uid[uid] = 0
		var uid_rosters: Array[Dictionary] = []
		for rd in GameState.sect_roster:
			if str(rd.unit_id) == uid and not bool(rd.get("wounded", false)):
				uid_rosters.append(rd)
		for i in range(cnt):
			var rd_entry: Dictionary = uid_rosters[i] if i < uid_rosters.size() else {}
			var r_stats: Dictionary = {}
			if not rd_entry.is_empty():
				r_stats = GameState.get_roster_disciple_stats(rd_entry)
			var base_x := 500.0 if def.role == "tank" else (410.0 if def.role == "sword" else 330.0)
			var slot := Vector2(base_x - float(int(i / 5)) * 46.0, 210.0 + float(i % 5) * 54.0)
			var hp_mult: float = (1.0 + float(GameState.spell_levels.get("body_forge", 0)) * 0.05 + float(GameState.spirit_root.get("hp_pct", 0.0)) + float(lin.get("hp_pct", 0.0)) + float(bty.get("hp_pct", 0.0)) + float(res.get("hp_pct", 0.0)) + float(tb.get("hp_pct", 0.0)) + float(tsyn.get("hp_pct", 0.0)))
			if GameState.destiny.id == "xuangui":
				hp_mult += 0.12
			var max_hp: int = int(float(r_stats.get("hp", def.hp)) * hp_mult)
			var atk_mult: float = (1.0 + float(lin.get("atk_pct", 0.0)) + float(bty.get("atk_pct", 0.0)) + float(res.get("atk_pct", 0.0)) + float(tb.get("all_atk_pct", 0.0)) + float(tsyn.get("atk_pct", 0.0)) + float(grand_lv) * 0.06)
			if def.role == "sword":
				atk_mult += float(tb.get("sword_atk_pct", 0.0))
			var unit_atk: int = int(round(float(r_stats.get("atk", def.atk)) * atk_mult))
			var unit_def: int = int(r_stats.get("def", def.def)) + int(GameState.spell_levels.get("iron_armor", 0)) * 3 + int(lin.get("def_flat", 0)) + int(tb.get("all_def_flat", 0)) + grand_lv * 2
			var u_d := _make_unit_dict(
				"%s_%d" % [uid, i], uid, str(rd_entry.get("name", def.name)), "ally", false, def.role, float(def.range),
				max_hp, unit_atk, unit_def,
				float(def.speed), float(def.interval) / extra_spd_mult, slot, 1
			)
			u_d["shield_hp"] = float(max_hp) * shield_pct
			if not rd_entry.is_empty():
				u_d["roster_id"] = str(rd_entry.id)
				u_d["personal_crit"] = float(r_stats.get("crit_bonus", 0.0))
			_canvas.units.append(u_d)

	var wscale: float = float(_enemy_group.get("wave_scale", 1.0))
	var hp_debuff: float = float(_enemy_group.get("hp_debuff", 1.0))
	var tower_mod = str(_enemy_group.get("tower_mod", ""))
	var enemy_def_bonus := 6 if tower_mod == "iron_seal" else 0
	for esq in _enemy_group.get("squads", []):
		var euid: String = esq.unit_id
		var edef: Dictionary = GameState.UNIT_DEFS[euid]
		_enemy_stats_dmg[euid] = {"name": edef.name, "total": int(esq.count), "losses": 0, "dmg": 0}
		for i in range(int(esq.count)):
			var base_ex := 1010.0 if edef.role == "boss" else 900.0
			var slot := Vector2(base_ex + float(int(i / 5)) * 48.0, 210.0 + float(i % 5) * 56.0)
			_canvas.units.append(_make_unit_dict(
				"e_%s_%d" % [euid, i], euid, edef.name, "enemy", false, edef.role, float(edef.range),
				int(float(edef.hp) * wscale * hp_debuff), int(float(edef.atk) * wscale), int(edef.def) + enemy_def_bonus,
				float(edef.speed), float(edef.interval), slot, -1
			))

func _build_hud() -> void:
	var top_bar := PanelContainer.new()
	top_bar.position = Vector2(280, 10)
	top_bar.size = Vector2(720, 68)
	InkTheme.apply_ink_panel(top_bar, 8.0)
	add_child(top_bar)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 4)
	top_bar.add_child(tv)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 6)
	tv.add_child(th)

	var h_ico := TextureRect.new()
	h_ico.custom_minimum_size = Vector2(18, 18)
	h_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h_ico.texture = PixelArtGen.get_icon_texture("heart")
	th.add_child(h_ico)

	_ally_heart_lbl = Label.new()
	_ally_heart_lbl.custom_minimum_size = Vector2(58, 0)
	_ally_heart_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_ally_heart_lbl.add_theme_font_size_override("font_size", 13)
	_ally_heart_lbl.add_theme_color_override("font_color", InkTheme.JADE_LIGHT)
	th.add_child(_ally_heart_lbl)

	var hp_ico := TextureRect.new()
	hp_ico.custom_minimum_size = Vector2(18, 18)
	hp_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hp_ico.texture = PixelArtGen.get_icon_texture("hp")
	th.add_child(hp_ico)

	_ally_bar = ProgressBar.new()
	_ally_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ally_bar.custom_minimum_size = Vector2(0, 14)
	_ally_bar.show_percentage = false
	InkTheme.style_progress(_ally_bar, InkTheme.JADE_LIGHT)
	th.add_child(_ally_bar)

	_count_lbl = Label.new()
	_count_lbl.custom_minimum_size = Vector2(110, 0)
	_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count_lbl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	th.add_child(_count_lbl)

	_enemy_bar = ProgressBar.new()
	_enemy_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enemy_bar.custom_minimum_size = Vector2(0, 14)
	_enemy_bar.show_percentage = false
	InkTheme.style_progress(_enemy_bar, InkTheme.CINNABAR)
	th.add_child(_enemy_bar)

	var d_ico := TextureRect.new()
	d_ico.custom_minimum_size = Vector2(18, 18)
	d_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	d_ico.texture = PixelArtGen.get_icon_texture("demon_qi")
	th.add_child(d_ico)

	_enemy_evil_lbl = Label.new()
	_enemy_evil_lbl.custom_minimum_size = Vector2(58, 0)
	_enemy_evil_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_enemy_evil_lbl.add_theme_font_size_override("font_size", 13)
	_enemy_evil_lbl.add_theme_color_override("font_color", Color("#ef8a7f"))
	th.add_child(_enemy_evil_lbl)

	# 宗门灵力池条
	var mana_row := HBoxContainer.new()
	mana_row.add_theme_constant_override("separation", 6)
	tv.add_child(mana_row)
	var m_ico := TextureRect.new()
	m_ico.custom_minimum_size = Vector2(18, 18)
	m_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	m_ico.texture = PixelArtGen.get_icon_texture("mana")
	mana_row.add_child(m_ico)
	_mana_lbl = Label.new()
	_mana_lbl.custom_minimum_size = Vector2(126, 0)
	_mana_lbl.add_theme_font_size_override("font_size", 12)
	_mana_lbl.add_theme_color_override("font_color", Color("#9cdcf2"))
	mana_row.add_child(_mana_lbl)
	_mana_bar = ProgressBar.new()
	_mana_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mana_bar.custom_minimum_size = Vector2(0, 10)
	_mana_bar.max_value = 100.0
	_mana_bar.show_percentage = false
	InkTheme.style_progress(_mana_bar, Color("#54798c"))
	mana_row.add_child(_mana_bar)

	var status_bg := PanelContainer.new()
	status_bg.position = Vector2(280, 82)
	status_bg.size = Vector2(720, 30)
	InkTheme.apply_ink_panel(status_bg, 4.0)
	add_child(status_bg)
	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 13)
	_status_lbl.add_theme_color_override("font_color", InkTheme.PAPER)
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_bg.add_child(_status_lbl)

	var tr_row := HBoxContainer.new()
	tr_row.position = Vector2(1130, 14)
	tr_row.add_theme_constant_override("separation", 6)
	add_child(tr_row)
	_pause_btn = Button.new()
	_pause_btn.text = "⏸"
	_pause_btn.custom_minimum_size = Vector2(54, 42)
	InkTheme.bind_button_juice(_pause_btn)
	_pause_btn.pressed.connect(_toggle_pause)
	tr_row.add_child(_pause_btn)
	_spd_btn = Button.new()
	_spd_btn.text = "1X"
	_spd_btn.custom_minimum_size = Vector2(68, 42)
	InkTheme.bind_button_juice(_spd_btn)
	_spd_btn.pressed.connect(_cycle_speed)
	tr_row.add_child(_spd_btn)

	var log_bg := PanelContainer.new()
	log_bg.position = Vector2(14, 10)
	log_bg.size = Vector2(256, 92)
	InkTheme.apply_ink_panel(log_bg, 8.0)
	add_child(log_bg)
	_log_lbl = Label.new()
	_log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_lbl.add_theme_font_size_override("font_size", 13)
	_log_lbl.add_theme_color_override("font_color", Color("#c8f0be"))
	log_bg.add_child(_log_lbl)

	# 战前五大修仙古阵部署面板
	_deploy_panel = PanelContainer.new()
	_deploy_panel.position = Vector2(16, 124)
	_deploy_panel.size = Vector2(276, 488)
	InkTheme.apply_ink_panel(_deploy_panel, 12.0)
	add_child(_deploy_panel)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	_deploy_panel.add_child(dv)

	var dt := Label.new()
	dt.text = "五大修仙古阵"
	dt.add_theme_font_size_override("font_size", 18)
	dt.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	dv.add_child(dt)

	for aid in ["xuangui", "qinglian", "bagua", "wuxing", "pojun"]:
		var adef: Dictionary = GameState.ARRAY_DEFS[aid]
		var fb := Button.new()
		fb.text = adef.name
		fb.icon = PixelArtGen.get_icon_texture("array")
		fb.custom_minimum_size = Vector2(0, 42)
		InkTheme.bind_button_juice(fb)
		fb.pressed.connect(_apply_formation.bind(aid))
		_form_btns[aid] = fb
		dv.add_child(fb)

	var desc_box := PanelContainer.new()
	desc_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	InkTheme.apply_paper_panel(desc_box, 8.0)
	dv.add_child(desc_box)
	_array_desc_lbl = Label.new()
	_array_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_array_desc_lbl.add_theme_font_size_override("font_size", 13)
	_array_desc_lbl.add_theme_color_override("font_color", InkTheme.INK_DARK)
	_array_desc_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	desc_box.add_child(_array_desc_lbl)

	var pr_row := HBoxContainer.new()
	pr_row.add_theme_constant_override("separation", 6)
	dv.add_child(pr_row)
	var b_s1 := Button.new(); b_s1.text = "存阵位"; b_s1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	InkTheme.bind_button_juice(b_s1)
	b_s1.pressed.connect(func(): GameState.formation_presets.slot1 = _dump_preset(); _push_log("已保存当前阵位"))
	pr_row.add_child(b_s1)
	var b_l1 := Button.new(); b_l1.text = "载阵位"; b_l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	InkTheme.bind_button_juice(b_l1)
	b_l1.pressed.connect(func(): _load_preset_dict(GameState.formation_presets.slot1))
	pr_row.add_child(b_l1)

	var auto_btn := Button.new()
	auto_btn.text = "自动沿用：" + ("开" if GameState.formation_presets.auto_reuse else "关")
	InkTheme.bind_button_juice(auto_btn)
	auto_btn.pressed.connect(func():
		GameState.formation_presets.auto_reuse = not GameState.formation_presets.auto_reuse
		auto_btn.text = "自动沿用：" + ("开" if GameState.formation_presets.auto_reuse else "关")
	)
	dv.add_child(auto_btn)

	_start_btn = Button.new()
	_start_btn.text = "开启斗法"
	_start_btn.position = Vector2(1118, 324)
	_start_btn.custom_minimum_size = Vector2(138, 66)
	InkTheme.apply_button_variant(_start_btn, "danger")
	InkTheme.bind_button_juice(_start_btn)
	_start_btn.pressed.connect(func():
		GameState.formation_presets.last = _dump_preset()
		_set_phase("combat")
	)
	add_child(_start_btn)

	# 右侧三姿态面板（统一右缘对齐 x=1256，留 24px 安全边距）
	_stance_box = VBoxContainer.new()
	_stance_box.position = Vector2(1144, 114)
	_stance_box.add_theme_constant_override("separation", 5)
	add_child(_stance_box)
	for st in [["御敌突进", "engage"], ["结阵固守", "hold"], ["御剑游斗", "volley"]]:
		var stb := Button.new()
		stb.text = st[0]
		stb.custom_minimum_size = Vector2(112, 42)
		InkTheme.bind_button_juice(stb)
		stb.pressed.connect(_set_stance.bind(st[1]))
		_stance_btns[st[1]] = stb
		_stance_box.add_child(stb)
	_highlight_stance_btn("engage")

	# 战中快捷一键变阵面板（左上日志框下方）
	_combat_array_box = VBoxContainer.new()
	_combat_array_box.position = Vector2(14, 108)
	_combat_array_box.add_theme_constant_override("separation", 4)
	add_child(_combat_array_box)
	for aid in ["xuangui", "qinglian", "bagua", "wuxing", "pojun"]:
		var adef: Dictionary = GameState.ARRAY_DEFS[aid]
		var ab := Button.new()
		ab.text = str(adef.short)
		ab.custom_minimum_size = Vector2(104, 32)
		ab.add_theme_font_size_override("font_size", 12)
		InkTheme.bind_button_juice(ab)
		ab.pressed.connect(_apply_formation.bind(aid))
		_combat_arr_btns[aid] = ab
		_combat_array_box.add_child(ab)

	_order_box = VBoxContainer.new()
	_order_box.position = Vector2(124, 124)
	_order_box.add_theme_constant_override("separation", 3)
	add_child(_order_box)
	_order_label = Label.new()
	_order_label.add_theme_font_size_override("font_size", 14)
	_order_label.add_theme_color_override("font_color", Color("#f2cf80"))
	_order_box.add_child(_order_label)
	for entry in [["charge", "1 全军冲锋"], ["hold", "2 结阵固守"], ["follow", "3 跟随掌门"], ["focus_boss", "4 集火敌酋"]]:
		var button := Button.new()
		button.text = entry[1]
		button.custom_minimum_size = Vector2(112, 30)
		button.add_theme_font_size_override("font_size", 12)
		InkTheme.bind_button_juice(button)
		button.pressed.connect(_set_battle_order.bind(entry[0]))
		_order_buttons[entry[0]] = button
		_order_box.add_child(button)
	_refresh_battle_order()

	# 屏幕左侧可简化收起的弟子气血栏
	_squad_drawer_panel = PanelContainer.new()
	_squad_drawer_panel.position = Vector2(14, 294)
	_squad_drawer_panel.size = Vector2(216, 316)
	InkTheme.apply_ink_panel(_squad_drawer_panel, 8.0)
	add_child(_squad_drawer_panel)
	var sd_v := VBoxContainer.new()
	sd_v.add_theme_constant_override("separation", 6)
	_squad_drawer_panel.add_child(sd_v)

	var sd_hdr := HBoxContainer.new()
	sd_hdr.add_theme_constant_override("separation", 6)
	sd_v.add_child(sd_hdr)
	var sd_ico := TextureRect.new()
	sd_ico.custom_minimum_size = Vector2(18, 18)
	sd_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sd_ico.texture = PixelArtGen.get_icon_texture("disciple")
	sd_hdr.add_child(sd_ico)
	var sd_ttl := Label.new()
	sd_ttl.text = "弟子气血"
	sd_ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sd_ttl.add_theme_font_size_override("font_size", 13)
	sd_ttl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	sd_hdr.add_child(sd_ttl)
	_squad_toggle_btn = Button.new()
	_squad_toggle_btn.text = "收起 ◀"
	_squad_toggle_btn.custom_minimum_size = Vector2(64, 26)
	_squad_toggle_btn.add_theme_font_size_override("font_size", 11)
	InkTheme.apply_button_variant(_squad_toggle_btn, "default")
	InkTheme.bind_button_juice(_squad_toggle_btn)
	_squad_toggle_btn.pressed.connect(_toggle_squad_drawer)
	sd_hdr.add_child(_squad_toggle_btn)

	_squad_mini_lbl = Label.new()
	_squad_mini_lbl.visible = false
	_squad_mini_lbl.add_theme_font_size_override("font_size", 12)
	_squad_mini_lbl.add_theme_color_override("font_color", InkTheme.PAPER)
	sd_v.add_child(_squad_mini_lbl)

	_squad_scroll = ScrollContainer.new()
	_squad_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_squad_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sd_v.add_child(_squad_scroll)
	_squad_cards_row = VBoxContainer.new()
	_squad_cards_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_squad_cards_row.add_theme_constant_override("separation", 6)
	_squad_scroll.add_child(_squad_cards_row)
	_rebuild_squad_cards()

	_bottom_orders = HBoxContainer.new()
	_bottom_orders.position = Vector2(410, 566)
	_bottom_orders.add_theme_constant_override("separation", 8)
	add_child(_bottom_orders)
	for ospec in [["御风急行", "rush"], ["结阵推进", "march"], ["护卫掌门", "guard"], ["全员撤离", "retreat"]]:
		var ob := Button.new()
		ob.text = ospec[0]
		ob.custom_minimum_size = Vector2(110, 40)
		InkTheme.apply_button_variant(ob, "parchment")
		InkTheme.bind_button_juice(ob)
		ob.pressed.connect(_issue_order.bind(ospec[1]))
		_bottom_orders.add_child(ob)

	# 屏幕底部统一 5 技能图标栏（支持短按施放、长按显示详情）
	_skill_bar_panel = PanelContainer.new()
	_skill_bar_panel.position = Vector2(210, 614)
	_skill_bar_panel.size = Vector2(860, 94)
	InkTheme.apply_ink_panel(_skill_bar_panel, 10.0)
	add_child(_skill_bar_panel)
	var sk_row := HBoxContainer.new()
	sk_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sk_row.add_theme_constant_override("separation", 10)
	_skill_bar_panel.add_child(sk_row)

	for sspec in [
		["rain", "skill_rain", "danger", "万剑齐发 (Q)\n消耗 35 灵力"],
		["turtle", "skill_turtle", "primary", "玄龟固阵 (W)\n消耗 25 灵力"],
		["five", "skill_thunder", "gold", "五行天雷 (E)\n消耗 45 灵力"],
		["leader", "skill_leader", "gold", "青锋破月斩 (F)\n掌门绝技"],
		["beauty", "skill_beauty", "primary", "红颜援护 (G)\n同心仙技"]
	]:
		var sid: String = sspec[0]
		var sb := Button.new()
		sb.text = sspec[3]
		sb.icon = PixelArtGen.get_icon_texture(sspec[1])
		sb.custom_minimum_size = Vector2(160, 74)
		sb.add_theme_font_size_override("font_size", 12)
		InkTheme.apply_button_variant(sb, sspec[2])
		InkTheme.bind_button_juice(sb)
		sb.button_down.connect(_on_skill_btn_down.bind(sid))
		sb.button_up.connect(_on_skill_btn_up.bind(sid))
		sb.mouse_exited.connect(_on_skill_btn_exit.bind(sid))
		sk_row.add_child(sb)
		if sid == "leader":
			_leader_skill_btn = sb
		elif sid == "beauty":
			_beauty_skill_btn = sb
		else:
			_edict_btns[sid] = sb

	# 长按技能详情浮卡
	_skill_detail_panel = PanelContainer.new()
	_skill_detail_panel.position = Vector2(340, 424)
	_skill_detail_panel.size = Vector2(600, 132)
	_skill_detail_panel.visible = false
	_skill_detail_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	InkTheme.apply_ink_panel(_skill_detail_panel, 12.0)
	add_child(_skill_detail_panel)
	var dt_h := HBoxContainer.new()
	dt_h.add_theme_constant_override("separation", 12)
	_skill_detail_panel.add_child(dt_h)
	_detail_icon = TextureRect.new()
	_detail_icon.custom_minimum_size = Vector2(56, 56)
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dt_h.add_child(_detail_icon)
	var dt_v := VBoxContainer.new()
	dt_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dt_v.add_theme_constant_override("separation", 4)
	dt_h.add_child(dt_v)
	_detail_title = Label.new()
	_detail_title.add_theme_font_size_override("font_size", 17)
	_detail_title.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	dt_v.add_child(_detail_title)
	_detail_cost = Label.new()
	_detail_cost.add_theme_font_size_override("font_size", 13)
	_detail_cost.add_theme_color_override("font_color", Color("#9cdcf2"))
	dt_v.add_child(_detail_cost)
	_detail_desc = Label.new()
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_desc.add_theme_font_size_override("font_size", 13)
	_detail_desc.add_theme_color_override("font_color", InkTheme.PAPER)
	dt_v.add_child(_detail_desc)

func _toggle_pause() -> void:
	_paused = not _paused
	_pause_btn.text = "▶" if _paused else "⏸"

func _cycle_speed() -> void:
	if _speed < 0.8:
		_speed = 1.0; _spd_btn.text = "1X"
	elif _speed < 1.5:
		_speed = 2.0; _spd_btn.text = "2X"
	else:
		_speed = 0.5; _spd_btn.text = "0.5X"

func _dump_preset() -> Dictionary:
	var d := {}
	for u in _canvas.units:
		if u.team == "ally":
			d[u.id] = [u.pos.x, u.pos.y]
	return d

func _load_preset_dict(d: Dictionary) -> void:
	if d.is_empty():
		return
	for u in _canvas.units:
		if u.team == "ally" and d.has(u.id):
			var arr: Array = d[u.id]
			u.pos = Vector2(float(arr[0]), float(arr[1]))
			u.slot = u.pos

func _rebuild_squad_cards() -> void:
	for c in _squad_cards_row.get_children():
		c.queue_free()
	_squad_cards.clear()

	_all_squad_btn = Button.new()
	_all_squad_btn.text = "统御全宗"
	_all_squad_btn.icon = PixelArtGen.get_icon_texture("disciple")
	_all_squad_btn.custom_minimum_size = Vector2(0, 40)
	InkTheme.bind_button_juice(_all_squad_btn)
	_all_squad_btn.pressed.connect(func(): _select_squad("all"))
	_squad_cards_row.add_child(_all_squad_btn)

	for sq in GameState.squads:
		if int(sq.count) <= 0:
			continue
		var uid: String = sq.unit_id
		var card := Button.new()
		card.icon = PixelArtGen.get_icon_texture("hp")
		card.custom_minimum_size = Vector2(0, 48)
		card.add_theme_font_size_override("font_size", 12)
		InkTheme.bind_button_juice(card)
		card.pressed.connect(func(): _select_squad(uid))
		_squad_cards[uid] = card
		_squad_cards_row.add_child(card)
	_select_squad("all")
	_update_hud_numbers(0.016)

func _toggle_squad_drawer() -> void:
	_squad_collapsed = not _squad_collapsed
	_squad_scroll.visible = not _squad_collapsed
	_squad_mini_lbl.visible = _squad_collapsed
	_squad_toggle_btn.text = "展开 ▶" if _squad_collapsed else "收起 ◀"
	_squad_drawer_panel.size = Vector2(184, 72) if _squad_collapsed else Vector2(216, 316)

func _select_squad(uid: String) -> void:
	_selected_squad_id = uid
	_canvas.selected_squad_tag = uid
	if _all_squad_btn != null:
		InkTheme.apply_button_variant(_all_squad_btn, "gold" if uid == "all" else "default")
	for k in _squad_cards:
		var c: Button = _squad_cards[k]
		InkTheme.apply_button_variant(c, "gold" if k == uid else "parchment")

func _highlight_stance_btn(st: String) -> void:
	var labels := {"engage": "御敌突进", "hold": "结阵固守", "volley": "御剑游斗"}
	for k in _stance_btns:
		var b: Button = _stance_btns[k]
		InkTheme.apply_button_variant(b, "primary" if k == st else "default")
		b.text = ("▶ " + labels[k]) if k == st else labels[k]

func _set_phase(p: String) -> void:
	_phase = p
	_canvas.phase = p
	_deploy_panel.visible = (p == "deploy")
	_start_btn.visible = (p == "deploy")
	_bottom_orders.visible = (p == "combat")
	_skill_bar_panel.visible = (p == "combat")
	_squad_drawer_panel.visible = (p == "combat")
	_stance_box.visible = (p == "combat")
	_combat_array_box.visible = (p == "combat")
	_order_box.visible = (p == "combat")
	if p != "combat":
		_hide_skill_detail()
	var aname = str(GameState.ARRAY_DEFS.get(_active_array, {}).get("name", "古阵"))
	var mod_id = str(_enemy_group.get("tower_mod", ""))
	var mod_txt := ""
	if mod_id != "" and GameState.TOWER_MODIFIERS.has(mod_id):
		mod_txt = " 法则:%s" % GameState.TOWER_MODIFIERS[mod_id].name
	_status_lbl.text = (
		"战前布阵中 (%s%s) 拖曳布位，就绪后开启斗法" % [aname, mod_txt]
		if p == "deploy"
		else "斗法中 (%s%s) 点地移军 | Q/W/E神通 | F绝技 | G红颜 | Tab切队" % [aname, mod_txt]
	)

func _set_stance(st: String) -> void:
	for u in _canvas.units:
		if u.team == "ally" and (_selected_squad_id == "all" or u.unit_id == _selected_squad_id):
			u.stance = st
	_highlight_stance_btn(st)
	_push_log("姿态切换：%s" % ("御敌突进" if st == "engage" else ("结阵固守" if st == "hold" else "御剑游斗")))

func _on_ground_dragged(pos: Vector2) -> void:
	if _phase == "deploy":
		_place_selected_at(pos, false)

func _on_ground_clicked(pos: Vector2) -> void:
	if _phase == "deploy":
		_place_selected_at(pos, true)
	elif _phase == "combat":
		var n := 0
		for u in _canvas.units:
			if u.alive and u.team == "ally" and (_selected_squad_id == "all" or u.unit_id == _selected_squad_id):
				n += 1
				var off := Vector2(-float(int((n - 1) / 4)) * 24.0, float((n - 1) % 4 - 1.5) * 30.0)
				u.move_target = Vector2(clampf(pos.x + off.x, 45.0, 1235.0), clampf(pos.y + off.y, 110.0, 580.0))
				u.move_timer = 3.5
		_canvas.move_order_pos = pos
		_canvas.move_order_timer = 2.2
		_canvas.ripples.append({"pos": pos, "age": 0.0, "life": 0.45, "color": InkTheme.JADE_LIGHT})
		AudioMgr.play_sfx("ui_click", -8.0, 0.06)

func _place_selected_at(pos: Vector2, with_ripple: bool) -> void:
	var target_x := clampf(pos.x, 300.0, 580.0)
	var target_y := clampf(pos.y, 120.0, 560.0)
	var n := 0
	for u in _canvas.units:
		if u.team == "ally" and (_selected_squad_id == "all" or u.unit_id == _selected_squad_id):
			n += 1
			var off := Vector2(-float(int((n - 1) / 4)) * 28.0, float((n - 1) % 4 - 1.5) * 40.0)
			u.pos = Vector2(clampf(target_x + off.x, 285, 610), clampf(target_y + off.y, 110, 575))
			u.slot = u.pos
	if with_ripple:
		_canvas.ripples.append({"pos": Vector2(target_x, target_y), "age": 0.0, "life": 0.5, "color": InkTheme.GOLD})

func _apply_formation(aid: String) -> void:
	_active_array = aid
	_canvas.active_array = aid
	for k in _form_btns:
		var fb: Button = _form_btns[k]
		var adef: Dictionary = GameState.ARRAY_DEFS[k]
		InkTheme.apply_button_variant(fb, "gold" if k == aid else "default")
		fb.text = ("▶ " + adef.name) if k == aid else adef.name
	for k in _combat_arr_btns:
		var cb: Button = _combat_arr_btns[k]
		InkTheme.apply_button_variant(cb, "gold" if k == aid else "default")
	var cur_def: Dictionary = GameState.ARRAY_DEFS[aid]
	_canvas.array_switch_timer = 0.65
	_canvas.array_switch_name = str(cur_def.short)
	if _phase == "combat":
		AudioMgr.play_sfx("edict_turtle", -7.0, 0.05)
		_push_log("变阵【%s】！" % cur_def.name)
	if _array_desc_lbl != null:
		_array_desc_lbl.text = "【%s】\n%s" % [cur_def.name, cur_def.desc]
	if _phase == "combat":
		return

	var n := 0
	for u in _canvas.units:
		if u.team == "ally" and (_selected_squad_id == "all" or u.unit_id == _selected_squad_id):
			n += 1
			var idx := n - 1
			if aid == "xuangui":
				var x_off := 495.0 if u.role == "tank" else (415.0 if u.role == "melee" else 340.0)
				u.pos = Vector2(x_off - float(int(idx / 6)) * 24.0, 200.0 + float(idx % 6) * 46.0)
			elif aid == "qinglian":
				var ang := float(idx) * 0.65
				var rad := 42.0 + float(int(idx / 6)) * 46.0
				u.pos = Vector2(410.0 + cos(ang) * rad, 340.0 + sin(ang) * rad * 1.15)
			elif aid == "bagua":
				u.pos = Vector2(400.0 - float(int(idx / 6)) * 38.0, 175.0 + float(idx % 6) * 54.0)
			elif aid == "wuxing":
				u.pos = Vector2(320.0 + float(idx % 4) * 62.0, 165.0 + float(int(idx / 4)) * 88.0)
			else: # pojun
				var row := float(idx % 5) - 2.0
				u.pos = Vector2(490.0 - absf(row) * 34.0 - float(int(idx / 5)) * 28.0, 340.0 + row * 46.0)
			u.slot = u.pos

func _refresh_battle_order() -> void:
	var names: Dictionary = {"charge": "全军冲锋", "hold": "结阵固守", "follow": "跟随掌门", "focus_boss": "集火敌酋"}
	_order_label.text = "军令：" + str(names[_battle_order])
	for key in _order_buttons:
		var button: Button = _order_buttons[key]
		button.modulate = Color("#f5d275") if key == _battle_order else Color.WHITE

func _set_battle_order(order: String) -> void:
	if _phase != "combat":
		return
	_battle_order = order
	for u in _canvas.units:
		if u.team == "ally" and not u.is_leader:
			u.order = ""
			u.move_timer = 0.0
			if order == "hold":
				u["order_anchor"] = u.pos
	_refresh_battle_order()
	_push_log(_order_label.text + "！")
	AudioMgr.play_sfx("ui_click", -8.0, 0.06)

func _issue_order(order: String) -> void:
	for u in _canvas.units:
		if u.team == "ally" and (_selected_squad_id == "all" or u.unit_id == _selected_squad_id):
			u.order = order
			u.move_timer = 0.0
	var names := {"rush": "御风急行", "march": "结阵推进", "guard": "护卫掌门", "retreat": "鸣金撤退"}
	_push_log("传令：%s！" % names.get(order, order))

func _cast_edict(eid: String) -> void:
	if _phase != "combat":
		return
	var tb := GameState.get_tower_bonuses()
	var cost: float = float(EDICT_COSTS.get(eid, 30.0)) * (1.0 - float(tb.get("mana_cost_disc", 0.0)))
	if _mana < cost:
		_push_log("宗门灵力不足（需 %d）" % int(round(cost)))
		return
	var enemies := _get_alive_team("enemy")
	if enemies.is_empty():
		return
	_mana = maxf(0.0, _mana - cost)
	var bty := GameState.get_active_beauty_bonuses()
	var res := GameState.get_build_resonances()
	var spell_mult = (1.15 if GameState.spirit_root.id == "fire" else 1.0) * (1.0 + float(bty.get("spell_pct", 0.0)) + float(res.get("spell_pct", 0.0)) + float(tb.get("spell_pct", 0.0)))
	if str(_enemy_group.get("tower_mod", "")) == "frost_mire":
		spell_mult *= 1.25
	if eid == "rain":
		var dmg = 52.0 * (1.0 + float(GameState.spell_levels.get("arrow_rain", 0)) * 0.18) * spell_mult
		for i in range(mini(8, enemies.size())):
			var t = enemies[randi() % enemies.size()]
			_canvas.sky_swords.append({"pos": t.pos, "age": 0.0, "life": 0.45, "color": Color("#8ce0ff")})
			_apply_damage(t, dmg, null, true)
		_canvas.edict_fx.append({"kind": "rain", "pos": Vector2(640, 360), "age": 0.0, "life": 0.4})
		_canvas.add_trauma(0.45)
		_hitstop_timer = maxf(_hitstop_timer, 0.05)
		AudioMgr.play_sfx("edict_rain", -4.0, 0.03)
		_push_log("神通【万剑齐发】落剑敌阵！")
	elif eid == "turtle":
		_canvas.shield_aura_time = 5.0
		_canvas.ripples.append({"pos": Vector2(460, 340), "age": 0.0, "life": 0.7, "color": InkTheme.JADE_LIGHT})
		_canvas.edict_fx.append({"kind": "turtle", "pos": Vector2(460, 340), "age": 0.0, "life": 0.9})
		AudioMgr.play_sfx("edict_turtle", -4.0, 0.02)
		_push_log("神通【玄龟固阵】全军罡气护体！")
	elif eid == "five":
		var center: Vector2 = enemies[0].pos
		var dmg = 74.0 * (1.0 + float(GameState.spell_levels.get("five_elements", 0)) * 0.20) * spell_mult
		for c in [Color("#e8c55a"), Color("#6ac98e"), Color("#6cbde8"), Color("#e85d46")]:
			_canvas.sky_swords.append({"pos": center + Vector2(randf_range(-40, 40), randf_range(-30, 30)), "age": 0.0, "life": 0.48, "color": c, "kind": "thunder"})
		for e in enemies:
			if e.pos.distance_to(center) < 130.0:
				_apply_damage(e, dmg, null, true)
		_canvas.edict_fx.append({"kind": "five", "pos": center, "age": 0.0, "life": 0.85})
		_canvas.flares.append({"pos": center, "radius": 96.0, "age": 0.0, "life": 0.42, "color": Color("#ffe885")})
		_canvas.shockwaves.append({"pos": center, "radius": 165.0, "age": 0.0, "life": 0.46, "color": Color("#e85d46")})
		_canvas.focus_camera(center, 1.13, 0.34)
		_canvas.add_trauma(0.62)
		_hitstop_timer = maxf(_hitstop_timer, 0.065)
		AudioMgr.play_sfx("edict_five", -4.0, 0.03)
		_push_log("神通【五行天雷】雷火轰鸣！")
	if float(tb.get("extra_thunder", 0.0)) > 0.0 and not enemies.is_empty():
		var lt = enemies[randi() % enemies.size()]
		_canvas.sky_swords.append({"pos": lt.pos, "age": 0.0, "life": 0.4, "color": Color("#e0bc75")})
		_apply_damage(lt, 60.0 * spell_mult, null, true)

func _cast_leader_skill() -> void:
	if _phase != "combat" or _leader_skill_cd > 0.0:
		return
	var leader: Dictionary = {}
	for u in _canvas.units:
		if u.alive and u.is_leader:
			leader = u
			break
	var enemies := _get_alive_team("enemy")
	if leader.is_empty() or enemies.is_empty():
		return
	var best_e: Dictionary = enemies[0]
	var best_d := 999999.0
	for e in enemies:
		var d: float = leader.pos.distance_to(e.pos)
		if d < best_d:
			best_d = d
			best_e = e
	var tb := GameState.get_tower_bonuses()
	_leader_skill_cd = 14.0 * (1.0 - float(tb.get("leader_boost", 0.0)))
	var is_jade: bool = (GameState.equipped.get("weapon", "") == "jade_sword")
	var sname := "碧霄贯虹剑" if is_jade else "青锋破月斩"
	var dmg = float(leader.atk) * (2.65 if is_jade else 2.25) * (1.0 + float(tb.get("leader_boost", 0.0)))
	_canvas.edict_fx.append({"kind": "leader_slash", "start": leader.pos, "pos": best_e.pos, "age": 0.0, "life": 0.48})
	_canvas.flares.append({"pos": best_e.pos, "radius": 110.0, "age": 0.0, "life": 0.42, "color": Color("#fff3b8")})
	_canvas.shockwaves.append({"pos": best_e.pos, "radius": 150.0, "age": 0.0, "life": 0.44, "color": InkTheme.GOLD_BRIGHT})
	_canvas.focus_camera(best_e.pos, 1.15, 0.38)
	_canvas.flash_alpha = 0.24
	_canvas.flash_color = Color("#fff3b8")
	_canvas.add_trauma(0.56)
	_hitstop_timer = maxf(_hitstop_timer, 0.06)
	AudioMgr.play_sfx("hit_crit", -2.0, 0.04)
	for e in enemies:
		if e.pos.distance_to(best_e.pos) <= 125.0:
			_apply_damage(e, dmg, leader, true, false)
	_push_log("掌门绝技【%s】剑气贯空！" % sname)

func _cast_beauty_skill() -> void:
	if _phase != "combat" or _beauty_skill_cd > 0.0:
		return
	var bdef := GameState.get_active_beauty_def()
	var bid := str(bdef.id)
	if not bool(GameState.get_beauty_state(bid).get("unlocked", false)):
		_push_log("尚未结缘主护道仙侣")
		return
	var tb := GameState.get_tower_bonuses()
	_beauty_skill_cd = 18.0 * (1.0 - float(tb.get("beauty_boost", 0.0)))
	var mult = 1.0 + float(tb.get("beauty_boost", 0.0))
	var enemies := _get_alive_team("enemy")
	var allies := _get_alive_team("ally")
	AudioMgr.play_sfx("beauty_chime", -3.0, 0.03)
	_canvas.add_trauma(0.42)
	_hitstop_timer = maxf(_hitstop_timer, 0.05)

	if bid == "su_qingli":
		_canvas.edict_fx.append({"kind": "beauty_aura", "pos": Vector2(760, 350), "age": 0.0, "life": 0.72, "color": Color("#8ce0ff")})
		_canvas.flares.append({"pos": Vector2(760, 350), "radius": 120.0, "age": 0.0, "life": 0.50, "color": Color("#9cdcf2")})
		_canvas.shockwaves.append({"pos": Vector2(760, 350), "radius": 220.0, "age": 0.0, "life": 0.55, "color": Color("#8ce0ff")})
		_canvas.focus_camera(Vector2(760, 350), 1.13, 0.38)
		_canvas.flash_alpha = 0.26
		_canvas.flash_color = Color("#9cdcf2")
		for e in enemies:
			_canvas.sky_swords.append({"pos": e.pos, "age": 0.0, "life": 0.45, "color": Color("#9cdcf2")})
			e["slow_timer"] = 3.0
			_apply_damage(e, 72.0 * mult, null, true)
	elif bid == "yun_zhi":
		_canvas.edict_fx.append({"kind": "beauty_aura", "pos": Vector2(440, 350), "age": 0.0, "life": 0.72, "color": Color("#76d4b3")})
		_canvas.flash_alpha = 0.22
		_canvas.flash_color = Color("#76d4b3")
		for a in allies:
			a.hp = mini(int(a.max_hp), int(a.hp) + int(float(a.max_hp) * 0.22 * mult))
			_spawn_burst(a.pos, Color("#76d4b3"), 5, 45.0)
	elif bid == "lin_wanzhao":
		_canvas.edict_fx.append({"kind": "beauty_aura", "pos": Vector2(720, 350), "age": 0.0, "life": 0.72, "color": Color("#e0bc75")})
		_canvas.flash_alpha = 0.24
		_canvas.flash_color = Color("#e0bc75")
		_mana = minf(100.0, _mana + 35.0 * mult)
		for e in enemies:
			e["stun_timer"] = 2.2 * mult
			_apply_damage(e, 40.0 * mult, null, false)
	else:
		_canvas.edict_fx.append({"kind": "beauty_aura", "pos": Vector2(780, 350), "age": 0.0, "life": 0.72, "color": Color("#f06e62")})
		_canvas.flash_alpha = 0.26
		_canvas.flash_color = Color("#f06e62")
		for e in enemies:
			e["burn_stacks"] = int(e.get("burn_stacks", 0)) + 2
			_apply_damage(e, 85.0 * mult, null, true)
	_push_log("红颜同心援护【%s %s】！" % [bdef.name, bdef.skill_name])

func _push_log(msg: String) -> void:
	_battle_logs.append(msg)
	if _battle_logs.size() > 4:
		_battle_logs.pop_front()
	_log_lbl.text = "\n".join(_battle_logs)

func _process(delta: float) -> void:
	_canvas.shield_aura_time = maxf(0.0, _canvas.shield_aura_time - delta)
	_step_vfx(delta)

	if _phase == "combat" and not _paused:
		if _hitstop_timer > 0.0:
			_hitstop_timer = maxf(0.0, _hitstop_timer - delta)
		else:
			var dt := minf(delta, 0.08) * _speed
			_canvas.elapsed += dt
			_leader_skill_cd = maxf(0.0, _leader_skill_cd - dt)
			_beauty_skill_cd = maxf(0.0, _beauty_skill_cd - dt)
			var dh := GameState.get_dao_heart_buff()
			var lin := GameState.get_lineage_bonuses()
			var bty := GameState.get_active_beauty_bonuses()
			var res := GameState.get_build_resonances()
			var tb := GameState.get_tower_bonuses()
			var tsyn := GameState.get_tower_synergies()
			var tower_mod = str(_enemy_group.get("tower_mod", ""))
			var mod_mana_mult := 2.0 if tower_mod == "spirit_surge" else 1.0
			var mana_regen = 6.5 * float(dh.mana_mult) * float(GameState.spirit_root.get("mana_regen_mult", 1.0)) * (1.0 + float(GameState.spell_levels.get("vein_master", 0)) * 0.14 + float(GameState.spell_levels.get("arrow_rain", 0)) * 0.08 + float(lin.get("mana_pct", 0.0)) + float(bty.get("mana_pct", 0.0)) + float(res.get("mana_pct", 0.0)) + float(tb.get("mana_pct", 0.0)) + float(tsyn.get("mana_pct", 0.0))) * mod_mana_mult
			_mana = minf(100.0, _mana + mana_regen * dt)
			if tower_mod == "thunder_domain":
				_tower_thunder_t -= dt
				if _tower_thunder_t <= 0.0:
					_tower_thunder_t = 5.0
					var ens := _get_alive_team("enemy")
					if not ens.is_empty():
						var tgt = ens[randi() % ens.size()]
						_canvas.sky_swords.append({"pos": tgt.pos, "age": 0.0, "life": 0.45, "color": Color("#c998ff"), "kind": "thunder"})
						_apply_damage(tgt, 68.0, null, true)
						_push_log("天雷劫域劈落劫雷！")
			_step_combat(dt)
	_update_edict_labels()
	_update_hud_numbers(delta)
	if _hold_skill_id != "" and not _hold_detail_shown:
		_hold_skill_time += delta
		if _hold_skill_time >= 0.35:
			_hold_detail_shown = true
			_show_skill_detail(_hold_skill_id)
	_canvas.queue_redraw()

func _on_skill_btn_down(sid: String) -> void:
	_hold_skill_id = sid
	_hold_skill_time = 0.0
	_hold_detail_shown = false

func _on_skill_btn_up(sid: String) -> void:
	var was_shown := _hold_detail_shown
	var was_id := _hold_skill_id
	_hold_skill_id = ""
	_hold_skill_time = 0.0
	_hold_detail_shown = false
	_hide_skill_detail()
	if not was_shown and was_id == sid:
		if sid in ["rain", "turtle", "five"]:
			_cast_edict(sid)
		elif sid == "leader":
			_cast_leader_skill()
		elif sid == "beauty":
			_cast_beauty_skill()

func _on_skill_btn_exit(sid: String) -> void:
	if _hold_skill_id == sid:
		_hold_skill_id = ""
		_hold_skill_time = 0.0
		_hold_detail_shown = false
		_hide_skill_detail()

func _show_skill_detail(sid: String) -> void:
	var tb := GameState.get_tower_bonuses()
	var cost_mult = 1.0 - float(tb.get("mana_cost_disc", 0.0))
	var icon_key := "skill_rain"
	var title_txt := ""
	var cost_txt := ""
	var desc_txt := ""
	match sid:
		"rain":
			icon_key = "skill_rain"
			title_txt = "万剑齐发 (快捷键 Q)"
			cost_txt = "灵力消耗：%d   当前宗门灵力：%d / 100" % [int(round(35.0 * cost_mult)), int(_mana)]
			desc_txt = "御剑召出八柄青霜飞剑贯穿敌阵，对大范围妖敌造成重创与击退效果。修习【万剑剑意】可大幅提高威力。（松开即关闭详情）"
		"turtle":
			icon_key = "skill_turtle"
			title_txt = "玄龟固阵 (快捷键 W)"
			cost_txt = "灵力消耗：%d   当前宗门灵力：%d / 100" % [int(round(25.0 * cost_mult)), int(_mana)]
			desc_txt = "催动山门护阵玄龟灵印，为全军弟子恢复气血、施加护体灵盾并稳固道心。（松开即关闭详情）"
		"five":
			icon_key = "skill_thunder"
			title_txt = "五行天雷 (快捷键 E)"
			cost_txt = "灵力消耗：%d   当前宗门灵力：%d / 100" % [int(round(45.0 * cost_mult)), int(_mana)]
			desc_txt = "引九霄紫雷降临敌方核心区域，附带定身麻痹与大范围雷火灼烧破防。（松开即关闭详情）"
		"leader":
			icon_key = "skill_leader"
			var is_jade: bool = (GameState.equipped.get("weapon", "") == "jade_sword")
			var sname := "碧霄贯虹剑" if is_jade else "青锋破月斩"
			title_txt = "掌门绝技 %s (快捷键 F)" % sname
			cost_txt = "无灵力消耗   冷却时间：%ds" % int(round(14.0 * (1.0 - float(tb.get("leader_boost", 0.0)))))
			desc_txt = "掌门御剑跃斩敌阵最强者，附带横扫范围暴击剑气；装备【碧霄灵剑】后威力进一步飞升。（松开即关闭详情）"
		"beauty":
			icon_key = "skill_beauty"
			var bdef := GameState.get_active_beauty_def()
			title_txt = "红颜同心援护 %s (快捷键 G)" % str(bdef.skill_name)
			cost_txt = "无灵力消耗   冷却时间：%ds   主护道：%s" % [int(round(18.0 * (1.0 - float(tb.get("beauty_boost", 0.0))))), str(bdef.name)]
			desc_txt = "%s（松开即关闭详情）" % str(bdef.skill_desc)
	_detail_icon.texture = PixelArtGen.get_icon_texture(icon_key)
	_detail_title.text = title_txt
	_detail_cost.text = cost_txt
	_detail_desc.text = desc_txt
	_skill_detail_panel.visible = true

func _hide_skill_detail() -> void:
	if _skill_detail_panel != null:
		_skill_detail_panel.visible = false

func _update_edict_labels() -> void:
	var tb := GameState.get_tower_bonuses()
	var cost_mult = 1.0 - float(tb.get("mana_cost_disc", 0.0))
	var specs = {"rain": ["万剑齐发 (Q)", 35.0 * cost_mult], "turtle": ["玄龟固阵 (W)", 25.0 * cost_mult], "five": ["五行天雷 (E)", 45.0 * cost_mult]}
	for k in _edict_btns:
		var btn: Button = _edict_btns[k]
		var cost: float = float(specs[k][1])
		var lack := int(ceil(cost - _mana))
		btn.text = ("%s\n消耗 %d 灵力" % [specs[k][0], int(round(cost))]) if lack <= 0 else ("%s\n尚缺 %d 灵力" % [specs[k][0], lack])
		btn.modulate = Color.WHITE if lack <= 0 else Color(0.62, 0.64, 0.68, 0.90)
	if _leader_skill_btn != null:
		var sname = "碧霄贯虹剑" if GameState.equipped.get("weapon", "") == "jade_sword" else "青锋破月斩"
		_leader_skill_btn.text = ("%s (F)\n无消耗 可施放" % sname) if _leader_skill_cd <= 0.0 else ("%s (F)\n冷却 %d 秒" % [sname, int(ceil(_leader_skill_cd))])
		_leader_skill_btn.modulate = Color.WHITE if _leader_skill_cd <= 0.0 else Color(0.62, 0.64, 0.68, 0.90)
	if _beauty_skill_btn != null:
		var bdef := GameState.get_active_beauty_def()
		_beauty_skill_btn.text = ("%s (G)\n红颜同心援护" % bdef.skill_name) if _beauty_skill_cd <= 0.0 else ("%s (G)\n冷却 %d 秒" % [bdef.skill_name, int(ceil(_beauty_skill_cd))])
		_beauty_skill_btn.modulate = Color.WHITE if _beauty_skill_cd <= 0.0 else Color(0.62, 0.64, 0.68, 0.90)

func _get_alive_team(team: String) -> Array[Dictionary]:
	var arr: Array[Dictionary] = []
	for u in _canvas.units:
		if u.alive and u.team == team:
			arr.append(u)
	return arr

func _step_combat(dt: float) -> void:
	var allies := _get_alive_team("ally")
	var enemies := _get_alive_team("enemy")
	if allies.is_empty() or enemies.is_empty():
		_finish_battle(not allies.is_empty())
		return

	if not _enemy_routed and _enemy_evil <= 0.0:
		_enemy_routed = true
		_push_log("敌阵妖煞涣散，溃不成军！")

	var leader_pos := Vector2(360, 340)
	for u in allies:
		if u.is_leader:
			leader_pos = u.pos
			break

	# 同阵营 Boids 轻量分离推力
	for team_list: Array[Dictionary] in [allies, enemies]:
		var cnt: int = team_list.size()
		for i in range(cnt):
			var a: Dictionary = team_list[i]
			for j in range(i + 1, cnt):
				var b: Dictionary = team_list[j]
				var diff: Vector2 = a.pos - b.pos
				var dist: float = diff.length()
				if dist > 0.1 and dist < 24.0:
					var push: Vector2 = diff.normalized() * (24.0 - dist) * 0.45 * minf(1.0, dt * 8.0)
					a.pos += push
					b.pos -= push

	for u in _canvas.units:
		if not u.alive:
			continue
		u.anim_time += dt
		u.cooldown = maxf(0.0, float(u.cooldown) - dt)
		u.attack_anim = maxf(0.0, float(u.attack_anim) - dt)
		u.hit_flash = maxf(0.0, float(u.hit_flash) - dt)
		u["shield_hit_flash"] = maxf(0.0, float(u.get("shield_hit_flash", 0.0)) - dt)
		u.slow_timer = maxf(0.0, float(u.get("slow_timer", 0.0)) - dt)
		u.stun_timer = maxf(0.0, float(u.get("stun_timer", 0.0)) - dt)
		u.knock = u.knock.lerp(Vector2.ZERO, minf(1.0, dt * 14.0))
		u.squash = u.squash.lerp(Vector2.ONE, minf(1.0, dt * 14.0))
		u.tilt = lerpf(float(u.tilt), 0.0, minf(1.0, dt * 12.0))
		u.hp_trail = lerpf(float(u.hp_trail), float(u.hp), minf(1.0, dt * 5.5))
		u.moving = false
		if float(u.get("stun_timer", 0.0)) > 0.0:
			continue

		if u.role == "boss":
			if bool(u.boss_charging):
				u.boss_charge_t = float(u.boss_charge_t) - dt
				if float(u.boss_charge_t) <= 0.0:
					u.boss_charging = false
					_trigger_boss_skill(u, allies)
				continue
			else:
				u.boss_cd = float(u.boss_cd) - dt
				if float(u.boss_cd) <= 0.0 and not allies.is_empty():
					u.boss_cd = 6.0
					u.boss_charging = true
					u.boss_charge_t = 1.0
					var c_pos: Vector2 = allies[randi() % allies.size()].pos
					u.boss_charge_pos = c_pos
					_canvas.telegraphs.append({"pos": c_pos, "radius": 115.0, "age": 0.0, "life": 1.0})
					AudioMgr.play_sfx("boss_warn", -4.0, 0.05)
					_push_log("黑水玄蛟蓄力黑水翻江，速开玄龟固阵！")
					continue

		if u.team == "enemy" and u.unit_id == "ancient_golem":
			if bool(u.get("elite_charging", false)):
				u.boss_charge_t = float(u.boss_charge_t) - dt
				if float(u.boss_charge_t) <= 0.0:
					u.elite_charging = false
					var c_pos: Vector2 = u.boss_charge_pos
					_canvas.ripples.append({"pos": c_pos, "age": 0.0, "life": 0.55, "color": Color("#ff6b5e")})
					_canvas.add_trauma(0.35)
					AudioMgr.play_sfx("edict_five", -6.0, 0.05)
					for a in allies:
						if a.alive and a.pos.distance_to(c_pos) <= 92.0:
							_apply_damage(a, float(u.atk) * 1.4, u, true, false)
				continue
			elif not bool(u.get("elite_used", false)) and float(u.hp) < float(u.max_hp) * 0.65 and not allies.is_empty() and _canvas.telegraphs.size() == 0:
				u.elite_used = true
				u.elite_charging = true
				u.boss_charge_t = 0.85
				var c_pos: Vector2 = allies[randi() % allies.size()].pos
				u.boss_charge_pos = c_pos
				_canvas.telegraphs.append({"pos": c_pos, "radius": 92.0, "age": 0.0, "life": 0.85})
				AudioMgr.play_sfx("boss_warn", -7.0, 0.06)
				_push_log("%s蓄力震地重击，注意规避红圈！" % u.name)
				continue

		if u.team == "ally" and u.is_leader and u.order == "retreat":
			_move_unit(u, Vector2(40, u.pos.y), float(u.speed) * 1.15 * dt)
			continue

		if u.team == "ally" and u.is_leader and float(u.move_timer) > 0.0:
			u.move_timer = float(u.move_timer) - dt
			if u.pos.distance_to(u.move_target) > 8.0:
				_move_unit(u, u.move_target, float(u.speed) * 1.12 * dt)
				continue
			else:
				u.move_timer = 0.0

		var targets := enemies if u.team == "ally" else allies
		var best_t: Dictionary = {}
		var best_d := 999999.0
		for t in targets:
			var d: float = u.pos.distance_to(t.pos)
			if u.team == "ally" and not u.is_leader:
				if _battle_order == "focus_boss":
					d = -float(t.max_hp) - (1000000.0 if t.role == "boss" or bool(t.get("is_boss", false)) else 0.0)
				elif _battle_order == "follow":
					d = t.pos.distance_to(leader_pos)
			elif t.role == "tank":
				d *= 0.72
			if d < best_d:
				best_d = d
				best_t = t

		if best_t.is_empty():
			continue
		best_d = u.pos.distance_to(best_t.pos)

		var eff_range: float = float(u.range)
		var eff_interval: float = float(u.interval)
		if u.team == "ally":
			if _active_array == "bagua" and (u.role == "sword" or u.role == "talisman"):
				eff_range += 18.0
			if _active_array == "qinglian" and (u.role == "sword" or u.is_leader):
				eff_interval /= 1.15
			if u.stance == "volley" and (u.role == "sword" or u.role == "talisman"):
				eff_range *= 1.18
				eff_interval /= 1.12

		if u.team == "ally" and not u.is_leader and _battle_order == "hold" and u.pos.distance_to(u.get("order_anchor", u.pos)) > 45.0:
			_move_unit(u, u.get("order_anchor", u.pos), float(u.speed) * dt)
		elif u.team == "ally" and not u.is_leader and _battle_order == "follow" and u.pos.distance_to(leader_pos) > 130.0:
			_move_unit(u, leader_pos, float(u.speed) * dt)
		elif u.team == "ally" and u.is_leader and u.order == "guard" and not u.is_leader and u.pos.distance_to(leader_pos) > 130.0:
			_move_unit(u, leader_pos + Vector2(randf_range(-40, 40), randf_range(-40, 40)), float(u.speed) * dt)
		elif u.team == "ally" and u.is_leader and u.stance == "volley" and (u.role == "sword" or u.role == "talisman") and best_d < 75.0 and u.pos.x > 90.0:
			var away_dir: Vector2 = (u.pos - best_t.pos).normalized()
			_move_unit(u, u.pos + away_dir * 60.0, float(u.speed) * 0.9 * dt)
			if u.cooldown <= 0.0 and best_d <= eff_range:
				u.cooldown = eff_interval
				u.attack_anim = 0.2
				_perform_attack(u, best_t, targets)
		elif best_d <= eff_range:
			u.facing = 1 if best_t.pos.x >= u.pos.x else -1
			if float(u.cooldown) <= 0.0:
				u.cooldown = eff_interval
				u.attack_anim = 0.2
				_perform_attack(u, best_t, targets)
		elif u.team == "ally" and ((not u.is_leader and (_battle_order == "hold" or (_battle_order == "follow" and best_t.pos.distance_to(leader_pos) > 160.0))) or (u.is_leader and u.stance == "hold")):
			pass
		else:
			var spd: float = float(u.speed)
			if u.team == "ally":
				if not u.is_leader and _battle_order == "charge":
					spd *= 1.22
				if _ally_heart >= 80.0:
					spd *= 1.08
				if u.order == "rush":
					spd *= 1.38
			elif _enemy_routed and u.role != "boss" and u.pos.x < 1120.0:
				_move_unit(u, Vector2(1180.0, u.pos.y), spd * 0.85 * dt)
				continue
			_move_unit(u, best_t.pos, spd * dt)

func _trigger_boss_skill(boss: Dictionary, allies: Array[Dictionary]) -> void:
	var c_pos: Vector2 = boss.boss_charge_pos
	var raw := float(boss.atk) * 1.45
	if _active_array == "wuxing":
		raw *= 0.70
	_canvas.ripples.append({"pos": c_pos, "age": 0.0, "life": 0.65, "color": Color("#ff5b4d")})
	_spawn_burst(c_pos, Color("#3a6978"), 18, 90.0)
	_canvas.add_trauma(0.62)
	_hitstop_timer = maxf(_hitstop_timer, 0.065)
	AudioMgr.play_sfx("edict_five", -4.0, 0.06)
	for a in allies:
		if a.alive and a.pos.distance_to(c_pos) <= 115.0:
			_apply_damage(a, raw, boss, true, false)
			a.knock += (a.pos - c_pos).normalized() * 14.0

func _move_unit(u: Dictionary, target: Vector2, amount: float) -> void:
	var eff := amount
	if float(u.get("slow_timer", 0.0)) > 0.0:
		eff *= 0.65
	if str(_enemy_group.get("tower_mod", "")) == "frost_mire":
		eff *= 0.80
	var cur_pos: Vector2 = u.pos
	var diff: Vector2 = target - cur_pos
	var d: float = diff.length()
	if d > 1.0:
		u.pos += diff.normalized() * minf(d, eff)
		u.pos.x = clampf(u.pos.x, 36.0, 1244.0)
		u.pos.y = clampf(u.pos.y, 112.0, 582.0)
		u.moving = true
		if absf(diff.x) > 0.2:
			u.facing = 1 if diff.x >= 0.0 else -1

func _perform_attack(u: Dictionary, target: Dictionary, targets: Array[Dictionary]) -> void:
	var dmg := float(u.atk)
	var dh := GameState.get_dao_heart_buff()
	var bty := GameState.get_active_beauty_bonuses()
	var res := GameState.get_build_resonances()
	var tb := GameState.get_tower_bonuses()
	var tower_mod = str(_enemy_group.get("tower_mod", ""))
	if u.team == "ally":
		if not u.is_leader and _battle_order == "charge":
			dmg *= 1.12
		elif not u.is_leader and _battle_order == "focus_boss":
			dmg *= 1.15
		_mana = minf(100.0, _mana + 1.5)
		var tomb_lv = int(GameState.sect_halls.get("sword_tomb", 1))
		dmg *= 1.0 + float(tomb_lv - 1) * 0.06
		if u.role == "sword" or u.is_leader:
			dmg *= 1.0 + float(GameState.spell_levels.get("sword_art", 0)) * 0.10
			if _active_array == "qinglian":
				dmg *= 1.08
		elif u.role == "talisman":
			dmg *= 1.0 + float(GameState.spell_levels.get("talisman_art", 0)) * 0.12 + float(bty.get("spell_pct", 0.0)) + float(res.get("spell_pct", 0.0)) + float(tb.get("spell_pct", 0.0))
			if tower_mod == "frost_mire":
				dmg *= 1.25
		if _active_array == "bagua" and (u.role == "sword" or u.role == "talisman"):
			dmg *= 1.12
		if u.stance == "engage" and (u.role == "melee" or u.role == "tank"):
			dmg *= 1.10
		dmg *= float(dh.stat_mult)
	elif _enemy_routed:
		dmg *= 0.65

	u.squash = Vector2(1.22, 0.80)
	u.tilt = 0.14 * float(u.facing)

	var is_flank := false
	if (int(target.facing) > 0 and u.pos.x < target.pos.x - 10.0) or (int(target.facing) < 0 and u.pos.x > target.pos.x + 10.0):
		is_flank = true
		dmg *= 1.32

	var crit_chance = 0.15 + float(dh.crit_bonus) + float(GameState.spirit_root.get("crit_bonus", 0.0)) + float(bty.get("crit_bonus", 0.0)) + float(res.get("crit_bonus", 0.0)) + float(tb.get("crit_pair", 0.0))
	crit_chance += float(u.get("personal_crit", 0.0))
	if u.team == "ally" and (u.role == "sword" or u.is_leader):
		crit_chance += float(GameState.spell_levels.get("sword_crit", 0)) * 0.07
		if tower_mod == "sword_echo":
			crit_chance = minf(0.95, crit_chance * 2.0)
	if u.team == "ally" and _active_array == "pojun":
		crit_chance += 0.12
	var is_crit := (randf() < crit_chance) or is_flank
	if is_crit and not is_flank:
		var crit_mult = 1.5 + float(GameState.spell_levels.get("sword_crit", 0)) * 0.18 + (0.35 if float(tb.get("crit_pair", 0.0)) > 0.0 else 0.0)
		dmg *= crit_mult
	if u.team == "ally" and u.role == "talisman" and int(GameState.spell_levels.get("burn_curse", 0)) > 0:
		target["burn_stacks"] = mini(3, int(target.get("burn_stacks", 0)) + 1)
	if u.team == "ally" and float(tb.get("lifesteal", 0.0)) > 0.0:
		u.hp = mini(int(u.max_hp), int(u.hp) + int(dmg * float(tb.get("lifesteal", 0.0))))
	elif u.team == "enemy" and tower_mod == "blood_mist":
		u.hp = mini(int(u.max_hp), int(u.hp) + int(dmg * 0.15))

	if u.role == "sword" or u.role == "talisman":
		_canvas.projectiles.append({
			"start": u.pos, "target": target.pos, "age": 0.0, "life": 0.20,
			"kind": "talisman" if u.role == "talisman" else "sword", "team": u.team
		})
		AudioMgr.play_sfx("talisman_cast" if u.role == "talisman" else "sword_slash", -9.0, 0.10)
	else:
		var ang: float = (target.pos - u.pos).angle()
		var sc: Color = Color("#e86354") if u.team == "enemy" else Color("#d9f2ff")
		_canvas.slashes.append({"pos": u.pos.lerp(target.pos, 0.45), "angle": ang, "radius": 24.0, "age": 0.0, "life": 0.18, "color": sc})
		AudioMgr.play_sfx("sword_slash", -10.0, 0.12)

	_apply_damage(target, dmg, u, is_crit, is_flank)
	if u.role == "talisman":
		_spawn_burst(target.pos, Color("#f27e4b"), 7, 55.0)
		for e in targets:
			if e.id != target.id and e.alive and e.pos.distance_to(target.pos) < 55.0:
				_apply_damage(e, dmg * 0.4 / (1.15 if u.team == "ally" and not u.is_leader and _battle_order == "focus_boss" else 1.0), u, false, false)

func _spawn_burst(pos: Vector2, col: Color, count: int, spd: float) -> void:
	for i in range(count):
		var ang := randf() * TAU
		var v := Vector2(cos(ang), sin(ang)) * randf_range(spd * 0.4, spd)
		_canvas.particles.append({
			"pos": pos, "vel": v, "age": 0.0, "life": randf_range(0.22, 0.42),
			"color": col, "size": randf_range(2.5, 4.5)
		})

func _apply_damage(target: Dictionary, raw_dmg: float, source: Variant, is_crit: bool, is_flank: bool = false) -> void:
	if not target.alive:
		return
	var def_val := float(target.def)
	if target.team == "ally":
		if target.stance == "hold":
			def_val *= 1.20
	elif source != null and source.team == "ally" and _active_array == "pojun":
		def_val *= 0.85

	var mit := def_val / (def_val + 40.0)
	var dmg := maxf(2.0, raw_dmg * (1.0 - mit))
	if target.team == "ally":
		if not target.is_leader and _battle_order == "hold":
			dmg *= 0.75
		if _active_array == "xuangui":
			dmg *= 0.82
		if GameState.spirit_root.id == "earth":
			dmg *= 0.94
		if _canvas.shield_aura_time > 0.0:
			var red = 0.30 + float(GameState.spell_levels.get("turtle_array", 0)) * 0.06
			dmg *= (1.0 - minf(0.55, red))
	else:
		var burn_lv = int(GameState.spell_levels.get("burn_curse", 0))
		if int(target.get("burn_stacks", 0)) > 0 and burn_lv > 0:
			dmg *= (1.0 + float(burn_lv) * 0.12)

	var rem_dmg := dmg
	var sh: float = float(target.get("shield_hp", 0.0))
	if sh > 0.0:
		var absorbed := minf(sh, rem_dmg)
		target["shield_hp"] = sh - absorbed
		rem_dmg -= absorbed
		target["shield_hit_flash"] = 0.22
	elif target.team == "ally" and (target.stance == "hold" or _canvas.shield_aura_time > 0.0):
		target["shield_hit_flash"] = 0.18
	target.hp -= int(rem_dmg)
	if target.team == "ally" and source != null and source.alive:
		var th_v = float(GameState.get_tower_bonuses().get("thorns", 0.0))
		if th_v > 0.0:
			source.hp = maxi(1, int(source.hp) - int(dmg * th_v))
	target.hit_flash = 0.12
	target.squash = Vector2(0.82, 1.20)
	if is_crit:
		_canvas.add_trauma(0.26)
		_hitstop_timer = maxf(_hitstop_timer, 0.042)
		_spawn_burst(target.pos, InkTheme.GOLD_BRIGHT, 6, 70.0)
		_canvas.flares.append({"pos": target.pos, "radius": 38.0, "age": 0.0, "life": 0.24, "color": InkTheme.GOLD_BRIGHT})
		AudioMgr.play_sfx("hit_crit", -6.0, 0.08)
	else:
		_spawn_burst(target.pos, Color("#24292d"), 3, 42.0)
		AudioMgr.play_sfx("hit_light", -11.0, 0.10)

	if source != null:
		var push: Vector2 = (target.pos - source.pos).normalized() * (6.5 if is_crit else 3.5)
		target.knock = push
		if source.team == "ally" and _ally_stats_dmg.has(source.unit_id):
			_ally_stats_dmg[source.unit_id].dmg += int(dmg)
			var rid = str(source.get("roster_id", ""))
			if rid != "":
				_ally_roster_dmg[rid] = int(_ally_roster_dmg.get(rid, 0)) + int(dmg)
		elif source.team == "enemy" and _enemy_stats_dmg.has(source.unit_id):
			_enemy_stats_dmg[source.unit_id].dmg += int(dmg)

	var ft_pos: Vector2 = target.pos + Vector2(randf_range(-24, 24), randf_range(-44, -32))
	for existing in _canvas.floating_texts:
		if existing.pos.distance_to(ft_pos) < 34.0:
			ft_pos += Vector2(randf_range(-26, 26), -26.0)
	if _canvas.floating_texts.size() >= 12:
		_canvas.floating_texts.pop_front()
	_canvas.floating_texts.append({
		"pos": ft_pos,
		"vx": randf_range(-32.0, 32.0), "vy": -76.0 if is_crit else -56.0,
		"text": ("%d 侧背!" % int(dmg) if is_flank else ("%d!" % int(dmg) if is_crit else "%d" % int(dmg))),
		"age": 0.0, "life": 0.78,
		"color": Color("#ffe885") if is_crit else (Color("#ff8d80") if target.team == "ally" else Color("#fff6e5")),
		"size": 19 if is_crit else 15
	})

	if target.hp <= 0:
		target.hp = 0
		target.alive = false
		_canvas.dead_ghosts.append({"pos": target.pos, "role_key": "leader" if target.is_leader else target.unit_id, "is_boss": target.role == "boss", "age": 0.0, "life": 0.45})
		_spawn_burst(target.pos, Color("#1b1f24"), 10, 65.0)
		_canvas.add_trauma(0.18)
		AudioMgr.play_sfx("unit_death", -7.0, 0.08)
		if target.team == "ally":
			if not target.is_leader:
				_ally_losses_by_uid[target.unit_id] = int(_ally_losses_by_uid.get(target.unit_id, 0)) + 1
				var trid = str(target.get("roster_id", ""))
				if trid != "":
					_lost_roster_ids.append(trid)
			_ally_heart = maxf(0.0, _ally_heart - 4.0)
			if _ally_stats_dmg.has(target.unit_id):
				_ally_stats_dmg[target.unit_id].losses += 1
		else:
			_enemy_kills += 1
			var km = 8.0 + float(GameState.get_tower_bonuses().get("kill_mana", 0.0)) + (4.0 if str(_enemy_group.get("tower_mod", "")) == "blood_mist" else 0.0)
			_mana = minf(100.0, _mana + km)
			if is_flank:
				_flank_kills += 1
			_enemy_evil = maxf(0.0, _enemy_evil - 6.0)
			if _enemy_stats_dmg.has(target.unit_id):
				_enemy_stats_dmg[target.unit_id].losses += 1
			_push_log("斩杀敌修：%s 阵亡！" % target.name)

func _step_vfx(delta: float) -> void:
	for pt in _canvas.particles:
		pt.pos += pt.vel * delta
		pt.vel *= (1.0 - minf(1.0, delta * 4.5))
	for ft in _canvas.floating_texts:
		ft.pos.x += float(ft.get("vx", 0.0)) * delta
		ft.pos.y += float(ft.get("vy", -28.0)) * delta
		ft.vy = float(ft.get("vy", -28.0)) + 145.0 * delta

	for list in [
		_canvas.projectiles, _canvas.ripples, _canvas.floating_texts,
		_canvas.dead_ghosts, _canvas.sky_swords, _canvas.slashes,
		_canvas.particles, _canvas.telegraphs, _canvas.edict_fx,
		_canvas.flares, _canvas.shockwaves
	]:
		for i in range(list.size() - 1, -1, -1):
			list[i].age += delta
			if list[i].age >= list[i].life:
				list.remove_at(i)

func _update_hud_numbers(delta: float = 0.016) -> void:
	var a_cnt := _get_alive_team("ally").size()
	var e_cnt := _get_alive_team("enemy").size()
	_count_lbl.text = "我方 %d | 敌方 %d" % [a_cnt, e_cnt]
	_ally_heart_lbl.text = "道心 %d" % int(_ally_heart)
	_enemy_evil_lbl.text = "妖煞 %d" % int(_enemy_evil)
	_ally_bar.value = lerpf(_ally_bar.value, _ally_heart, minf(1.0, delta * 8.0))
	_enemy_bar.value = lerpf(_enemy_bar.value, _enemy_evil, minf(1.0, delta * 8.0))
	_mana_lbl.text = "宗门灵力 %d / 100" % int(_mana)
	_mana_bar.value = lerpf(_mana_bar.value, _mana, minf(1.0, delta * 10.0))

	var sum_alive := 0
	var sum_hp := 0.0
	var sum_max := 0.0
	for uid in _squad_cards:
		var alive_n := 0
		var total_hp := 0.0
		var max_hp: int = 0.0
		for u in _canvas.units:
			if u.team == "ally" and u.unit_id == uid:
				max_hp += float(u.max_hp)
				if u.alive:
					alive_n += 1
					total_hp += float(u.hp)
		sum_alive += alive_n
		sum_hp += total_hp
		sum_max += max_hp
		var pct := int((total_hp / maxf(1.0, max_hp)) * 100.0)
		var btn: Button = _squad_cards[uid]
		btn.text = "%s %d名\n气血 %d%%" % [GameState.UNIT_DEFS[uid].name, alive_n, pct]
	if _squad_mini_lbl != null:
		var sum_pct := int((sum_hp / maxf(1.0, sum_max)) * 100.0)
		_squad_mini_lbl.text = "全宗 %d名  总气血 %d%%" % [sum_alive, sum_pct]

func _finish_battle(won: bool) -> void:
	_set_phase("ended")
	AudioMgr.play_sfx("victory" if won else "defeat", -4.0, 0.0)
	var rewards: Dictionary = GameState.gain_battle_rewards(won, _enemy_group, _ally_losses_by_uid, _enemy_kills, _ally_roster_dmg, _lost_roster_ids)
	_show_summary_modal(won, rewards)

func _show_summary_modal(won: bool, rewards: Dictionary) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.06, 0.07, 0.86)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(120, 68)
	panel.size = Vector2(1040, 584)
	InkTheme.apply_ink_panel(panel, 18.0)
	dim.add_child(panel)
	InkTheme.animate_modal_open(panel, dim)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	var head := HBoxContainer.new()
	v.add_child(head)
	var title := Label.new()
	title.text = "战果详报 %s" % ("大获全胜" if won else "暂退重整")
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT if won else InkTheme.CINNABAR)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var loot := Label.new()
	loot.text = "灵石 %d (+%d)  |  修为灵气 +%d" % [GameState.spirit_stones, rewards.stones, rewards.qi]
	loot.add_theme_color_override("font_color", InkTheme.JADE_LIGHT)
	head.add_child(loot)

	var info := PanelContainer.new()
	InkTheme.apply_paper_panel(info, 12.0)
	v.add_child(info)
	var ilbl := Label.new()
	ilbl.add_theme_color_override("font_color", InkTheme.INK_DARK)
	ilbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	var loot_names: Array[String] = []
	for lid in rewards.loot:
		if GameState.ITEM_DEFS.has(lid):
			loot_names.append("%s ×1" % GameState.ITEM_DEFS[lid].name)
	ilbl.text = (
		"修为灵气 +%d  |  弟子历练 +%d/人  |  声望 +%d  |  侧背击破 %d\n"
		+ "战损统计：击溃敌修 %d  我方阵亡 %d  抢救重伤 %d 名\n"
		+ "缴获战利品：%s"
	) % [rewards.qi, rewards.squad_xp, rewards.rep, _flank_kills, rewards.kills, rewards.dead, rewards.rescued,
		("、".join(loot_names) if not loot_names.is_empty() else "无")]
	info.add_child(ilbl)


	var captives: Array = rewards.get("captives", [])
	if won and not captives.is_empty():
		var captive_scroll := ScrollContainer.new()
		captive_scroll.custom_minimum_size.y = 110
		captive_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(captive_scroll)
		var captive_list := VBoxContainer.new()
		captive_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		captive_scroll.add_child(captive_list)
		var captive_title := Label.new()
		captive_title.text = "战俘处置"
		captive_list.add_child(captive_title)
		for entry in captives:
			if not entry is Dictionary:
				continue
			var cap: Dictionary = entry
			var card := HBoxContainer.new()
			captive_list.add_child(card)
			var detail := Label.new()
			detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			detail.text = "%s  %s / %s  赎金估值 %s" % [str(cap.get("name", "未知")), str(cap.get("tier", cap.get("rank", "未知"))), str(cap.get("origin", "未知")), str(cap.get("ransom", cap.get("ransom_value", "未知")))]
			card.add_child(detail)
			var status := Label.new()
			status.text = "待处置" if GameState.has_method("resolve_battle_captive") else "处置功能暂不可用"
			card.add_child(status)
			var buttons: Array[Button] = []
			for choice in [["劝降入宗", "recruit"], ["押送索赎", "ransom"], ["放归积德", "release"]]:
				var button := Button.new()
				button.text = choice[0]
				button.disabled = not GameState.has_method("resolve_battle_captive")
				card.add_child(button)
				buttons.append(button)
				button.pressed.connect(func():
					for item in buttons:
						item.disabled = true
					var result: Variant = GameState.call("resolve_battle_captive", cap, choice[1])
					status.text = str(result) if result is String and not result.is_empty() else "已处置：" + str(choice[0])
				)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 12)
	v.add_child(cols)

	for side in [["我方战损与战功", _ally_stats_dmg], ["敌方战损与击溃", _enemy_stats_dmg]]:
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(box)
		var bv := VBoxContainer.new()
		box.add_child(bv)
		var bt := Label.new()
		bt.text = side[0]
		bt.add_theme_color_override("font_color", InkTheme.GOLD)
		bv.add_child(bt)
		for k in side[1]:
			var st: Dictionary = side[1][k]
			var row := Label.new()
			row.text = "%-10s  参战 %d  阵亡 %d  总伤害 %d" % [st.name, st.total, st.losses, st.dmg]
			bv.add_child(row)
		if side[0] == "我方战损与战功" and rewards.get("roster_contrib", []).size() > 0:
			bv.add_child(InkTheme.make_divider())
			var ct_lbl := Label.new()
			ct_lbl.text = "输出战功榜（按伤害占比获修为与功勋）："
			ct_lbl.add_theme_color_override("font_color", InkTheme.JADE_LIGHT)
			bv.add_child(ct_lbl)
			for rc in rewards.get("roster_contrib", []):
				var cr := InkTheme.make_rich(
					"[color=#e4be73]%s[/color]  输出占比 [color=#ff665c]%d%%[/color]  修为 [color=#6eb5a0]+%d[/color]  功勋 [color=#f2c96b]+%d[/color]" % [
						str(rc.name), int(rc.share_pct), int(rc.gain_qi), int(rc.gain_merit)
					], 13
				)
				bv.add_child(cr)

	var bot_row := HBoxContainer.new()
	bot_row.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(bot_row)
	if won and (int(rewards.get("stones", 0)) > 0 or int(rewards.get("qi", 0)) > 0):
		var ad_btn: Button = Button.new()
		ad_btn.text = "观仙影 战利品翻倍 (%d/%d)" % [GameState.get_ad_remaining("battle_double"), GameState.get_ad_limit("battle_double")]
		ad_btn.disabled = GameState.get_ad_remaining("battle_double") <= 0
		InkTheme.apply_button_variant(ad_btn, "gold")
		bot_row.add_child(ad_btn)
		ad_btn.pressed.connect(func():
			ad_btn.disabled = true
			AdMgr.show_rewarded("battle_double", func():
				var msg: String = GameState.claim_ad_battle_double(int(rewards.get("stones", 0)), int(rewards.get("qi", 0)))
				if is_instance_valid(ad_btn):
					ad_btn.text = "已享战利品翻倍"
				if is_instance_valid(ilbl):
					ilbl.text += "\n" + msg
			, func(err: String):
				if is_instance_valid(ad_btn):
					ad_btn.disabled = GameState.get_ad_remaining("battle_double") <= 0
				if is_instance_valid(ilbl):
					ilbl.text += "\n" + err
			)
		)
	var done_btn := Button.new()
	done_btn.text = "全收战利并返归九州"
	done_btn.custom_minimum_size = Vector2(240, 44)
	InkTheme.apply_button_variant(done_btn, "gold")
	InkTheme.bind_button_juice(done_btn)
	done_btn.pressed.connect(func():
		battle_finished.emit()
	)
	bot_row.add_child(done_btn)
