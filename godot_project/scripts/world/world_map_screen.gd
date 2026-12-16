extends Control
## 九州仙域大地图（单条青墨玉简HUD、4大核心入口、快捷打坐、差异化山门/坊市/灵脉据点）

signal back_to_title
signal enter_battle(enemy_group: Dictionary)
signal enter_tower
signal enter_city(settlement: Dictionary)

const EncounterDialogScript = preload("res://scripts/ui/encounter_dialog.gd")
const ManageModalsScript = preload("res://scripts/ui/manage_modals.gd")
const EventDialogScript = preload("res://scripts/ui/event_dialog.gd")
const StoryDialogScript = preload("res://scripts/ui/story_dialog.gd")

var _hud_name_lbl: Label
var _hud_stones_lbl: Label
var _hud_disc_lbl: Label
var _hud_heart_lbl: Label
var _hud_qi_lbl: Label
var _hud_bt_btn: Button
var _spells_btn: Button
var _task_content: VBoxContainer
var _task_toggle: Button
var _task_collapsed: bool = false
var _hud_time_lbl: Label
var _pause_btn: Button
var _s1_btn: Button
var _s2_btn: Button
var _camp_btn: Button
var _ad_gift_btn: Button
var _checkin_btn: Button
var _log_panel: PanelContainer
var _log_lbl: Label
var _modal_layer: Control
var _user_paused: bool = false
var _hud_tick_acc: float = 0.0

var _cam_offset := Vector2.ZERO
var _cam_zoom: float = 1.0
var _dragging: bool = false
var _map_tex: ImageTexture
var _clouds: Array[Dictionary] = []
var _encounter_cooldown: float = 0.0
var _event_cooldown: float = 0.0
var _travel_event_dist: float = 0.0
var _chase_enemy_id: String = ""
var _pulse_t: float = 0.0
var _spirit_orbs: Array[Dictionary] = []
var _pending_walk_settlement: Dictionary = {}
var _aid_btn: Button
var _chase_raid: bool = false

func _ready() -> void:
	if GameState.world_caravans.is_empty():
		GameState.init_world_caravans()
	var raid_result: Dictionary = {}
	if bool(GameState.vein_raid_event.get("battle_pending", false)):
		raid_result = GameState.resolve_vein_raid(GameState.last_battle_won)
	_map_tex = PixelArtGen.get_bg_texture("world_map_scroll")
	for i in range(7):
		_clouds.append({
			"pos": Vector2(randf_range(0, 1800), randf_range(80, 960)),
			"w": randf_range(160, 290), "spd": randf_range(7, 14)
		})
	for i in range(28):
		_spirit_orbs.append({
			"pos": Vector2(randf_range(60, 1740), randf_range(80, 1020)),
			"r": randf_range(1.8, 3.8), "spd": randf_range(5.0, 12.0), "phase": randf() * TAU
		})
	_cam_offset = Vector2(640, 360) - GameState.world_pos * _cam_zoom
	_clamp_camera()
	_build_hud()
	if not raid_result.is_empty():
		_log_lbl.text = str(raid_result.get("msg", "")) + ("，获得灵石 %d" % int(raid_result.get("stones", 0)) if GameState.last_battle_won else "")
		if GameState.last_battle_won:
			_show_toast(_log_lbl.text)
	GameState.state_changed.connect(_refresh_hud)
	InkTheme.settings_changed.connect(_on_settings_changed)
	_refresh_hud()
	if not GameState.tutorial_done:
		await get_tree().create_timer(0.25).timeout
		if is_inside_tree() and not GameState.tutorial_done:
			_show_tutorial_step(0)

func _exit_tree() -> void:
	if GameState.state_changed.is_connected(_refresh_hud):
		GameState.state_changed.disconnect(_refresh_hud)
	if InkTheme.settings_changed.is_connected(_on_settings_changed):
		InkTheme.settings_changed.disconnect(_on_settings_changed)

func _on_settings_changed() -> void:
	for lb in [_hud_name_lbl, _hud_stones_lbl, _hud_disc_lbl, _hud_heart_lbl, _hud_qi_lbl, _hud_time_lbl]:
		if lb != null:
			lb.add_theme_font_size_override("font_size", InkTheme.fs(14))
	if _log_lbl != null:
		_log_lbl.add_theme_font_size_override("font_size", InkTheme.fs(14))
	_refresh_hud()

func _screen_to_world(spos: Vector2) -> Vector2:
	return (spos - _cam_offset) / _cam_zoom

func _clamp_camera() -> void:
	var min_x := 1280.0 - 1800.0 * _cam_zoom
	var min_y := 720.0 - 1100.0 * _cam_zoom
	_cam_offset.x = clampf(_cam_offset.x, minf(0.0, min_x), 0.0)
	_cam_offset.y = clampf(_cam_offset.y, minf(0.0, min_y), 0.0)

func _unhandled_input(event: InputEvent) -> void:
	if _modal_layer.get_child_count() > 0:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			_user_paused = not _user_paused
			GameState.world_paused = _user_paused
			_refresh_hud()
		elif event.keycode == KEY_H:
			_cam_zoom = 1.0
			_cam_offset = Vector2(640, 360) - GameState.world_pos
			_clamp_camera()
			_log_lbl.text = "神识归位至当前队伍所在。"

func _process(delta: float) -> void:
	_encounter_cooldown = maxf(0.0, _encounter_cooldown - delta)
	_event_cooldown = maxf(0.0, _event_cooldown - delta)
	_pulse_t += delta
	if _modal_layer.get_child_count() == 0:
		var pan := Vector2.ZERO
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): pan.y += 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): pan.y -= 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): pan.x += 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): pan.x -= 1.0
		if pan != Vector2.ZERO:
			_cam_offset += pan.normalized() * 420.0 * delta
			_clamp_camera()
	for c in _clouds:
		c.pos.x += c.spd * delta
		if c.pos.x > 1840.0:
			c.pos.x = -c.w
	for orb in _spirit_orbs:
		orb.pos.y -= orb.spd * delta
		if orb.pos.y < 60.0:
			orb.pos.y = 1040.0
	if _log_panel != null:
		_log_panel.visible = (_modal_layer.get_child_count() == 0)
	if _modal_layer.get_child_count() == 0 and not _user_paused:
		GameState.world_paused = false
		if GameState.camping_minutes > 0.0:
			GameState.advance_time(delta * 48.0 * GameState.world_speed)
		else:
			if _chase_raid and bool(GameState.vein_raid_event.get("active", false)):
				GameState.world_target = GameState.vein_raid_event.get("pos", GameState.world_pos)
			if _chase_enemy_id != "":
				for ce in GameState.world_enemies:
					if ce.id == _chase_enemy_id:
						GameState.world_target = ce.pos
						break
			var spd: float = float(GameState.call("get_party_move_speed")) if GameState.has_method("get_party_move_speed") else 128.0
			spd *= GameState.world_speed
			var diff := GameState.world_target - GameState.world_pos
			if diff.length() > 3.0:
				var step_len := minf(diff.length(), spd * delta)
				GameState.world_pos += diff.normalized() * step_len
				_travel_event_dist += step_len
			else:
				GameState.world_pos = GameState.world_target
			if not _pending_walk_settlement.is_empty() and GameState.world_pos.distance_to(_pending_walk_settlement.pos) <= 55.0:
				var arrived_s := _pending_walk_settlement
				_pending_walk_settlement = {}
				GameState.world_paused = true
				enter_city.emit(arrived_s)
			GameState.advance_time(delta * 24.0 * GameState.world_speed)

		_update_world_parties(delta)
		if not is_inside_tree():
			return
		var player_power: int = 1
		if GameState.has_method("estimate_player_power"):
			player_power = maxi(1, int(GameState.estimate_player_power()))
		for e in GameState.world_enemies:
			var origin: Vector2 = e.get("origin", e.pos)
			var enemy_power: int = int(e.get("power", 0))
			if GameState.has_method("estimate_enemy_power"):
				enemy_power = int(GameState.call("estimate_enemy_power", e))
			var pos: Vector2 = e.pos
			var away: Vector2 = pos - GameState.world_pos
			var state: String = "patrol"
			var target: Vector2 = origin
			var speed: float = 24.0
			if pos.distance_to(origin) > 260.0:
				state = "return"
				speed = 52.0
			elif enemy_power > int(float(player_power) * 1.12) and away.length() < 210.0:
				state = "chase"
				target = GameState.world_pos
				speed = 52.0
			elif enemy_power < int(float(player_power) * 0.72) and away.length() < 175.0 and enemy_power > 0:
				state = "flee"
				target = pos + (away.normalized() if away.length() > 0.01 else Vector2.RIGHT) * 100.0
				speed = 56.0
			else:
				var ang: float = Time.get_ticks_msec() * 0.0007 + float(origin.x)
				target = origin + Vector2(cos(ang), sin(ang * 0.7)) * 60.0
			e["ai_state"] = state
			e.pos = pos.move_toward(target, speed * delta * GameState.world_speed)
			if _encounter_cooldown <= 0.0 and GameState.world_pos.distance_to(e.pos) < 34.0:
				_trigger_encounter(e)
				break

		if _modal_layer.get_child_count() == 0 and _event_cooldown <= 0.0 and _travel_event_dist >= 460.0:
			_travel_event_dist = 0.0
			_event_cooldown = 18.0
			_trigger_world_event()
	_hud_tick_acc += delta
	if _hud_tick_acc >= 0.25:
		_hud_tick_acc = fmod(_hud_tick_acc, 0.25)
		_refresh_hud()
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if _modal_layer.get_child_count() > 0:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = event.pressed
			return
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_zoom = clampf(_cam_zoom * 1.1, 0.72, 1.8)
			_clamp_camera()
			return
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_zoom = clampf(_cam_zoom / 1.1, 0.72, 1.8)
			_clamp_camera()
			return
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if event.position.y < 64 or event.position.y > 640:
				return
			var wpos := _screen_to_world(event.position)
			for sid in GameState.strongholds:
				var sh: Dictionary = GameState.strongholds[sid]
				if wpos.distance_to(sh.get("pos", Vector2.ZERO)) < 35.0:
					_show_stronghold(str(sid))
					return
			for caravan in GameState.world_caravans:
				if int(caravan.get("cooldown_days", 0)) <= 0 and wpos.distance_to(caravan.get("pos", Vector2.ZERO)) < 35.0:
					if GameState.world_pos.distance_to(caravan.get("pos", Vector2.ZERO)) < 70.0:
						_show_caravan(caravan)
					else:
						GameState.world_target = caravan.get("pos", Vector2.ZERO)
						_log_lbl.text = "正在靠近商队，请到达后点击商队交谈。"
					return
			_chase_raid = false
			for s in GameState.settlements:
				if wpos.distance_to(s.pos) < 44.0:
					_chase_enemy_id = ""
					GameState.camping_minutes = 0.0
					_on_settlement_clicked(s)
					return
			for e in GameState.world_enemies:
				if wpos.distance_to(e.pos) < 34.0:
					_chase_enemy_id = e.id
					GameState.world_target = e.pos
					GameState.camping_minutes = 0.0
					GameState.world_paused = false
					_refresh_hud()
					return
			_chase_enemy_id = ""
			GameState.world_target = Vector2(clampf(wpos.x, 60, 1740), clampf(wpos.y, 60, 1040))
			GameState.camping_minutes = 0.0
			GameState.world_paused = false
			_refresh_hud()
	elif event is InputEventMouseMotion and _dragging:
		_cam_offset += event.relative
		_clamp_camera()

func _draw_nameplate(font: Font, center_pos: Vector2, text: String, text_col: Color, border_col: Color, font_size: int) -> void:
	var sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pad_x := 8.0
	var pad_y := 3.0
	var half_w := sz.x * 0.5 + pad_x
	var screen_cx := center_pos.x * _cam_zoom + _cam_offset.x
	var clamped_sx := clampf(screen_cx, 12.0 + half_w * _cam_zoom, 1268.0 - half_w * _cam_zoom)
	var cx := (clamped_sx - _cam_offset.x) / _cam_zoom
	var rect := Rect2(cx - half_w, center_pos.y - sz.y + 1.0 - pad_y, sz.x + pad_x * 2.0, sz.y + pad_y * 2.0)
	draw_rect(rect, Color(0.08, 0.11, 0.14, 0.88))
	draw_rect(rect, Color(border_col, 0.80), false, 1.0)
	draw_string(font, Vector2(cx - sz.x * 0.5, center_pos.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_col)

func _draw() -> void:
	draw_set_transform(_cam_offset, 0.0, Vector2(_cam_zoom, _cam_zoom))
	if _map_tex != null:
		draw_texture_rect(_map_tex, Rect2(0, 0, 1800, 1100), false)

	# 神识视野圈与行军/追击虚线
	var sense_r := 210.0
	draw_arc(GameState.world_pos, sense_r, 0, TAU, 48, Color("#e3be76", 0.34), 1.5)
	if GameState.world_pos.distance_to(GameState.world_target) > 6.0:
		var line_col := Color("#e86354", 0.90) if _chase_enemy_id != "" else Color("#efe6d5", 0.85)
		draw_dashed_line(GameState.world_pos, GameState.world_target, line_col, 2.4, 8.0)
		draw_circle(GameState.world_target, 5, InkTheme.CINNABAR if _chase_enemy_id != "" else InkTheme.GOLD)

	var font := ThemeDB.fallback_font
	for s in GameState.settlements:
		var p: Vector2 = s.pos
		var stype = str(s.get("type", ""))
		var b_key = "map_market_town" if stype in ["market", "city"] else ("map_vein_shrine" if stype == "vein" else "map_sect_gate")
		var b_tex := PixelArtGen.get_ui_texture(b_key)
		if b_tex == null:
			b_tex = PixelArtGen.get_ui_texture("map_sect_gate")
		if stype == "vein" and bool(GameState.controlled_veins.get(s.id, {}).get("claimed", false)):
			draw_arc(p, 38.0 + sin(_pulse_t * 2.5) * 3.0, 0, TAU, 32, InkTheme.JADE_LIGHT, 2.0)
		if b_tex != null:
			draw_circle(p + Vector2(0, 14), 24, Color(0, 0, 0, 0.28))
			draw_texture_rect(b_tex, Rect2(p.x - 32, p.y - 36, 64, 64), false)
		var tag := ""
		if stype == "vein":
			tag = " 已护脉" if bool(GameState.controlled_veins.get(s.id, {}).get("claimed", false)) else " 灵脉"
		_draw_nameplate(font, p + Vector2(0, 44.0), s.name + tag, InkTheme.PAPER, InkTheme.JADE_LIGHT if stype == "vein" else InkTheme.GOLD, 14)

	for sid in GameState.strongholds:
		var sh: Dictionary = GameState.strongholds[sid]
		var sp: Vector2 = sh.get("pos", Vector2.ZERO)
		var owned: bool = str(sh.get("owner", "")) == "player"
		var flag_color: Color = Color("#56b9a0") if owned else Color("#8b3034")
		draw_line(sp + Vector2(-8, 14), sp + Vector2(-8, -25), Color("#d5ba78"), 3.0)
		draw_colored_polygon(PackedVector2Array([sp + Vector2(-7, -25), sp + Vector2(17, -19), sp + Vector2(-7, -9)]), flag_color)
		_draw_nameplate(font, sp + Vector2(0, 30), ("[浮云据点] " if owned else "[敌据点] ") + str(sh.get("name", "")), InkTheme.PAPER, flag_color, 14)

	for e in GameState.world_enemies:
		var p: Vector2 = e.pos
		var tex := PixelArtGen.get_cultivator_texture(str(e.role_key))
		draw_circle(p + Vector2(0, 12), 13, Color(0, 0, 0, 0.35))
		draw_texture_rect(tex, Rect2(p.x - 18, p.y - 20, 36, 36), false)
		draw_arc(p, 20, 0, TAU, 20, InkTheme.CINNABAR, 1.6)
		var threat := GameState.get_threat_label(e)
		var state: String = str(e.get("ai_state", "patrol"))
		var state_text: String = " [追击]" if state == "chase" else (" [溃逃]" if state == "flee" else (" [撤回]" if state == "return" else ""))
		var state_color: Color = Color("#ff776b") if state == "chase" else (Color("#aaa9a5") if state == "flee" else threat.color)
		_draw_nameplate(font, p + Vector2(0, -26), "%s %s%s" % [e.name, threat.text, state_text], state_color, InkTheme.CINNABAR, 13)

	for caravan in GameState.world_caravans:
		if int(caravan.get("cooldown_days", 0)) > 0:
			continue
		var cp: Vector2 = caravan.get("pos", Vector2.ZERO)
		var col: Color = Color("#79e6e0") if bool(caravan.get("escort_active", false)) else InkTheme.GOLD
		draw_circle(cp, 12.0, col)
		_draw_nameplate(font, cp + Vector2(0, -18), ("[护镖中] " if bool(caravan.get("escort_active", false)) else "[商队] ") + str(caravan.get("name", "")), col, col, 13)
	if bool(GameState.vein_raid_event.get("active", false)):
		var rp: Vector2 = GameState.vein_raid_event.get("pos", Vector2.ZERO)
		draw_circle(rp, 16.0, InkTheme.CINNABAR)
		_draw_nameplate(font, rp + Vector2(0, -22), "[攻脉] " + str(GameState.vein_raid_event.get("attacker_name", "敌宗")), Color("#ff776b"), InkTheme.CINNABAR, 15)

	# 主角金色旋转莲台双环 + 精简铭牌
	var ptex := PixelArtGen.get_cultivator_texture("leader")
	var glow_r := 25.0 + sin(_pulse_t * 3.0) * 2.5
	draw_circle(GameState.world_pos, glow_r, Color(0.89, 0.75, 0.45, 0.14))
	draw_arc(GameState.world_pos, 23.0, _pulse_t * 1.4, _pulse_t * 1.4 + TAU * 0.75, 24, InkTheme.GOLD, 2.0)
	draw_arc(GameState.world_pos, 19.0, -_pulse_t * 1.8, -_pulse_t * 1.8 + TAU * 0.75, 20, InkTheme.JADE_LIGHT, 1.4)
	draw_texture_rect(ptex, Rect2(GameState.world_pos.x - 18, GameState.world_pos.y - 20, 36, 36), false)
	_draw_nameplate(font, GameState.world_pos + Vector2(0, -30), "%s (%d人)" % [GameState.player_name, GameState.get_total_disciples()], InkTheme.GOLD_BRIGHT, InkTheme.GOLD, 13)

	for c in _clouds:
		draw_rect(Rect2(c.pos.x, c.pos.y, c.w, 20), Color(0.95, 0.93, 0.88, 0.14))
	for orb in _spirit_orbs:
		var a := 0.25 + 0.20 * sin(_pulse_t * 2.2 + float(orb.phase))
		draw_circle(orb.pos, float(orb.r), Color(0.76, 0.92, 0.84, a))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var tp := GameState.get_time_period()
	if tp.tint.a > 0.005:
		draw_rect(Rect2(0, 0, 1280, 720), tp.tint)

func _build_hud() -> void:
	# 顶部带专属图标的青墨玉简资源栏
	var top_bar := PanelContainer.new()
	top_bar.position = Vector2(14, 10)
	top_bar.size = Vector2(980, 44)
	InkTheme.apply_ink_panel(top_bar, 10.0)
	add_child(top_bar)
	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 12)
	top_bar.add_child(top_h)
	_hud_name_lbl = Label.new()
	_hud_name_lbl.add_theme_font_size_override("font_size", InkTheme.fs(14))
	_hud_name_lbl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	top_h.add_child(_hud_name_lbl)
	_hud_stones_lbl = _make_hud_chip(top_h, "stones", InkTheme.GOLD_BRIGHT)
	_hud_disc_lbl = _make_hud_chip(top_h, "disciple", InkTheme.PAPER)
	_hud_heart_lbl = _make_hud_chip(top_h, "heart", InkTheme.JADE_LIGHT)
	_hud_qi_lbl = _make_hud_chip(top_h, "qi", Color("#9cdcf2"))
	_hud_bt_btn = Button.new()
	_hud_bt_btn.text = "可破境"
	InkTheme.apply_button_variant(_hud_bt_btn, "gold")
	_hud_bt_btn.pressed.connect(_open_manage_modal.bind("spells"))
	top_h.add_child(_hud_bt_btn)
	_hud_time_lbl = Label.new()
	_hud_time_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud_time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud_time_lbl.add_theme_font_size_override("font_size", InkTheme.fs(13))
	_hud_time_lbl.add_theme_color_override("font_color", InkTheme.PAPER)
	top_h.add_child(_hud_time_lbl)

	# 右上角双印章快捷栏：打坐吐纳 + 玉简菜单
	var tr_box := HBoxContainer.new()
	tr_box.position = Vector2(1004, 10)
	tr_box.size = Vector2(262, 44)
	tr_box.add_theme_constant_override("separation", 8)
	add_child(tr_box)

	_camp_btn = Button.new()
	_camp_btn.text = "打坐吐纳"
	_camp_btn.tooltip_text = "原地打坐 6 时辰：加速时间流逝，每时辰回复道心 +3、修为 +8、治愈 1 名重伤弟子"
	_camp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	InkTheme.apply_button_variant(_camp_btn, "primary")
	InkTheme.bind_button_juice(_camp_btn)
	_camp_btn.pressed.connect(func():
		_user_paused = false
		GameState.world_paused = false
		GameState.camping_minutes = 360.0
		_log_lbl.text = "开始原地打坐吐纳（6 时辰）：每时辰回复道心 +3、修为 +8、治愈 1 名重伤弟子。"
		_refresh_hud()
	)
	tr_box.add_child(_camp_btn)

	var menu_btn := Button.new()
	menu_btn.text = "玉简菜单"
	menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	InkTheme.bind_button_juice(menu_btn)
	menu_btn.pressed.connect(_open_save_menu)
	tr_box.add_child(menu_btn)
	var tutorial_btn: Button = Button.new()
	tutorial_btn.text = "重温新手教程"
	tutorial_btn.pressed.connect(_show_tutorial_step.bind(0))
	tutorial_btn.position = Vector2(1040, 58)
	add_child(tutorial_btn)
	_ad_gift_btn = Button.new()
	_ad_gift_btn.position = Vector2(1040, 96)
	InkTheme.apply_button_variant(_ad_gift_btn, "gold")
	add_child(_ad_gift_btn)
	_ad_gift_btn.pressed.connect(func():
		_ad_gift_btn.disabled = true
		AdMgr.show_rewarded("supply_gift", func():
			var m: String = GameState.claim_ad_supply_gift()
			if is_instance_valid(_log_lbl):
				_log_lbl.text = m
				_refresh_hud()
		, func(err: String):
			if is_instance_valid(_log_lbl):
				_log_lbl.text = err
				_refresh_hud()
		)
	)
	_checkin_btn = Button.new()
	_checkin_btn.position = Vector2(1040, 134)
	add_child(_checkin_btn)
	_checkin_btn.pressed.connect(_show_checkin)
	_aid_btn = Button.new()
	_aid_btn.text = "驰援灵脉"
	_aid_btn.position = Vector2(850, 58)
	InkTheme.apply_button_variant(_aid_btn, "gold")
	add_child(_aid_btn)
	_aid_btn.pressed.connect(func():
		_chase_raid = true
		_chase_enemy_id = ""
		_pending_walk_settlement = {}
		_user_paused = false
		GameState.world_paused = false
		GameState.camping_minutes = 0.0
		GameState.world_target = GameState.vein_raid_event.get("pos", GameState.world_pos)
	)
	_build_task_panel()

	# 悬浮精简指引条
	_log_panel = PanelContainer.new()
	_log_panel.position = Vector2(14, 588)
	_log_panel.size = Vector2(490, 48)
	InkTheme.apply_paper_panel(_log_panel, 8.0)
	add_child(_log_panel)
	_log_lbl = Label.new()
	_log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_lbl.add_theme_font_size_override("font_size", 13)
	_log_lbl.add_theme_color_override("font_color", InkTheme.INK_DARK)
	_log_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	_log_lbl.text = "左键空地御风行军，点击山门炼丹收徒、坊市购宝领赏、灵脉设阵聚灵"
	_log_panel.add_child(_log_lbl)

	# 左下角 5 大核心玉简入口 + 镇妖古塔入口
	var bot_left := HBoxContainer.new()
	bot_left.position = Vector2(14, 646)
	bot_left.add_theme_constant_override("separation", 6)
	add_child(bot_left)

	for spec in [
		["法宝", "items", "sword"],
		["功法", "spells", "lotus"],
		["宗门", "sect", "array"],
		["红颜", "beauty", "beauty"],
		["仙途", "quests", "talisman"]
	]:
		var b := Button.new()
		b.text = spec[0]
		b.icon = PixelArtGen.get_icon_texture(spec[2])
		b.custom_minimum_size = Vector2(96, 56)
		b.add_theme_font_size_override("font_size", 15)
		InkTheme.bind_button_juice(b)
		b.pressed.connect(_open_manage_modal.bind(spec[1]))
		bot_left.add_child(b)
		if spec[1] == "spells":
			_spells_btn = b

	var tower_btn := Button.new()
	tower_btn.text = "镇妖古塔"
	tower_btn.icon = PixelArtGen.get_icon_texture("tower")
	tower_btn.custom_minimum_size = Vector2(144, 56)
	tower_btn.add_theme_font_size_override("font_size", 15)
	InkTheme.apply_button_variant(tower_btn, "gold")
	InkTheme.bind_button_juice(tower_btn)
	tower_btn.pressed.connect(func():
		GameState.world_paused = true
		enter_tower.emit()
	)
	bot_left.add_child(tower_btn)

	# 右下角紧凑时辰控制条
	var bot_right := HBoxContainer.new()
	bot_right.position = Vector2(944, 648)
	bot_right.add_theme_constant_override("separation", 6)
	add_child(bot_right)

	_pause_btn = Button.new()
	_pause_btn.custom_minimum_size = Vector2(84, 52)
	InkTheme.bind_button_juice(_pause_btn)
	_pause_btn.pressed.connect(func():
		_user_paused = not _user_paused
		GameState.world_paused = _user_paused
		_refresh_hud()
	)
	bot_right.add_child(_pause_btn)

	_s1_btn = Button.new()
	_s1_btn.text = "1X"
	_s1_btn.custom_minimum_size = Vector2(54, 52)
	InkTheme.bind_button_juice(_s1_btn)
	_s1_btn.pressed.connect(func(): GameState.world_speed = 1.0; GameState.world_paused = false; _refresh_hud())
	bot_right.add_child(_s1_btn)

	_s2_btn = Button.new()
	_s2_btn.text = "2X"
	_s2_btn.custom_minimum_size = Vector2(54, 52)
	InkTheme.bind_button_juice(_s2_btn)
	_s2_btn.pressed.connect(func(): GameState.world_speed = 2.0; GameState.world_paused = false; _refresh_hud())
	bot_right.add_child(_s2_btn)

	var home_btn := Button.new()
	home_btn.text = "归位"
	home_btn.custom_minimum_size = Vector2(68, 52)
	InkTheme.bind_button_juice(home_btn)
	home_btn.pressed.connect(func():
		_cam_zoom = 1.0
		_cam_offset = Vector2(640, 360) - GameState.world_pos
		_clamp_camera()
		_log_lbl.text = "神识归位至当前队伍所在。"
	)
	bot_right.add_child(home_btn)

	_modal_layer = Control.new()
	_modal_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_layer)

func _make_hud_chip(parent: HBoxContainer, icon_key: String, col: Color) -> Label:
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

func _refresh_hud() -> void:
	var can_checkin: bool = GameState.can_claim_seven_day_checkin()
	_checkin_btn.text = "七日签到(可领)" if can_checkin else "七日签到(%d/7)" % GameState.checkin_days_claimed
	InkTheme.apply_button_variant(_checkin_btn, "gold" if can_checkin else "default")
	_aid_btn.visible = bool(GameState.vein_raid_event.get("active", false))
	_ad_gift_btn.text = "仙缘赐礼(%d/%d)" % [GameState.get_ad_remaining("supply_gift"), GameState.get_ad_limit("supply_gift")]
	_ad_gift_btn.disabled = GameState.get_ad_remaining("supply_gift") <= 0
	if GameState.camping_minutes > 0.0:
		_camp_btn.text = "打坐中 %dh" % ceili(GameState.camping_minutes / 60.0)
		InkTheme.apply_button_variant(_camp_btn, "gold")
	else:
		_camp_btn.text = "打坐吐纳"
		InkTheme.apply_button_variant(_camp_btn, "default")
	var status := "暂停"
	if not GameState.world_paused:
		status = ("打坐 余%d分" % int(GameState.camping_minutes)) if GameState.camping_minutes > 0.0 else "行军"
	var w_cnt := GameState.get_total_wounded()
	var w_str := (" (重伤%d)" % w_cnt) if w_cnt > 0 else ""
	var realm := GameState.get_realm_info()
	var dh := GameState.get_dao_heart_buff()
	var tp := GameState.get_time_period()
	var sea := GameState.get_season_info()
	var tp_str = ("%s%s(灵材掉落加成)" if bool(tp.night_bonus) else "%s%s") % [str(sea.name), str(tp.name)]
	_hud_name_lbl.text = "%s (%s)" % [GameState.player_name, realm.name]
	_hud_stones_lbl.text = "灵石 %d" % GameState.spirit_stones
	_hud_disc_lbl.text = "弟子 %d%s" % [GameState.get_total_disciples(), w_str]
	_hud_heart_lbl.text = "道心 %d(%s)" % [GameState.dao_heart, dh.label]
	_hud_qi_lbl.text = "修为 %d/%d" % [GameState.cultivation_qi, int(realm.req_qi)]
	var can_bt: bool = GameState.can_breakthrough()
	_hud_bt_btn.visible = can_bt
	_hud_qi_lbl.add_theme_color_override("font_color", InkTheme.GOLD if can_bt else Color("#9cdcf2"))
	_spells_btn.text = "功法(可破境)" if can_bt else "功法"
	_refresh_tasks()
	var move_speed: float = float(GameState.call("get_party_move_speed")) if GameState.has_method("get_party_move_speed") else 128.0
	var streak_value: Variant = GameState.get("win_streak")
	var streak: int = int(streak_value) if streak_value != null else 0
	_hud_time_lbl.text = "%s %d/%d | %s | 行速%d%s" % [tp_str, GameState.month_count, GameState.day_count, status, int(move_speed), (" 连胜%d" % streak if streak >= 2 else "")]
	_pause_btn.text = "▶继续" if GameState.world_paused else "⏸暂停"
	InkTheme.apply_button_variant(_s1_btn, "primary" if GameState.world_speed < 1.5 and not GameState.world_paused else "default")
	InkTheme.apply_button_variant(_s2_btn, "primary" if GameState.world_speed >= 1.5 and not GameState.world_paused else "default")

func _trigger_encounter(enemy_group: Dictionary) -> void:
	GameState.world_paused = true
	_refresh_hud()
	var dlg := Control.new()
	dlg.set_script(EncounterDialogScript)
	dlg.setup(enemy_group)
	dlg.start_battle.connect(func(eg): enter_battle.emit(eg))
	dlg.retreat_encounter.connect(func():
		_encounter_cooldown = 3.0
		GameState.world_target = GameState.world_pos + Vector2(-50, 25)
		_log_lbl.text = "催动遁法暂避锋芒，脱离了敌修警戒。"
	)
	_modal_layer.add_child(dlg)

func _trigger_world_event(event_idx: int = -1) -> void:
	GameState.world_paused = true
	_refresh_hud()
	var ev_data: Dictionary = GameState.WORLD_EVENTS[randi() % GameState.WORLD_EVENTS.size()] if event_idx < 0 else GameState.WORLD_EVENTS[clampi(event_idx, 0, GameState.WORLD_EVENTS.size() - 1)]
	var dlg := Control.new()
	dlg.set_script(EventDialogScript)
	dlg.setup(ev_data)
	dlg.event_closed.connect(func(res_msg: String):
		_log_lbl.text = res_msg
		_refresh_hud()
	)
	_modal_layer.add_child(dlg)

func _open_manage_modal(tab: String) -> void:
	GameState.world_paused = true
	_refresh_hud()
	var modal := Control.new()
	modal.set_script(ManageModalsScript)
	modal.open_tab(tab)
	_modal_layer.add_child(modal)

func play_story(story_id: String, replay: bool = false) -> void:
	GameState.world_paused = true
	_refresh_hud()
	var sd := Control.new()
	sd.set_script(StoryDialogScript)
	sd.setup(story_id, replay)
	sd.story_finished.connect(func(_sid: String, msg: String):
		if msg != "" and _log_lbl != null:
			_log_lbl.text = msg
		_refresh_hud()
	)
	_modal_layer.add_child(sd)

func _on_settlement_clicked(s: Dictionary) -> void:
	if GameState.world_pos.distance_to(s.pos) <= 65.0:
		_pending_walk_settlement = {}
		GameState.world_target = s.pos
		enter_city.emit(s)
	else:
		_open_travel_confirm(s)

func _open_travel_confirm(s: Dictionary) -> void:
	GameState.world_paused = true
	_refresh_hud()
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.06, 0.07, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(dim)

	var p := PanelContainer.new()
	p.position = Vector2(340, 190)
	p.size = Vector2(600, 340)
	InkTheme.apply_ink_panel(p, 18.0)
	dim.add_child(p)
	InkTheme.animate_modal_open(p, dim)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)

	var banner := TextureRect.new()
	banner.custom_minimum_size = Vector2(0, 110)
	banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var ckey := "city_" + str(s.id).replace("_market", "").replace("_vein", "")
	banner.texture = PixelArtGen.get_bg_texture(ckey)
	v.add_child(banner)

	var dist_px := int(GameState.world_pos.distance_to(s.pos))
	var ttl := Label.new()
	ttl.text = "前往【%s】（相距 %d 里）" % [s.name, dist_px / 8]
	ttl.add_theme_font_size_override("font_size", 20)
	ttl.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	v.add_child(ttl)

	var info_card := PanelContainer.new()
	InkTheme.apply_card_panel(info_card, InkTheme.GOLD, 10.0)
	v.add_child(info_card)
	var tp_col := "#6eb5a0" if GameState.spirit_stones >= 50 else "#ff665c"
	var info_bb = "当前队伍尚在城外，可选择 [color=#6eb5a0]御风步行前往[/color]（抵达自动入城），或耗费 [color=%s]50 灵石[/color] 催动宗门灵阵立即直达城内。" % tp_col
	info_card.add_child(InkTheme.make_rich(info_bb, 14))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)

	var walk_b := Button.new()
	walk_b.text = "御风步行前往"
	walk_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	walk_b.custom_minimum_size = Vector2(0, 44)
	InkTheme.apply_button_variant(walk_b, "primary")
	InkTheme.bind_button_juice(walk_b)
	walk_b.pressed.connect(func():
		_pending_walk_settlement = s
		GameState.world_target = s.pos
		GameState.world_paused = false
		_log_lbl.text = "队伍正御风前往【%s】，抵达城门后将自动入城。" % s.name
		dim.queue_free()
		_refresh_hud()
	)
	row.add_child(walk_b)

	var tp_b := Button.new()
	tp_b.text = "灵阵传送（50灵石 立即抵达）"
	tp_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tp_b.custom_minimum_size = Vector2(0, 44)
	tp_b.disabled = GameState.spirit_stones < 50
	InkTheme.apply_button_variant(tp_b, "gold")
	InkTheme.bind_button_juice(tp_b)
	tp_b.pressed.connect(func():
		if GameState.spirit_stones >= 50:
			GameState.spirit_stones -= 50
			GameState.world_pos = s.pos
			GameState.world_target = s.pos
			_pending_walk_settlement = {}
			GameState.world_paused = true
			AudioMgr.play_sfx("event_chime", -4.0, 0.03)
			dim.queue_free()
			enter_city.emit(s)
	)
	row.add_child(tp_b)

	var cancel_b := Button.new()
	cancel_b.text = "取消"
	cancel_b.custom_minimum_size = Vector2(96, 44)
	InkTheme.bind_button_juice(cancel_b)
	cancel_b.pressed.connect(func(): dim.queue_free())
	row.add_child(cancel_b)

func _open_save_menu(initial_tab: String = "save") -> void:
	GameState.world_paused = true
	_refresh_hud()
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.06, 0.07, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(dim)
	var p := PanelContainer.new()
	p.position = Vector2(290, 120)
	p.size = Vector2(700, 470)
	InkTheme.apply_ink_panel(p, 18.0)
	dim.add_child(p)
	InkTheme.animate_modal_open(p, dim)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var t := Label.new()
	t.text = "宗门统筹与玉简设置"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_size_override("font_size", 22)
	t.add_theme_color_override("font_color", InkTheme.GOLD)
	hdr.add_child(t)
	var cls := Button.new()
	cls.text = "继续行军"
	cls.custom_minimum_size = Vector2(110, 36)
	InkTheme.apply_button_variant(cls, "gold")
	cls.pressed.connect(func(): dim.queue_free())
	hdr.add_child(cls)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	v.add_child(tab_row)
	var body := VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	v.add_child(body)
	var msg := Label.new()
	msg.add_theme_color_override("font_color", InkTheme.JADE_LIGHT)
	v.add_child(msg)

	var tab_btns: Dictionary = {}
	var render_cfg_ref = [Callable()]
	var render_cfg := func(tid: String) -> void:
		for k in tab_btns:
			InkTheme.apply_button_variant(tab_btns[k], "gold" if k == tid else "default")
		for c in body.get_children():
			c.queue_free()
		match tid:
			"save":
				for sl in [1, 2, 3]:
					var row := HBoxContainer.new()
					row.add_theme_constant_override("separation", 8)
					body.add_child(row)
					var lbl := Label.new()
					lbl.text = "玉简 %d：%s" % [sl, GameState.get_save_summary(sl)]
					lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					row.add_child(lbl)
					var sb := Button.new()
					sb.text = "刻印保存"
					InkTheme.apply_button_variant(sb, "primary")
					sb.pressed.connect(func():
						if GameState.save_to_slot(sl):
							msg.text = "已刻印至玉简 %d！" % sl
							lbl.text = "玉简 %d：%s" % [sl, GameState.get_save_summary(sl)]
					)
					row.add_child(sb)
				var back_m := Button.new()
				back_m.text = "返回主菜单"
				back_m.custom_minimum_size = Vector2(0, 42)
				InkTheme.apply_button_variant(back_m, "danger")
				back_m.pressed.connect(func(): back_to_title.emit())
				body.add_child(back_m)
			"audio":
				var bgm_b := Button.new()
				bgm_b.text = "古风仙乐 BGM：%s" % ("开启中" if AudioMgr.bgm_enabled else "已关闭")
				bgm_b.custom_minimum_size = Vector2(0, 48)
				InkTheme.apply_button_variant(bgm_b, "primary" if AudioMgr.bgm_enabled else "default")
				bgm_b.pressed.connect(func():
					AudioMgr.set_bgm_enabled(not AudioMgr.bgm_enabled)
					InkTheme.save_settings()
					render_cfg_ref[0].call("audio")
				)
				body.add_child(bgm_b)
				for is_bgm in [true, false]:
					var row := HBoxContainer.new()
					var label := Label.new()
					label.text = "背景音乐音量" if is_bgm else "战斗与界面音效音量"
					row.add_child(label)
					var slider := HSlider.new()
					slider.min_value = 0.0
					slider.max_value = 1.0
					slider.step = 0.05
					slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					slider.custom_minimum_size = Vector2(100, 32)
					slider.value = AudioMgr.bgm_volume if is_bgm else AudioMgr.sfx_volume
					row.add_child(slider)
					var percent := Label.new()
					percent.text = "%d%%" % roundi(slider.value * 100.0)
					row.add_child(percent)
					slider.value_changed.connect(func(value: float):
						if is_bgm:
							AudioMgr.set_bgm_volume(value)
						else:
							AudioMgr.set_sfx_volume(value)
						percent.text = "%d%%" % roundi(value * 100.0)
						InkTheme.save_settings()
					)
					body.add_child(row)
				var mute_b := Button.new()
				mute_b.text = "全局仙音：%s" % ("开启中" if AudioMgr.sfx_enabled else "已静音")
				mute_b.custom_minimum_size = Vector2(0, 48)
				InkTheme.apply_button_variant(mute_b, "primary" if AudioMgr.sfx_enabled else "default")
				mute_b.pressed.connect(func():
					AudioMgr.sfx_enabled = not AudioMgr.sfx_enabled
					InkTheme.save_settings()
					msg.text = "音效状态已更新"
					render_cfg_ref[0].call("audio")
				)
				body.add_child(mute_b)
				var sh_b := Button.new()
				sh_b.text = "战场震屏幅度：%s" % ("柔和减弱" if AudioMgr.reduce_shake else "标准烈度")
				sh_b.custom_minimum_size = Vector2(0, 48)
				InkTheme.apply_button_variant(sh_b, "primary" if not AudioMgr.reduce_shake else "default")
				sh_b.pressed.connect(func():
					AudioMgr.reduce_shake = not AudioMgr.reduce_shake
					InkTheme.save_settings()
					msg.text = "震屏设置已保存"
					render_cfg_ref[0].call("audio")
				)
				body.add_child(sh_b)
			"quality":
				var ql_lbl := Label.new()
				ql_lbl.text = "当前画质档位：控制战场灵气浮尘、飘叶与动态光效密度。"
				body.add_child(ql_lbl)
				for qspec in [["高画质 (全特效与灵尘)", "high"], ["中画质 (标准流畅)", "medium"], ["低画质 (省电极简)", "low"]]:
					var qb := Button.new()
					qb.text = qspec[0]
					qb.custom_minimum_size = Vector2(0, 46)
					InkTheme.apply_button_variant(qb, "gold" if InkTheme.quality_level == qspec[1] else "default")
					qb.pressed.connect(func():
						InkTheme.apply_settings(InkTheme.ui_mode, qspec[1])
						msg.text = "已切换至" + qspec[0]
						render_cfg_ref[0].call("quality")
					)
					body.add_child(qb)
			"mode":
				var md_lbl := Label.new()
				md_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				md_lbl.text = "针对手机竖握与桌面键鼠提供两套字号与触控可读性方案，切换后即刻生效并记忆。"
				body.add_child(md_lbl)
				for mspec in [["PC 模式 (标准 16px 字号 紧凑布局)", "pc"], ["手机模式 (放大 19px 字号 移动端易读)", "mobile"]]:
					var mb := Button.new()
					mb.text = mspec[0]
					mb.custom_minimum_size = Vector2(0, 52)
					InkTheme.apply_button_variant(mb, "gold" if InkTheme.ui_mode == mspec[1] else "default")
					mb.pressed.connect(func():
						InkTheme.apply_settings(mspec[1], InkTheme.quality_level)
						msg.text = "已切换至" + mspec[0]
						render_cfg_ref[0].call("mode")
					)
					body.add_child(mb)

	render_cfg_ref[0] = render_cfg
	for tspec in [["玉简存档", "save"], ["音效", "audio"], ["画质", "quality"], ["模式", "mode"]]:
		var tb := Button.new()
		tb.text = tspec[0]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 38)
		tb.pressed.connect(render_cfg.bind(tspec[1]))
		tab_btns[tspec[1]] = tb
		tab_row.add_child(tb)
	render_cfg.call(initial_tab)

func _count_item(iid: String) -> int:
	for en in GameState.inventory:
		if en.item_id == iid:
			return int(en.count)
	return 0

func _open_settlement(s: Dictionary, initial_tab: String = "") -> void:
	GameState.world_paused = true
	_refresh_hud()
	var wrap := ColorRect.new()
	wrap.color = Color(0.05, 0.06, 0.07, 0.78)
	wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(wrap)

	var panel := PanelContainer.new()
	panel.position = Vector2(200, 62)
	panel.size = Vector2(880, 596)
	InkTheme.apply_ink_panel(panel, 16.0)
	wrap.add_child(panel)
	InkTheme.animate_modal_open(panel, wrap)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)

	# 城池专属水墨横幅立绘 + 名称与退出
	var hero := HBoxContainer.new()
	hero.add_theme_constant_override("separation", 12)
	v.add_child(hero)
	var cbanner := TextureRect.new()
	cbanner.custom_minimum_size = Vector2(300, 114)
	cbanner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cbanner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var ckey := "city_" + str(s.id).replace("_market", "").replace("_vein", "")
	cbanner.texture = PixelArtGen.get_bg_texture(ckey)
	hero.add_child(cbanner)

	var hero_r := VBoxContainer.new()
	hero_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_r.add_theme_constant_override("separation", 6)
	hero.add_child(hero_r)

	var top_h := HBoxContainer.new()
	hero_r.add_child(top_h)
	var t := Label.new()
	t.text = s.name
	t.add_theme_font_size_override("font_size", 22)
	t.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_h.add_child(t)
	var cls := Button.new()
	cls.text = "离开"
	cls.custom_minimum_size = Vector2(100, 36)
	InkTheme.apply_button_variant(cls, "gold")
	cls.pressed.connect(func(): wrap.queue_free())
	top_h.add_child(cls)

	var desc := Label.new()
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.text = s.desc
	desc.add_theme_color_override("font_color", InkTheme.PAPER_DIM)
	hero_r.add_child(desc)

	var msg := Label.new()
	msg.add_theme_color_override("font_color", InkTheme.JADE_LIGHT)
	hero_r.add_child(msg)

	var stype = str(s.get("type", "market"))
	var tab_specs := []
	if stype == "sect":
		tab_specs = [["收徒堂", "recruit"], ["炼丹房", "alchemy"], ["宗门建设", "halls"], ["护山灵泉", "spring"]]
	elif stype == "vein":
		tab_specs = [["护脉聚灵", "vein"]]
	else:
		tab_specs = [["珍宝阁", "market"], ["除魔悬赏榜", "bounty"]]

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	v.add_child(tabs)
	var content_sc := ScrollContainer.new()
	content_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(content_sc)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	content_sc.add_child(content)

	var tab_btns := {}
	var render_tab_ref = [Callable()]
	var render_tab := func(tab_id: String) -> void:
		for k in tab_btns:
			InkTheme.apply_button_variant(tab_btns[k], "gold" if k == tab_id else "default")
		for c in content.get_children():
			c.queue_free()
		var discount = 1.0 - float(GameState.destiny.get("recruit_discount", 0.0))
		var hire_cost := int(35 * discount)
		match tab_id:
			"recruit":
				var b1 := Button.new()
				b1.text = "招收外门弟子 (+2名 %d灵石)" % (hire_cost * 2)
				b1.custom_minimum_size = Vector2(0, 46)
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
				var preach_lv = int(GameState.sect_halls.get("preach_hall", 1))
				var b2 := Button.new()
				b2.text = "特招内门剑修 (+1名 %d灵石 需声望10)" % int(85 * discount)
				b2.custom_minimum_size = Vector2(0, 46)
				b2.disabled = GameState.reputation < 10
				InkTheme.bind_button_juice(b2)
				b2.pressed.connect(func():
					var c := int(85 * discount)
					if GameState.spirit_stones >= c:
						GameState.spirit_stones -= c
						GameState.add_disciple("inner_sword", 1)
						msg.text = "迎入 1 名内门剑修！"
				)
				content.add_child(b2)
				for extra_u in [["inner_tank", "内门体修", 90], ["inner_talisman", "内门符修", 95]]:
					var eb := Button.new()
					var ec = int(float(extra_u[2]) * discount)
					eb.text = "特招%s (+1名 %d灵石 %s)" % [extra_u[1], ec, "可招募" if preach_lv >= 2 else "需传功堂2级"]
					eb.custom_minimum_size = Vector2(0, 44)
					eb.disabled = (preach_lv < 2 or GameState.spirit_stones < ec)
					InkTheme.bind_button_juice(eb)
					eb.pressed.connect(func():
						if GameState.spirit_stones >= ec:
							GameState.spirit_stones -= ec
							GameState.add_disciple(extra_u[0], 1)
							msg.text = "迎入 1 名%s！" % extra_u[1]
							render_tab_ref[0].call("recruit")
					)
					content.add_child(eb)
			"alchemy":
				var al_lv = int(GameState.sect_halls.get("alchemy_pavilion", 1))
				var head_al := Label.new()
				head_al.text = "炼丹阁 第 %d 重 (灵石消耗-%d%%) | 灵草×%d 妖狼利齿×%d 凝煞丹核×%d" % [
					al_lv, (al_lv - 1) * 15, _count_item("spirit_herb"), _count_item("wolf_fang"), _count_item("blood_core")
				]
				head_al.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
				content.add_child(head_al)
				var al_sc := ScrollContainer.new()
				al_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
				content.add_child(al_sc)
				var al_v := VBoxContainer.new()
				al_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				al_v.add_theme_constant_override("separation", 6)
				al_sc.add_child(al_v)
				for rec in GameState.ALCHEMY_RECIPES:
					var row := PanelContainer.new()
					InkTheme.apply_paper_panel(row, 8.0)
					al_v.add_child(row)
					var rh := HBoxContainer.new()
					rh.add_theme_constant_override("separation", 10)
					row.add_child(rh)
					var ico := TextureRect.new()
					ico.custom_minimum_size = Vector2(36, 36)
					ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					var pill_icon = str(GameState.ITEM_DEFS.get(rec.id, {}).get("icon", "pill"))
					ico.texture = PixelArtGen.get_icon_texture(pill_icon)
					rh.add_child(ico)
					var req_lv = int(rec.get("req_lv", 1))
					var have_mat := _count_item(rec.mat_id)
					var need_mat := int(rec.mat_cnt)
					var cost_st := GameState.get_alchemy_stone_cost(int(rec.stone_cost))
					var mat_name: String = GameState.ITEM_DEFS[rec.mat_id].name
					var rl := Label.new()
					rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					rl.add_theme_font_size_override("font_size", 14)
					rl.add_theme_color_override("font_color", InkTheme.INK_DARK)
					rl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
					rl.text = "【%s】%s\n消耗：%s %d/%d + %d 灵石" % [
						rec.name, rec.desc, mat_name, have_mat, need_mat, cost_st
					]
					rh.add_child(rl)
					var cb := Button.new()
					var unlocked: bool = (al_lv >= req_lv)
					var can_craft: bool = (unlocked and have_mat >= need_mat and GameState.spirit_stones >= cost_st)
					cb.text = ("需炼丹阁%d级" % req_lv) if not unlocked else ("开炉炼丹" if can_craft else ("缺少" + mat_name if have_mat < need_mat else "灵石不足"))
					cb.disabled = not can_craft
					cb.custom_minimum_size = Vector2(142, 40)
					InkTheme.apply_button_variant(cb, "primary" if can_craft else "default")
					InkTheme.bind_button_juice(cb)
					cb.pressed.connect(func():
						msg.text = GameState.craft_alchemy(rec.id)
						AudioMgr.play_sfx("alchemy_done", -5.0, 0.04)
						render_tab_ref[0].call("alchemy")
					)
					rh.add_child(cb)
			"halls":
				var h_head := Label.new()
				h_head.text = "浮云山门四堂建设（当前灵石：%d | 九叶灵草×%d | 凝煞丹核×%d）" % [
					GameState.spirit_stones, _count_item("spirit_herb"), _count_item("blood_core")
				]
				h_head.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
				content.add_child(h_head)
				for hd in GameState.SECT_HALL_DEFS:
					var hid := str(hd.id)
					var hlv = int(GameState.sect_halls.get(hid, 1))
					var hcost := GameState.get_hall_upgrade_cost(hid)
					var row := PanelContainer.new()
					InkTheme.apply_paper_panel(row, 8.0)
					content.add_child(row)
					var rh := HBoxContainer.new()
					rh.add_theme_constant_override("separation", 12)
					row.add_child(rh)
					var hico := TextureRect.new()
					hico.custom_minimum_size = Vector2(40, 40)
					hico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					hico.texture = PixelArtGen.get_icon_texture(hd.icon)
					rh.add_child(hico)
					var hl_lbl := Label.new()
					hl_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					hl_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					hl_lbl.add_theme_font_size_override("font_size", 14)
					hl_lbl.add_theme_color_override("font_color", InkTheme.INK_DARK)
					hl_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
					var cost_txt = "已达最高三重" if bool(hcost.maxed) else ("消耗：%d 灵石、%s×1（持有 %d）" % [
						int(hcost.stones), GameState.ITEM_DEFS[hcost.mat_id].name, _count_item(hcost.mat_id)
					])
					hl_lbl.text = "【%s 第%d/%d重】%s\n%s" % [hd.name, hlv, int(hd.max_lv), hd.desc, cost_txt]
					rh.add_child(hl_lbl)
					var hb_up := Button.new()
					hb_up.custom_minimum_size = Vector2(138, 42)
					if bool(hcost.maxed):
						hb_up.text = "已圆满"
						hb_up.disabled = true
						InkTheme.apply_button_variant(hb_up, "default")
					else:
						var can_up := (GameState.spirit_stones >= int(hcost.stones) and _count_item(hcost.mat_id) >= 1)
						hb_up.text = "扩建升重" if can_up else "资源不足"
						hb_up.disabled = not can_up
						InkTheme.apply_button_variant(hb_up, "gold" if can_up else "default")
					InkTheme.bind_button_juice(hb_up)
					hb_up.pressed.connect(func():
						msg.text = GameState.upgrade_sect_hall(hid)
						AudioMgr.play_sfx("level_up", -5.0, 0.04)
						render_tab_ref[0].call("halls")
					)
					rh.add_child(hb_up)
			"spring":
				var w := GameState.get_total_wounded()
				var hl := Label.new()
				hl.text = "当前重伤弟子：%d 名   宗门道心：%d / 100" % [w, GameState.dao_heart]
				content.add_child(hl)
				var hb := Button.new()
				hb.text = "沐浴护山灵泉 (30灵石 治愈全部重伤弟子，道心 +10)"
				hb.custom_minimum_size = Vector2(0, 48)
				InkTheme.apply_button_variant(hb, "primary")
				InkTheme.bind_button_juice(hb)
				hb.pressed.connect(func():
					if GameState.spirit_stones >= 30:
						GameState.spirit_stones -= 30
						var cured := GameState.heal_wounded(99)
						GameState.dao_heart = mini(100, GameState.dao_heart + 10)
						msg.text = "灵泉沐浴完毕，治愈 %d 名伤员，道心 +10！" % cured
						render_tab_ref[0].call("spring")
					else:
						msg.text = "灵石不足！"
				)
				content.add_child(hb)
			"vein":
				var vstate: Dictionary = GameState.controlled_veins.get(s.id, {"claimed": false, "stored_stones": 0, "stored_qi": 0})
				var cleared := GameState.is_vein_clear()
				var claimed = bool(vstate.get("claimed", false))
				var vinfo := Label.new()
				vinfo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				if not cleared:
					vinfo.text = "落霞灵脉灵气驳杂，黑风岭妖狼仍在附近盘踞。清剿妖狼后方可设下护脉符阵！"
				elif not claimed:
					vinfo.text = "外围妖狼已除！可消耗 80 灵石设下护脉符阵，此后每日自动聚灵产出灵石与修为灵气。"
				else:
					vinfo.text = "护脉符阵运转中！当前已积蓄：灵石 %d，修为灵气 %d。" % [int(vstate.get("stored_stones", 0)), int(vstate.get("stored_qi", 0))]
				content.add_child(vinfo)
				var vb := Button.new()
				vb.custom_minimum_size = Vector2(0, 48)
				InkTheme.apply_button_variant(vb, "gold" if cleared else "danger")
				InkTheme.bind_button_juice(vb)
				if not cleared:
					vb.text = "追击清剿黑风岭妖狼"
					vb.pressed.connect(func():
						_chase_enemy_id = "e1"
						GameState.world_paused = false
						wrap.queue_free()
					)
				else:
					vb.text = "收取灵脉产出" if claimed else "布设护脉符阵 (80灵石)"
					vb.pressed.connect(func():
						msg.text = GameState.claim_vein(s.id)
						render_tab_ref[0].call("vein")
					)
				content.add_child(vb)
			"market":
				var grid := GridContainer.new()
				grid.columns = 2
				grid.add_theme_constant_override("h_separation", 8)
				grid.add_theme_constant_override("v_separation", 8)
				content.add_child(grid)
				for item_id in ["heal_pill", "calm_pill", "qi_pill", "jade_sword", "array_plate", "wind_robe", "spirit_pet", "fire_talisman"]:
					var item: Dictionary = GameState.ITEM_DEFS[item_id]
					var ib := Button.new()
					ib.text = "%s (%d灵石)" % [item.name, item.price]
					ib.icon = PixelArtGen.get_icon_texture(item.icon)
					ib.custom_minimum_size = Vector2(400, 42)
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
					mrow.add_theme_constant_override("separation", 8)
					content.add_child(mrow)
					var ml := Label.new()
					ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					ml.text = "%s [%s] 单价 %d 灵石 (持有 %d)" % [mdef.name, trend, unit_p, cnt]
					mrow.add_child(ml)
					var sb := Button.new()
					sb.text = "售出×1 (+%d)" % unit_p
					sb.custom_minimum_size = Vector2(130, 34)
					sb.disabled = cnt <= 0
					InkTheme.apply_button_variant(sb, "gold" if cnt > 0 else "default")
					sb.pressed.connect(func():
						msg.text = GameState.sell_item_at_market(mid, 1)
						render_tab_ref[0].call("market")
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
					if b.done and b.accepted:
						bb.text = "交付领赏"
						InkTheme.apply_button_variant(bb, "gold")
						bb.pressed.connect(func():
							b.accepted = false
							var mult := 1.2 if GameState.destiny.id == "qingyun" else 1.0
							GameState.spirit_stones += int(float(b.reward) * mult)
							GameState.reputation += int(float(b.rep) * mult)
							msg.text = "悬赏交付！获赏金 %d 灵石！" % int(float(b.reward) * mult)
							render_tab_ref[0].call("bounty")
						)
					elif b.accepted:
						bb.text = "已接取 讨伐中"
						bb.disabled = true
					else:
						bb.text = "接取悬赏"
						InkTheme.apply_button_variant(bb, "primary")
						bb.pressed.connect(func(): b.accepted = true; msg.text = "已接下【%s】！" % b.title; render_tab_ref[0].call("bounty"))
					brow.add_child(bb)

	render_tab_ref[0] = render_tab
	for tspec in tab_specs:
		var tb := Button.new()
		tb.text = tspec[0]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(render_tab.bind(tspec[1]))
		tab_btns[tspec[1]] = tb
		tabs.add_child(tb)

	var first_tab = initial_tab if initial_tab != "" else str(tab_specs[0][1])
	render_tab.call(first_tab)

func _build_task_panel() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.position = Vector2(14, 68)
	panel.custom_minimum_size = Vector2(258, 0)
	InkTheme.apply_ink_panel(panel, 10.0)
	add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	panel.add_child(box)
	var header: HBoxContainer = HBoxContainer.new()
	box.add_child(header)
	var title: Label = Label.new()
	title.text = "宗门待办"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_task_toggle = Button.new()
	_task_toggle.text = "收起"
	header.add_child(_task_toggle)
	_task_content = VBoxContainer.new()
	box.add_child(_task_content)
	_task_toggle.pressed.connect(func():
		_task_collapsed = not _task_collapsed
		_task_content.visible = not _task_collapsed
		_task_toggle.text = "展开" if _task_collapsed else "收起"
	)

func _refresh_tasks() -> void:
	if _task_content == null:
		return
	for child in _task_content.get_children():
		_task_content.remove_child(child)
		child.queue_free()
	var tasks: Array[Dictionary] = GameState.get_active_tracked_tasks()
	for i in range(mini(5, tasks.size())):
		var task: Dictionary = tasks[i]
		var row: HBoxContainer = HBoxContainer.new()
		_task_content.add_child(row)
		var label: Label = Label.new()
		label.text = "%s  %s" % [str(task.get("title", "")), str(task.get("progress_text", task.get("progress", "")))]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(label)
		var action: String = str(task.get("action_type", ""))
		if bool(task.get("claimable", false)):
			var claim_button: Button = Button.new()
			claim_button.text = "领奖"
			InkTheme.apply_button_variant(claim_button, "gold")
			row.add_child(claim_button)
			claim_button.pressed.connect(_claim_task.bind(str(task.get("id", "")), str(task.get("reward_text", ""))))
		elif action == "modal" or action == "claim" or not bool(task.get("done", false)):
			var button: Button = Button.new()
			button.text = "破境" if action == "modal" else ("领奖" if action == "claim" else "指引")
			row.add_child(button)
			button.pressed.connect(_task_action.bind(action, str(task.get("action_arg", ""))))

func _claim_task(task_id: String, reward_text: String) -> void:
	if not GameState.has_method("claim_tracked_task_reward"):
		_show_notice("暂时无法领取奖励。")
		return
	var result: Variant = GameState.call("claim_tracked_task_reward", task_id)
	if result is Dictionary and bool(result.get("ok", false)):
		_show_notice(str(result.get("message", reward_text if not reward_text.is_empty() else "奖励已领取")))
		_refresh_hud()
		_refresh_tasks()
	else:
		_show_notice(str(result.get("message", "领取失败")) if result is Dictionary else "领取失败")

func _task_action(action: String, arg: String) -> void:
	if action == "modal":
		_open_manage_modal(arg)
	elif action == "claim":
		_show_notice("请前往城池的悬赏处交付领赏。")
	else:
		var hint: String = "前往城池接取悬赏并讨伐目标。"
		if arg == "first_win":
			hint = "在大地图寻找敌人，赢得首场战斗。"
		elif arg == "craft_pill":
			hint = "打开宗门，前往炼丹处炼制丹药。"
		_show_notice(hint)

func _show_notice(message: String) -> void:
	var dialog: AcceptDialog = AcceptDialog.new()
	dialog.dialog_text = message
	add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()

func _show_tutorial_step(step_idx: int) -> void:
	var steps: Array[String] = [
		"左键点击地图行军，抵达城池后可探索。",
		"修为满后点击顶部【可破境】或【功法】，前往破境台渡劫。",
		"进城后到收徒堂掷问仙骰，也可接取和交付悬赏。",
		"在弟子列表筛选、排序，并可托管同系徒孙。",
		"左侧宗门待办追踪任务，也可探索镇妖古塔。"
	]
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(dim)
	var card: PanelContainer = PanelContainer.new()
	card.position = Vector2(360, 245)
	card.size = Vector2(560, 230)
	InkTheme.apply_ink_panel(card, 18.0)
	dim.add_child(card)
	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	card.add_child(content)
	var title: Label = Label.new()
	title.text = "新手教程 %d/5" % (step_idx + 1)
	title.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	title.add_theme_font_size_override("font_size", InkTheme.fs(22))
	content.add_child(title)
	var body: Label = Label.new()
	body.text = steps[step_idx]
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("line_spacing", 8)
	body.add_theme_color_override("font_color", InkTheme.PAPER)
	content.add_child(body)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	content.add_child(buttons)
	if step_idx > 0:
		var previous: Button = Button.new()
		previous.text = "上一步"
		InkTheme.apply_button_variant(previous, "default")
		previous.pressed.connect(func():
			dim.queue_free()
			_show_tutorial_step(step_idx - 1)
		)
		buttons.add_child(previous)
	var skip: Button = Button.new()
	skip.text = "跳过教程"
	InkTheme.apply_button_variant(skip, "default")
	skip.pressed.connect(func():
		dim.queue_free()
		var message: String = GameState.complete_tutorial()
		_refresh_hud()
		_show_notice(message)
	)
	buttons.add_child(skip)
	var next: Button = Button.new()
	next.text = "完成" if step_idx == 4 else "下一步"
	InkTheme.apply_button_variant(next, "gold")
	next.pressed.connect(func():
		dim.queue_free()
		if step_idx < 4:
			_show_tutorial_step(step_idx + 1)
		else:
			var message: String = GameState.complete_tutorial()
			_refresh_hud()
			_show_notice(message)
	)
	buttons.add_child(next)

func _update_world_parties(delta: float) -> void:
	for caravan in GameState.world_caravans:
		if int(caravan.get("cooldown_days", 0)) > 0:
			continue
		var start: Vector2 = GameState._world_location_pos(str(caravan.get("from_loc", "")))
		var target: Vector2 = GameState._world_location_pos(str(caravan.get("to_loc", "")))
		var pos: Vector2 = caravan.get("pos", start)
		pos = pos.move_toward(target, float(caravan.get("speed", 40.0)) * delta * GameState.world_speed)
		caravan["pos"] = pos
		caravan["progress"] = 1.0 - pos.distance_to(target) / maxf(start.distance_to(target), 1.0)
		if pos.distance_to(target) < 0.01:
			if bool(caravan.get("escort_active", false)):
				var result: Dictionary = GameState.complete_caravan_escort(str(caravan.get("id", "")))
				_log_lbl.text = "护镖完成，获得灵石 %d" % int(result.get("stones", 0))
				_show_toast(_log_lbl.text)
			else:
				var old_from: String = str(caravan.get("from_loc", ""))
				caravan["from_loc"] = caravan.get("to_loc", "")
				caravan["to_loc"] = old_from
				caravan["progress"] = 0.0
	var raid: Dictionary = GameState.vein_raid_event
	if not bool(raid.get("active", false)):
		_chase_raid = false
		return
	var pos: Vector2 = raid.get("pos", Vector2.ZERO)
	var target: Vector2 = raid.get("target_pos", Vector2.ZERO)
	pos = pos.move_toward(target, 20.0 * delta * GameState.world_speed)
	raid["pos"] = pos
	if GameState.world_pos.distance_to(pos) < 34.0:
		raid["battle_pending"] = true
		_chase_raid = false
		GameState.world_paused = true
		var enemy: Dictionary = {"id": "vein_raid", "name": str(raid.get("attacker_name", "敌宗")) + "攻脉队", "faction_id": str(raid.get("attacker_faction", "")), "role_key": "enemy_sect", "is_vein_raid": true, "squads": [{"unit_id": "enemy_sect", "count": 7}, {"unit_id": "inner_tank", "count": 2}], "reward_stones": 0, "loot_pool": []}
		enter_battle.emit(enemy)
	elif pos.distance_to(target) < 0.01:
		var result: Dictionary = GameState.resolve_vein_raid(false)
		_log_lbl.text = str(result.get("msg", "灵脉受损"))

func _show_caravan(caravan: Dictionary) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.position = Vector2(390, 220)
	panel.custom_minimum_size = Vector2(500, 0)
	InkTheme.apply_ink_panel(panel, 10.0)
	_modal_layer.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	panel.add_child(box)
	var label: Label = Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = "商队遭遇：" + str(caravan.get("name", ""))
	box.add_child(label)
	for action in ["互通有无", "承接护镖", "截道劫镖", "离开"]:
		var button: Button = Button.new()
		button.text = action
		box.add_child(button)
		button.pressed.connect(func():
			var cid: String = str(caravan.get("id", ""))
			if action == "互通有无":
				var good_id: String = str(caravan.get("cargo_good", ""))
				var item: Dictionary = GameState.ITEM_DEFS.get(good_id, {})
				var nearest: String = ""
				var dist: float = INF
				for loc in GameState.TRADE_LOCATIONS:
					var d: float = GameState.world_pos.distance_to(GameState._world_location_pos(str(loc)))
					if d < dist:
						dist = d
						nearest = str(loc)
				var advice: String = "暂无可比较的商路价格"
				for source_good in GameState.get_trade_goods_for_location(str(caravan.get("from_loc", ""))):
					if str(source_good.get("id", "")) == good_id:
						for dest_good in GameState.get_trade_goods_for_location(nearest):
							if str(dest_good.get("id", "")) == good_id:
								var margin: int = int(dest_good.get("sell_price", 0)) - int(source_good.get("buy_price", 0))
								advice = "从出发地买入并在最近城池卖出，每件差价 %d 灵石%s" % [margin, "，可考虑跑商" if margin > 0 else "，不建议跑商"]
				label.text = "所载 %s x%d。%s" % [str(item.get("name", good_id)), int(caravan.get("cargo_count", 0)), advice]
			elif action == "承接护镖":
				var result: Dictionary = GameState.start_caravan_escort(cid)
				_log_lbl.text = str(result.get("msg", "")) + "，目标据点：" + str(caravan.get("to_loc", ""))
				panel.queue_free()
			elif action == "截道劫镖":
				var result: Dictionary = GameState.raid_caravan_penalty(cid)
				_log_lbl.text = str(result.get("msg", "")) + "，势力关系大降"
				panel.queue_free()
			else:
				panel.queue_free()
		)

func _show_toast(msg: String, col: Color = Color("#f5d275")) -> void:
	var label: Label = Label.new()
	label.text = msg
	label.position = Vector2(320, 120)
	label.size = Vector2(640, 40)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", col)
	label.add_theme_font_size_override("font_size", 22)
	add_child(label)
	AudioMgr.play_sfx("level_up", -5.0, 0.04)
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", 75.0, 1.8)
	tween.tween_property(label, "modulate:a", 0.0, 1.8)
	tween.chain().tween_callback(label.queue_free)


func _show_stronghold(sh_id: String) -> void:
	var sh: Dictionary = GameState.strongholds.get(sh_id, {})
	if sh.is_empty():
		return
	var panel: PanelContainer = PanelContainer.new()
	panel.position = Vector2(380, 170)
	panel.custom_minimum_size = Vector2(520, 0)
	InkTheme.apply_ink_panel(panel, 12.0)
	_modal_layer.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var label: Label = Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(label)
	var owned: bool = str(sh.get("owner", "")) == "player"
	if not owned:
		label.text = "据点军情：%s\n守军战力：%d\n每日产税：灵石 %d，修为灵气 %d" % [str(sh.get("name", "")), int(sh.get("power", 0)), int(sh.get("daily_stones", 0)), int(sh.get("daily_qi", 0))]
		var attack: Button = Button.new()
		attack.text = "发起攻城战"
		InkTheme.apply_button_variant(attack, "gold")
		box.add_child(attack)
		attack.pressed.connect(func():
			var grp: Dictionary = GameState.get_stronghold_battle_group(sh_id)
			if not grp.is_empty():
				GameState.world_paused = true
				panel.queue_free()
				enter_battle.emit(grp)
		)
	else:
		var guard_id: String = str(sh.get("garrison_id", ""))
		var guard_text: String = "未驻守" if guard_id == "" else "驻守弟子不可用"
		for disciple: Dictionary in GameState.sect_roster:
			if str(disciple.get("id", "")) == guard_id and guard_id != "":
				guard_text = str(disciple.get("name", guard_id)) + ("（受伤，驻守无效）" if bool(disciple.get("wounded", false)) else "（驻守中）")
		label.text = "据点军情：%s\n累计税收：灵石 %d，修为灵气 %d\n驻守：%s" % [str(sh.get("name", "")), int(sh.get("stored_stones", 0)), int(sh.get("stored_qi", 0)), guard_text]
		var tax: Button = Button.new()
		tax.text = "收取税收"
		box.add_child(tax)
		tax.pressed.connect(func():
			var result: Dictionary = GameState.collect_stronghold_tax(sh_id)
			_show_toast(str(result.get("msg", "")) + "：灵石 %d，修为灵气 %d" % [int(result.get("stones", 0)), int(result.get("qi", 0))])
			panel.queue_free()
			_refresh_hud()
		)
		var choices: OptionButton = OptionButton.new()
		choices.add_item("选择驻守弟子")
		choices.set_item_metadata(0, "")
		for disciple: Dictionary in GameState.sect_roster:
			var did: String = str(disciple.get("id", ""))
			var unit: Dictionary = GameState.UNIT_DEFS.get(str(disciple.get("unit_id", "")), {})
			var assigned: bool = false
			for other_id in GameState.strongholds:
				var other: Dictionary = GameState.strongholds[other_id]
				if str(other.get("garrison_id", "")) == did:
					assigned = true
			if did != "" and not assigned and not bool(disciple.get("wounded", false)) and int(unit.get("tier", 1)) >= 2 and str(disciple.get("unit_id", "")) != "ancestor":
				choices.add_item(str(disciple.get("name", did)))
				choices.set_item_metadata(choices.item_count - 1, did)
		box.add_child(choices)
		var assign: Button = Button.new()
		assign.text = "指派驻守"
		box.add_child(assign)
		assign.pressed.connect(func():
			var did: String = str(choices.get_item_metadata(choices.selected))
			if did == "":
				_show_toast("请选择可驻守的弟子")
				return
			var result: Dictionary = GameState.assign_stronghold_garrison(sh_id, did)
			_show_toast(str(result.get("msg", "")))
			panel.queue_free()
			_refresh_hud()
		)
	var close: Button = Button.new()
	close.text = "关闭"
	close.pressed.connect(panel.queue_free)
	box.add_child(close)

func _show_checkin() -> void:
	var status: Dictionary = GameState.get_seven_day_checkin_status()
	var panel: PanelContainer = PanelContainer.new()
	panel.position = Vector2(250, 110)
	panel.custom_minimum_size = Vector2(780, 0)
	InkTheme.apply_ink_panel(panel, 12.0)
	_modal_layer.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title: Label = Label.new()
	title.text = "七日仙缘签到"
	title.add_theme_color_override("font_color", InkTheme.GOLD_BRIGHT)
	box.add_child(title)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for reward: Dictionary in status.get("rewards", []):
		var day: int = int(reward.get("day", 0))
		var state: String = "已领取" if day <= int(status.get("claimed_days", 0)) else ("今日可领" if bool(status.get("can_claim", false)) and day == int(status.get("next_day", 0)) else "待解锁")
		var card: PanelContainer = PanelContainer.new()
		card.custom_minimum_size = Vector2(175, 110)
		InkTheme.apply_ink_panel(card, 6.0)
		grid.add_child(card)
		var text: Label = Label.new()
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.text = "第%d天 %s\n%s%s\n%s" % [day, str(reward.get("title", "")), ("灵石 %d，" % int(reward.get("stones", 0))) if int(reward.get("stones", 0)) > 0 else "", str(reward.get("desc", "")), state]
		card.add_child(text)
	var buttons: HBoxContainer = HBoxContainer.new()
	box.add_child(buttons)
	for double_reward: bool in [false, true]:
		var button: Button = Button.new()
		button.text = "观仙影 双倍领取" if double_reward else "领取今日仙缘"
		button.disabled = not bool(status.get("can_claim", false))
		InkTheme.apply_button_variant(button, "gold" if not button.disabled else "default")
		buttons.add_child(button)
		button.pressed.connect(func():
			var claim: Callable = func():
				var result: Dictionary = GameState.claim_seven_day_checkin(double_reward)
				_show_toast(str(result.get("msg", "")))
				_refresh_hud()
				if is_instance_valid(panel):
					panel.queue_free()
			if double_reward:
				AdMgr.show_rewarded("checkin_double", claim, func(err: String): _show_toast(err))
			else:
				claim.call()
		)
	var close: Button = Button.new()
	close.text = "关闭"
	close.pressed.connect(panel.queue_free)
	buttons.add_child(close)
