extends SceneTree

func _init() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	var ink_pre: Node = root.get_node("InkTheme")
	gs.SAVE_PATH_FMT = "user://_smoke_save_%d.json"
	ink_pre.SETTINGS_PATH = "user://_smoke_settings.json"
	var main_scene: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main_scene)
	await process_frame

	# 0. AudioMgr 音效合成（含 v1.1.0 新增 3 种音效）
	var am: Node = root.get_node("AudioMgr")
	am.reduce_shake = false
	assert(am.get_sfx_count() >= 19, "AudioMgr sfx count mismatch")
	am.set_muted(true)
	assert(am.muted and not am.sfx_enabled, "AudioMgr muted getter/setter mismatch")
	am.set_muted(false)
	assert(not am.muted and am.sfx_enabled, "AudioMgr unmute mismatch")
	for sfx_key in ["ui_click", "sword_slash", "hit_crit", "edict_rain", "boss_warn", "victory", "tribulation_thunder", "alchemy_done", "event_chime", "beauty_chime", "tower_gong"]:
		assert(am.has_sfx(sfx_key), "Missing sfx: " + sfx_key)
	am.play_sfx("ui_click")

	# 1. 问道玉简、灵根、四堂与渡劫保底存档/读档验证
	main_scene.show_creation()
	await process_frame
	gs.player_name = "测试真君"
	gs.spirit_root = gs.SPIRIT_ROOTS[2] # 水灵根
	gs.sect_halls["alchemy_pavilion"] = 2
	gs.tribulation_pity = 20
	gs.world_wave = 2
	assert(gs.save_to_slot(1), "Save slot 1 failed")
	gs.player_name = "临时"
	gs.sect_halls["alchemy_pavilion"] = 1
	gs.tribulation_pity = 0
	gs.world_wave = 1
	assert(gs.load_from_slot(1), "Load slot 1 failed")
	assert(gs.player_name == "测试真君", "Loaded name mismatch")
	assert(int(gs.sect_halls.get("alchemy_pavilion", 1)) == 2, "Loaded sect_halls mismatch")
	assert(gs.tribulation_pity == 20, "Loaded tribulation_pity mismatch")
	assert(gs.world_wave == 2, "Loaded world_wave mismatch")
	gs.world_wave = 1
	gs.spawn_world_enemies()
	assert(gs.world_enemies.size() >= 5, "Missing ancient_golem enemy group")

	# 2. 四堂扩建、Lv2炼丹、大境界渡劫、九州奇遇结算
	main_scene.show_world_map(false)
	await process_frame
	var world_v: Control = main_scene._current_view
	world_v._open_save_menu("audio")
	await process_frame
	for _mc in world_v._modal_layer.get_children():
		_mc.queue_free()
	var hall_msg: String = gs.upgrade_sect_hall("preach_hall")
	assert(int(gs.sect_halls.get("preach_hall", 1)) == 2, "Hall upgrade failed: " + hall_msg)
	gs.add_item("blood_core", 1)
	var trib_pill_msg: String = gs.craft_alchemy("trib_pill")
	assert(trib_pill_msg.find("天劫护脉丹") >= 0, "Lv2 alchemy failed: " + trib_pill_msg)
	gs.realm_idx = 2
	gs.cultivation_qi = 300
	assert(gs.is_major_breakthrough(), "Realm 2->3 must be major tribulation")
	var trib_res: Dictionary = gs.attempt_tribulation("earth", true)
	assert(trib_res.has("ok") and trib_res.has("rate"), "Tribulation return invalid")
	var ev_msg: String = gs.resolve_world_event("ev_sword_stele", 0)
	assert(ev_msg.length() > 4, "World event resolution failed")

	# 3. 奇遇弹窗 + 4大玉简弹窗全页签验证
	var ev_dlg: Control = Control.new()
	ev_dlg.set_script(load("res://scripts/ui/event_dialog.gd"))
	ev_dlg.setup(gs.WORLD_EVENTS[0])
	root.add_child(ev_dlg)
	await process_frame
	ev_dlg.queue_free()

	var modal_res: GDScript = load("res://scripts/ui/manage_modals.gd")
	for tab in ["items", "spells", "sect", "beauty", "quests"]:
		var m: Control = Control.new()
		m.set_script(modal_res)
		m.open_tab(tab)
		root.add_child(m)
		await process_frame
		m.queue_free()

	# 3b. 宗门传承 + 红颜双修 + 12节点技能树 + 镇妖古塔
	var cands: Array = gs.roll_disciple_candidates()
	assert(cands.size() == 3, "Disciple candidates roll failed")
	var rec_msg: String = gs.recruit_lineage_disciple(cands[0], "leader")
	assert(rec_msg.find("拜入") >= 0, "Recruit lineage disciple failed: " + rec_msg)
	gs.cultivation_qi += 400
	gs.spirit_stones += 800
	var imp_msg: String = gs.impart_disciple(gs.lineage_disciples[0].id)
	assert(imp_msg.find("传功成功") >= 0, "Impart disciple failed: " + imp_msg)

	gs.spirit_stones += 500
	gs.alchemy_count = maxi(2, gs.alchemy_count)
	gs.complete_beauty_meet("yun_zhi")
	var un_b_msg: String = gs.unlock_beauty("yun_zhi")
	assert(un_b_msg.find("红颜") >= 0, "Unlock beauty failed: " + un_b_msg)
	gs.complete_beauty_bond("yun_zhi")
	assert(gs.get_beauty_portrait_key("yun_zhi") == "portrait_yun_zhi_bonded", "Bonded portrait not active")
	gs.toggle_beauty_skin("yun_zhi")
	assert(gs.get_beauty_portrait_key("yun_zhi") == "portrait_yun_zhi", "Skin toggle failed")
	gs.toggle_beauty_skin("yun_zhi")
	var dual_msg: String = gs.dual_cultivate_beauty("yun_zhi")
	assert(dual_msg.find("双修") >= 0, "Dual cultivate failed: " + dual_msg)

	gs.skill_points += 5
	for _k in range(2):
		assert(gs.upgrade_spell("sword_art"), "Upgrade sword_art failed")
	assert(gs.get_path_points("剑道") >= 3, "Path points mismatch")
	assert(gs.upgrade_spell("arrow_rain"), "Tier 2 spell unlock failed")
	assert(gs.reset_spells().find("洗点") >= 0, "Spell reset failed")

	var trun: Dictionary = gs.start_tower_run("spirit")
	assert(bool(trun.get("active", false)), "Tower run start failed")
	assert(str(gs.get_tower_diff_info().id) == "spirit", "Tower difficulty mismatch")
	trun["loot_stones"] = 200
	var shop_msg: String = gs.tower_shop_buy("debuff")
	assert(shop_msg.find("镇妖弱化符") >= 0, "Tower shop buy failed: " + shop_msg)
	var bl_list: Array = gs.get_tower_blessing_choices(3, true)
	assert(bl_list.size() == 3, "Tower blessing choices failed")
	gs.apply_tower_blessing(bl_list[0].id)
	var syn_dict: Dictionary = gs.get_tower_synergies()
	assert(syn_dict.has("tags"), "Tower synergies missing tags")
	var tower_eg: Dictionary = gs.build_tower_enemy_group(3, {"type": "boss", "mod_id": "thunder_domain"})
	assert(tower_eg.role_key == "boss_tiger", "Floor 3 must spawn boss_tiger")

	# 4. 塔内Boss战 + 掌门绝技(F) + 红颜同心援护(G) + 灵力神通
	main_scene.show_battle(tower_eg, true)
	await process_frame
	var battle: Control = main_scene._current_view
	battle._apply_formation("pojun")
	battle._set_phase("combat")
	battle._set_stance("engage")
	battle._cast_leader_skill()
	assert(battle._leader_skill_cd > 0.0, "Leader skill cooldown not triggered")
	battle._cast_beauty_skill()
	assert(battle._beauty_skill_cd > 0.0, "Beauty skill cooldown not triggered")
	battle._mana = 100.0
	battle._cast_edict("rain")
	battle._cast_edict("turtle")
	battle._mana = 100.0
	battle._cast_edict("five")
	assert(battle._canvas.edict_fx.size() >= 5, "Edict, leader & beauty VFX missing")
	for _i in range(10):
		battle._step_combat(0.1)
		await process_frame

	var fin_res: Dictionary = gs.finish_tower_run(true)
	assert(int(fin_res.stones) > 0, "Tower finish payout failed")

	# 5. v1.3.0 剧情剧场、奖励结算、seen_stories 存读档与镜头炫光验证
	var story_data_res: GDScript = load("res://scripts/data/story_data.gd")
	assert(story_data_res.STORIES.size() >= 16, "Expected >= 16 stories in StoryData")
	var sd: Control = Control.new()
	sd.set_script(load("res://scripts/ui/story_dialog.gd"))
	sd.setup("story_prologue", false)
	root.add_child(sd)
	await process_frame
	sd._on_skip()
	await process_frame
	assert(gs.has_seen_story("story_prologue"), "story_prologue should be marked seen")
	assert(gs.save_to_slot(2), "Save slot 2 failed")
	gs.seen_stories.clear()
	assert(gs.load_from_slot(2), "Load slot 2 failed")
	assert(gs.has_seen_story("story_prologue"), "Loaded seen_stories mismatch")

	battle._canvas.focus_camera(Vector2(760, 350), 1.15, 0.35)
	assert(battle._canvas.cam_target_zoom > 1.1, "Camera zoom target not set")
	assert(battle._canvas.flares.size() > 0 and battle._canvas.shockwaves.size() > 0, "Flares or shockwaves missing")

	var pgen: Node = root.get_node("PixelArtGen")
	for vk in ["flying_sword", "fire_talisman", "shield_ward", "array_sigil", "thunder_bolt", "slash_arc", "lotus_burst"]:
		assert(pgen.get_vfx_texture(vk) != null, "Missing VFX texture: " + vk)
	battle._apply_formation("qinglian")
	assert(battle._canvas.array_switch_timer > 0.0, "Formation switch animation not triggered")
	for sk in ["icon_skill_rain", "icon_skill_turtle", "icon_skill_thunder", "icon_skill_leader", "icon_skill_beauty"]:
		assert(pgen._load_pixel_png(sk) != null, "Missing skill icon: " + sk)
	battle._toggle_squad_drawer()
	assert(battle._squad_collapsed, "Squad drawer collapse failed")
	battle._toggle_squad_drawer()
	assert(not battle._squad_collapsed, "Squad drawer expand failed")
	battle._show_skill_detail("rain")
	assert(battle._skill_detail_panel.visible, "Skill detail popup not visible")
	battle._hide_skill_detail()
	assert(not battle._skill_detail_panel.visible, "Skill detail popup did not hide")

	# 6. v1.5.0 统一设置、四季与市场行情验证
	var ink: Node = root.get_node("InkTheme")
	ink.apply_settings("mobile", "medium")
	assert(ink.ui_mode == "mobile" and ink.quality_level == "medium", "Settings apply failed")
	ink.load_settings()
	assert(ink.ui_mode == "mobile" and ink.quality_level == "medium", "Settings load mismatch")
	ink.apply_settings("pc", "high")
	var season: Dictionary = gs.get_season_info()
	assert(season.has("name") and season.has("desc"), "Season info invalid")
	gs.add_item("spirit_herb", 1)
	var m_msg: String = gs.sell_item_at_market("spirit_herb")
	assert(m_msg.find("灵石") >= 0, "Market sell failed: " + m_msg)

	# 7. v1.6.0 专属状态图标与独立城池场景地图验证
	for ik in ["hp", "mana", "demon_qi", "stones", "disciple", "qi"]:
		assert(pgen._load_pixel_png("icon_" + ik) != null, "Missing status icon: icon_" + ik)
	main_scene.show_city(gs.settlements[0])
	await process_frame
	var city_fuyun: Control = main_scene._current_view
	city_fuyun._open_facility_modal("alchemy", "炼丹阁")
	await process_frame
	assert(city_fuyun._modal_layer.get_child_count() > 0, "City facility modal did not open")
	city_fuyun._open_facility_modal("halls", "宗门建设")
	await process_frame
	assert(city_fuyun._modal_layer.get_child_count() > 0, "City halls modal did not open")
	city_fuyun._open_facility_modal("recruit", "收徒堂")
	await process_frame
	assert(city_fuyun._modal_layer.get_child_count() > 0, "City recruit modal did not open")
	main_scene.show_city(gs.settlements[1])
	await process_frame
	var city_qy: Control = main_scene._current_view
	city_qy._open_facility_modal("sell_market", "灵材行")
	await process_frame
	assert(city_qy._modal_layer.get_child_count() > 0, "City sell_market modal did not open")

	# 8. v1.8.0 天命问仙骰收徒与四档品阶校验
	gs.spirit_stones += 600
	var dice_res: Dictionary = gs.roll_recruit_dice(5)
	assert(bool(dice_res.get("ok", false)) and dice_res.rolls.size() == 5, "Roll 5 dice failed")
	var blue_mock: Dictionary = {
		"ok": true, "total": 6, "rolls": [3, 3],
		"tier": gs.get_talent_tier_by_sum(6), "can_inner": false,
		"name": "陆青崖", "trait": gs.DISCIPLE_TRAITS[0], "portrait": "portrait_male"
	}
	assert(gs.assign_recruited_disciple(blue_mock, "inner_sword").find("蓝品") >= 0, "Blue tier must not enter inner sect")
	assert(gs.assign_recruited_disciple(blue_mock, "outer_disciple").find("外门") >= 0, "Blue tier outer assign failed")
	var gold_mock: Dictionary = {
		"ok": true, "total": 20, "rolls": [4, 4, 4, 4, 4],
		"tier": gs.get_talent_tier_by_sum(20), "can_inner": true,
		"name": "沈星河", "trait": gs.DISCIPLE_TRAITS[0], "portrait": "portrait_female"
	}
	assert(gs.assign_recruited_disciple(gold_mock, "outer_disciple").find("外门") >= 0, "Gold tier outer assign failed")
	assert(gs.assign_recruited_disciple(gold_mock, "inner_sword").find("内门剑修") >= 0, "Gold tier inner assign failed")

	# 9. v1.9.0 真物理玉骰盘仿真测试
	var tray_c: Control = Control.new()
	tray_c.set_script(load("res://scripts/ui/dice_tray_canvas.gd"))
	root.add_child(tray_c)
	tray_c.start_roll([5, 4, 6], Color("#f2c96b"))
	for _step in range(120):
		tray_c.step_sim(0.05)
		if not tray_c.is_rolling():
			break
	assert(not tray_c.is_rolling(), "DiceTrayCanvas did not settle within 6s")
	tray_c.queue_free()

	# 10. v2.0.0 弟子个体名册 + 伤害占比功勋与修为奖励 + 突破/晋升/降级测试
	gs.new_game_defaults()
	assert(gs.sect_roster.size() >= 2, "sect_roster should be seeded on new game")
	var r_hi: Dictionary = gs.sect_roster[0]
	var r_lo: Dictionary = gs.sect_roster[1]
	var rid_hi: String = str(r_hi.get("id", ""))
	var rid_lo: String = str(r_lo.get("id", ""))
	var qi_hi_before: int = int(r_hi.get("qi", 0))
	var merit_hi_before: int = int(r_hi.get("merit", 0))
	var qi_lo_before: int = int(r_lo.get("qi", 0))
	var merit_lo_before: int = int(r_lo.get("merit", 0))
	var enemy_g: Dictionary = {"name": "幽冥妖群", "tier": 1, "reward_stones": 80, "reward_qi": 60}
	var rew: Dictionary = gs.gain_battle_rewards(true, enemy_g, {}, 2, {rid_hi: 900, rid_lo: 100})
	var r_hi_after: Dictionary = gs.get_roster_disciple(rid_hi)
	var r_lo_after: Dictionary = gs.get_roster_disciple(rid_lo)
	assert(int(r_hi_after.get("qi", 0)) - qi_hi_before > int(r_lo_after.get("qi", 0)) - qi_lo_before, "High-DPS disciple should earn more qi")
	assert(int(r_hi_after.get("merit", 0)) - merit_hi_before > int(r_lo_after.get("merit", 0)) - merit_lo_before, "High-DPS disciple should earn more merit")
	var contrib_arr: Array = rew.get("roster_contrib", [])
	assert(contrib_arr.size() >= 2, "roster_contrib should record both combatants")

	# 精准阵亡扣减测试：指定 rid_lo 阵亡时，rid_lo 必须被移除而 rid_hi 保留
	var lo_uid: String = str(r_lo_after.get("unit_id", "outer_disciple"))
	gs.gain_battle_rewards(false, enemy_g, {lo_uid: 1}, 0, {rid_hi: 500, rid_lo: 100}, [rid_lo])
	assert(gs.get_roster_disciple(rid_lo).is_empty(), "Exact lost roster_id should be removed on death")
	assert(not gs.get_roster_disciple(rid_hi).is_empty(), "Surviving roster_id must remain")

	# promote_disciple 不应净增名册人数
	var roster_cnt_before: int = gs.sect_roster.size()
	gs.spirit_stones += 500
	for sq in gs.squads:
		sq["xp"] = 999
	gs.promote_disciple("outer_disciple", "inner_sword")
	assert(gs.sect_roster.size() == roster_cnt_before, "promote_disciple must not duplicate disciple in sect_roster")

	# 蓝品不可进内门，紫品+80功勋可进内门，160功勋+练气后期(或筑基)可升长老，降级回外门，突破+40寿元
	var blue_d: Dictionary = gs._make_roster_disciple("outer_disciple", "蓝品测试", "blue", "portrait_male", "剑心通明")
	gs.sect_roster.append(blue_d)
	var blue_rid: String = str(blue_d.get("id", ""))
	blue_d["merit"] = 120
	assert(gs.promote_roster_to_inner(blue_rid, "inner_sword").find("紫") >= 0 or gs.promote_roster_to_inner(blue_rid, "inner_sword").find("内门") >= 0, "Blue disciple should be blocked from inner")
	assert(str(gs.get_roster_disciple(blue_rid).get("unit_id", "")) == "outer_disciple", "Blue disciple must stay outer")

	var purp_d: Dictionary = gs._make_roster_disciple("outer_disciple", "紫品测试", "purple", "portrait_female", "剑心通明")
	gs.sect_roster.append(purp_d)
	var purp_rid: String = str(purp_d.get("id", ""))
	purp_d["qi"] = 999
	purp_d["merit"] = 300
	var ls_before: int = int(purp_d.get("lifespan", 0))
	var bt_msg: String = gs.breakthrough_roster_disciple(purp_rid)
	assert(int(gs.get_roster_disciple(purp_rid).get("realm_idx", 0)) == 1, "Disciple breakthrough failed: " + bt_msg)
	assert(int(gs.get_roster_disciple(purp_rid).get("lifespan", 0)) == ls_before + 40, "Breakthrough should add +40 lifespan")
	var in_msg: String = gs.promote_roster_to_inner(purp_rid, "inner_sword")
	assert(str(gs.get_roster_disciple(purp_rid).get("unit_id", "")) == "inner_sword", "Purple promote to inner failed: " + in_msg)
	var el_msg: String = gs.promote_roster_to_elder(purp_rid)
	assert(str(gs.get_roster_disciple(purp_rid).get("unit_id", "")) == "outer_elder", "Promote to elder failed: " + el_msg)
	var dm_msg: String = gs.demote_roster_to_outer(purp_rid)
	assert(str(gs.get_roster_disciple(purp_rid).get("unit_id", "")) == "outer_disciple", "Demote to outer failed: " + dm_msg)
	gs.sync_squads_from_roster()
	var outer_cnt: int = 0
	for sq in gs.squads:
		if str(sq.get("unit_id", "")) == "outer_disciple":
			outer_cnt += int(sq.get("count", 0))
	assert(outer_cnt >= 1, "sync_squads_from_roster should keep outer_disciple count synced")

	# 11. v2.1.0 外门三维 vs 内门四维精养 + 掌门亲传与拜师自动托管
	gs.new_game_defaults()
	var outer_blue: Dictionary = gs._make_roster_disciple("outer_disciple", "外门蓝", "blue", "portrait_male", "剑心通明")
	var outer_red: Dictionary = gs._make_roster_disciple("outer_disciple", "外门红", "red", "portrait_male", "剑心通明")
	var st_ob: Dictionary = gs.get_roster_disciple_stats(outer_blue)
	var st_or: Dictionary = gs.get_roster_disciple_stats(outer_red)
	assert(not bool(st_ob.get("is_inner", true)) and int(st_or.get("atk", 0)) > int(st_ob.get("atk", 0)), "Outer disciple 3-stats must scale with talent")
	gs.sect_roster.append(outer_blue)
	var ob_rid: String = str(outer_blue.get("id", ""))
	gs.add_item("iron_sword", 2)
	assert(gs.equip_roster_item(ob_rid, "weapon", "iron_sword").find("内门") >= 0, "Outer disciple must be blocked from equip")
	assert(gs.upgrade_roster_spell(ob_rid, "sword_art").find("内门") >= 0, "Outer disciple must be blocked from spell")
	assert(gs.feed_roster_pill(ob_rid, "qi_pill").find("内门") >= 0, "Outer disciple must be blocked from pill")

	# 内门亲传与托管（v2.2.0 同系相传：剑修收剑修、跨系拦截）
	var mentor_d: Dictionary = gs._make_roster_disciple("inner_sword", "大师兄", "gold", "portrait_male", "剑心通明")
	var tank_d: Dictionary = gs._make_roster_disciple("inner_tank", "体修师弟", "purple", "portrait_male", "玄龟甲骨")
	var app_d: Dictionary = gs._make_roster_disciple("inner_sword", "小师妹", "purple", "portrait_female", "剑心通明")
	mentor_d["merit"] = 300
	tank_d["merit"] = 300
	app_d["merit"] = 300
	gs.sect_roster.append(mentor_d)
	gs.sect_roster.append(tank_d)
	gs.sect_roster.append(app_d)
	var m_rid: String = str(mentor_d.get("id", ""))
	var t_rid: String = str(tank_d.get("id", ""))
	var a_rid: String = str(app_d.get("id", ""))
	var pd_msg: String = gs.set_roster_as_player_direct(m_rid)
	assert(str(mentor_d.get("mentor_mode", "")) == "player", "set_roster_as_player_direct failed: " + pd_msg)
	assert(gs.assign_roster_to_mentor(t_rid, m_rid).find("同系") >= 0, "Cross-branch mentoring must be blocked")
	var am_msg: String = gs.assign_roster_to_mentor(a_rid, m_rid)
	assert(str(app_d.get("mentor_mode", "")) == "auto" and str(app_d.get("mentor_id", "")) == m_rid, "Same-branch assign_roster_to_mentor failed: " + am_msg)

	# 装备/功法/丹药四维养成
	var inv_cnt := func(iid: String) -> int:
		var tot: int = 0
		for it in gs.inventory:
			if str(it.get("item_id", "")) == iid:
				tot += int(it.get("count", 0))
		return tot
	var st_before: Dictionary = gs.get_roster_disciple_stats(mentor_d)
	var bag_sw_before: int = inv_cnt.call("iron_sword")
	gs.equip_roster_item(m_rid, "weapon", "iron_sword")
	assert(inv_cnt.call("iron_sword") == bag_sw_before - 1, "Equipping should consume 1 item from bag")
	gs.upgrade_roster_spell(m_rid, "sword_art")
	gs.add_item("calm_pill", 1)
	gs.feed_roster_pill(m_rid, "calm_pill")
	var st_after: Dictionary = gs.get_roster_disciple_stats(mentor_d)
	assert(int(st_after.get("atk", 0)) > int(st_before.get("atk", 0)), "Equip+spell+pill must raise inner disciple atk")
	gs.unequip_roster_item(m_rid, "weapon")
	assert(inv_cnt.call("iron_sword") == bag_sw_before, "Unequipping should return item to bag")

	# 跨日自动养成：托管弟子修为增长 + 自动穿戴背包法宝 + 记录 last_auto_log
	gs.add_item("cloud_robe", 1)
	var a_qi_before: int = int(app_d.get("qi", 0))
	gs.day_minutes = 23 * 60 + 50
	gs.advance_time(20.0)
	assert(int(app_d.get("qi", 0)) > a_qi_before, "Daily auto-cultivation should grant qi to mentored disciple")
	assert(str(app_d.get("equip", {}).get("robe", "")) == "cloud_robe", "Daily auto-cultivation should auto-equip robe")
	assert(str(app_d.get("last_auto_log", "")) != "", "Daily auto-cultivation should write last_auto_log")

	# 降级外门：退还装备 + 解除名下徒弟托管
	var bag_before_demote: int = inv_cnt.call("iron_sword")
	gs.equip_roster_item(m_rid, "weapon", "iron_sword")
	gs.demote_roster_to_outer(m_rid)
	assert(inv_cnt.call("iron_sword") == bag_before_demote, "Demote must return equipped weapon to bag")
	assert(str(app_d.get("mentor_mode", "")) == "none", "Demoting mentor must unassign apprentices")

	# 存档读档保留新字段
	assert(gs.save_to_slot(2), "Save slot 2 failed")
	assert(gs.load_from_slot(2), "Load slot 2 failed")
	var loaded_app: Dictionary = gs.get_roster_disciple(a_rid)
	assert(str(loaded_app.get("equip", {}).get("robe", "")) == "cloud_robe", "Save/load must preserve disciple equip")

	# 12. v2.2.0 徒孙升长老出师 + 大地图6生态刷怪安全距离/加速复活 + 音量滑块持久化
	var app2: Dictionary = gs._make_roster_disciple("inner_sword", "晋升徒孙", "purple", "portrait_female", "剑心通明")
	app2["realm_idx"] = 2
	app2["merit"] = 300
	gs.sect_roster.append(app2)
	var m2: Dictionary = gs._make_roster_disciple("inner_sword", "剑系亲传", "gold", "portrait_male", "剑心通明")
	gs.sect_roster.append(m2)
	gs.set_roster_as_player_direct(str(m2.id))
	gs.assign_roster_to_mentor(str(app2.id), str(m2.id))
	gs.promote_roster_to_elder(str(app2.id))
	assert(str(app2.get("mentor_mode", "")) == "none", "Promoting auto disciple to elder must clear auto-mentor")

	gs.new_game_defaults()
	assert(gs.world_enemies.size() >= 6, "Overworld should spawn 6 ecological enemy groups")
	for eg in gs.world_enemies:
		for st in gs.settlements:
			assert((eg.pos as Vector2).distance_to(st.pos) >= 134.0, "Enemy spawn too close to settlement")
	# 模拟剩余不足 3 群且队列中有 2 天后复活的敌群，跨日应加速至 1 天内提前复活
	while gs.world_enemies.size() > 2:
		gs.world_enemies.pop_back()
	gs.enemy_respawns.clear()
	gs.enemy_respawns.append({"id": "e3", "days": 2})
	gs.day_minutes = 23 * 60 + 55
	gs.advance_time(10.0)
	var has_e3: bool = false
	for eg in gs.world_enemies:
		if str(eg.id) == "e3":
			has_e3 = true
	assert(has_e3, "Accelerated respawn should bring back e3 when < 3 enemies remain")

	var am2: Node = root.get_node("AudioMgr")
	am2.set_bgm_enabled(true)
	am2.set_bgm_volume(0.45)
	am2.set_sfx_volume(0.65)
	ink_pre.save_settings()
	am2.set_bgm_volume(0.95)
	ink_pre.load_settings()
	assert(absf(am2.bgm_volume - 0.45) < 0.02 and absf(am2.sfx_volume - 0.65) < 0.02, "Audio volume settings round-trip failed")

	# 13. v2.3.0 新手教程幂等赠礼 + 修为满破境任务置顶 + 铁路大亨II古风MP3加载
	gs.new_game_defaults()
	assert(not gs.tutorial_done, "New game should start with tutorial_done = false")
	var st_pre_tut: int = gs.spirit_stones
	var tut_msg: String = gs.complete_tutorial()
	assert(gs.tutorial_done and gs.spirit_stones == st_pre_tut + 200, "complete_tutorial failed: " + tut_msg)
	gs.complete_tutorial()
	assert(gs.spirit_stones == st_pre_tut + 200, "complete_tutorial must be idempotent")

	gs.cultivation_qi = 138
	assert(gs.can_breakthrough(), "138/100 qi must allow breakthrough")
	var tasks: Array[Dictionary] = gs.get_active_tracked_tasks()
	assert(tasks.size() > 0 and str(tasks[0].get("id", "")) == "bt_ready", "Breakthrough task must be pinned first when qi is full")

	am2.play_bgm("world")
	assert(am2._cur_bgm_track == "world" and am2._bgm_player.stream != null, "World GuFeng MP3 BGM failed to load")
	am2.play_bgm("battle")
	assert(am2._cur_bgm_track == "battle" and am2._bgm_player.stream != null, "Battle GuFeng MP3 BGM failed to load")

	# 14. v2.4.0 无尽镇妖古塔动态无限层与渐进难度曲线
	gs.start_tower_run("normal")
	var f15: Dictionary = gs.ensure_tower_floor(15)
	assert(int(f15.get("floor", 0)) == 15 and gs.active_tower_run.get("floors", []).size() >= 15, "Endless tower must generate floor 15")
	var eg1: Dictionary = gs.build_tower_enemy_group(1, {"type": "battle", "mod_id": "thunder_domain"})
	var eg5: Dictionary = gs.build_tower_enemy_group(5, {"type": "battle", "mod_id": "thunder_domain"})
	var eg15: Dictionary = gs.build_tower_enemy_group(15, {"type": "boss", "mod_id": "thunder_domain"})
	assert(float(eg15.get("wave_scale", 0.0)) > float(eg5.get("wave_scale", 0.0)) and float(eg5.get("wave_scale", 0.0)) > float(eg1.get("wave_scale", 0.0)), "Endless tower difficulty must scale smoothly upwards")

	# 15. v2.5.0 TapTap H5 激励视频广告位与 6 大痛点发奖 + 每日限额重置
	gs.new_game_defaults()
	var ad_mgr: Node = root.get_node("AdMgr")
	assert(ad_mgr.REWARDED_SPACE_ID == "1065044", "TapTap ad space ID must match 1065044")
	var stones_pre_ad: int = gs.spirit_stones
	var ad_ok: Array[bool] = [false]
	ad_mgr.show_rewarded("supply_gift", func():
		gs.claim_ad_supply_gift()
		ad_ok[0] = true
	)
	assert(ad_ok[0] and gs.spirit_stones == stones_pre_ad + 280, "supply_gift reward failed")
	assert(gs.get_ad_remaining("supply_gift") == gs.get_ad_limit("supply_gift") - 1, "ad daily remaining count mismatch")

	# 伤员治愈与战利品翻倍
	gs.sect_roster[0]["wounded"] = true
	gs.sync_squads_from_roster()
	gs.claim_ad_full_heal()
	assert(gs.get_total_wounded() == 0, "full_heal ad should heal all wounded")
	var st_dbl: int = gs.spirit_stones
	gs.claim_ad_battle_double(100, 50)
	assert(gs.spirit_stones == st_dbl + 100, "battle_double should grant extra stones")

	# 渡劫护脉 +20% 与红颜双修重置
	var base_rate: int = gs.get_tribulation_rate(false, "human")
	gs.ad_tribulation_boost = true
	var boost_rate: int = gs.get_tribulation_rate(false, "human")
	assert(boost_rate >= mini(98, base_rate + 20), "ad_tribulation_boost should raise tribulation rate")
	gs.beauties_state["su_qingli"] = {"met": true, "unlocked": true, "affinity": 60, "dual_day": gs.day_count}
	gs.reset_beauty_dual_cooldown("su_qingli")
	assert(int(gs.beauties_state["su_qingli"].get("dual_day", 0)) == -1, "beauty_dual_reset failed")

	# 每日限额拦截与跨日清空
	while gs.can_watch_ad("supply_gift"):
		gs.record_ad_watch("supply_gift")
	var blocked_msg: Array[String] = [""]
	ad_mgr._last_show_ms = -9999
	ad_mgr.show_rewarded("supply_gift", func(): pass, func(m: String): blocked_msg[0] = m)
	assert(blocked_msg[0] != "", "Daily ad limit must trigger fail callback")
	gs.day_minutes = 23 * 60 + 55
	gs.advance_time(10.0)
	assert(gs.can_watch_ad("supply_gift"), "Daily ad counts must reset on day rollover")

	# 16. v2.6.0 骑砍经济循环、战利品真入账、跨城跑商与目标一键领奖
	gs.new_game_defaults()
	var before_inventory: Array = gs.inventory.duplicate(true)
	var reward_v26: Dictionary = gs.gain_battle_rewards(true, {"name": "测试", "loot_pool": ["wolf_fang", "wolf_fang", "wolf_fang"]}, {}, 1)
	for loot_id in reward_v26.get("loot", []):
		var old_count: int = 0
		var new_count: int = 0
		for item in before_inventory:
			if str(item.get("item_id", "")) == str(loot_id): old_count += int(item.get("count", 0))
		for item in gs.inventory:
			if str(item.get("item_id", "")) == str(loot_id): new_count += int(item.get("count", 0))
		assert(new_count - old_count == reward_v26.loot.count(loot_id), "Battle loot must enter inventory")
	assert(gs.TRADE_LOCATIONS.size() == 4, "Four trade locations required")
	var routes_v26: Array = gs.get_best_trade_routes("fuyun_gate")
	var route_v26: Dictionary = routes_v26[0]
	assert(int(route_v26.unit_profit) > 0, "Trade route must be profitable")
	gs.spirit_stones = 10000
	var trade_before: int = gs.spirit_stones
	assert(bool(gs.buy_trade_good("fuyun_gate", str(route_v26.good_id), 1).get("ok", false)))
	assert(bool(gs.sell_trade_good(str(route_v26.target_id), str(route_v26.good_id), 1).get("ok", false)))
	assert(gs.spirit_stones > trade_before, "Trade must earn stones")
	gs.spirit_stones = 10000
	gs.day_minutes = 1439
	gs.advance_time(2.0)
	assert(gs.spirit_stones < 10000, "Daily upkeep must be charged")
	gs.spirit_stones = 0
	gs.day_minutes = 1439
	gs.advance_time(2.0)
	assert(gs.spirit_stones >= 0, "Upkeep cannot make stones negative")
	assert(bool(gs.claim_tracked_task_reward("first_win").get("ok", false)))
	assert(not bool(gs.claim_tracked_task_reward("first_win").get("ok", false)))
	gs.realm_idx = 2
	gs.cultivation_qi = 999999
	gs.attempt_breakthrough()
	assert(gs.realm_idx == 2, "Major breakthrough requires tribulation")

	# 17. v2.7-2.9 修仙骑砍完全体：势力外交、移速负重、俘虏处置、活商队、灵脉反扑、三军号令
	gs.new_game_defaults()
	var base_spd: float = gs.get_party_move_speed()
	gs.add_item("cloud_tea", 10)
	var heavy_spd: float = gs.get_party_move_speed()
	assert(heavy_spd < base_spd, "Trade cargo weight must slow down party move speed")
	gs.change_faction_relation("qingyun_guild", 50, "测试结盟")
	var ally_buy_mult: float = gs.get_trade_price_multiplier_by_faction("qingyun_market", true)
	assert(ally_buy_mult < 0.90, "Ally faction must grant trade buy discount")

	var reward_v27: Dictionary = gs.gain_battle_rewards(true, {"name": "赤阳巡山队", "faction_id": "chiyang_sect", "loot_pool": ["wolf_fang"]}, {}, 3)
	var caps: Array = reward_v27.get("captives", [])
	assert(caps.size() >= 1, "Battle victory with kills must yield captives")
	var roster_pre: int = gs.sect_roster.size()
	var cap_recruit: Dictionary = gs.resolve_battle_captive(caps[0], "recruit")
	assert(bool(cap_recruit.get("ok", false)) and gs.sect_roster.size() == roster_pre + 1, "Captive recruit must add outer disciple")
	var st_ransom_pre: int = gs.spirit_stones
	var cap_ransom: Dictionary = gs.resolve_battle_captive({"id": "cap_t", "name": "俘虏甲", "quality": "blue", "role": "散修", "ransom_stones": 100, "faction_id": "chiyang_sect"}, "ransom")
	assert(bool(cap_ransom.get("ok", false)) and gs.spirit_stones == st_ransom_pre + 100, "Captive ransom must grant stones")
	var rel_pre: int = gs.get_faction_relation("chiyang_sect")
	var cap_release: Dictionary = gs.resolve_battle_captive({"id": "cap_r", "name": "俘虏乙", "quality": "blue", "role": "散修", "ransom_stones": 100, "faction_id": "chiyang_sect"}, "release")
	assert(bool(cap_release.get("ok", false)) and gs.get_faction_relation("chiyang_sect") > rel_pre, "Captive release must boost faction relation")

	gs.init_world_caravans()
	assert(gs.world_caravans.size() == 2, "Must init 2 world caravans")
	assert(bool(gs.start_caravan_escort("caravan_qingyun").get("ok", false)), "Start escort must succeed")
	var st_esc_pre: int = gs.spirit_stones
	var esc_done: Dictionary = gs.complete_caravan_escort("caravan_qingyun")
	assert(bool(esc_done.get("ok", false)) and gs.spirit_stones > st_esc_pre, "Complete escort must pay reward")
	var qg_pre: int = gs.get_faction_relation("qingyun_guild")
	var raid_res: Dictionary = gs.raid_caravan_penalty("caravan_frost")
	assert(bool(raid_res.get("ok", false)) and gs.get_faction_relation("frost_pavilion") < 5, "Raid caravan must drop faction relation")
	assert(qg_pre == gs.get_faction_relation("qingyun_guild"), "Raiding frost caravan should not drop qingyun relation")

	gs.controlled_veins["luoxia_vein"] = {"claimed": true, "stored_stones": 80, "stored_qi": 40}
	assert(gs.trigger_vein_raid_if_eligible(true), "Force vein raid must trigger when controlled vein exists")
	assert(bool(gs.vein_raid_event.get("active", false)), "vein_raid_event must be active")
	var st_def_pre: int = gs.spirit_stones
	assert(bool(gs.resolve_vein_raid(true).get("ok", false)) and gs.spirit_stones > st_def_pre, "Defending vein raid must reward stones")

	gs.day_minutes = 1439
	gs.advance_time(2.0)
	var b_types: Array = []
	for b in gs.bounties:
		b_types.append(str(b.get("type", "")))
	assert("hunt" in b_types and "trade" in b_types and "escort" in b_types, "Daily bounties must rotate all 3 types")

	# 验证战斗三军号令切换
	main_scene.show_battle({"id": "e1", "name": "黑风岭妖狼群", "power": 250, "units": [{"id": "wolf", "count": 2}], "loot_pool": ["wolf_fang"]})
	await process_frame
	var bscreen: Node = main_scene._current_view
	bscreen.call("_set_phase", "combat")
	bscreen.call("_set_battle_order", "hold")
	assert(str(bscreen.get("_battle_order")) == "hold", "Battle order must switch to hold")
	bscreen.call("_set_battle_order", "focus_boss")
	assert(str(bscreen.get("_battle_order")) == "focus_boss", "Battle order must switch to focus_boss")
	main_scene.show_world_map()

	# 18. v3.0.0 敌宗据点攻占、客卿雇佣、制式换装与七日签到
	gs.new_game_defaults()
	var sh_cap: Dictionary = gs.capture_stronghold("chiyang_outpost")
	assert(bool(sh_cap.get("ok", false)), "Capture chiyang_outpost must succeed")
	assert(str(gs.strongholds["chiyang_outpost"].get("owner", "")) == "player", "Stronghold owner must become player")
	var inner_id: String = ""
	for rd in gs.sect_roster:
		if str(rd.get("rank", "")) in ["inner", "elder"]:
			inner_id = str(rd.get("id", ""))
			break
	if inner_id != "":
		assert(bool(gs.assign_stronghold_garrison("chiyang_outpost", inner_id).get("ok", false)), "Assign garrison must succeed")
	gs.day_minutes = 1439
	gs.advance_time(2.0)
	assert(int(gs.strongholds["chiyang_outpost"].get("stored_stones", 0)) > 0, "Stronghold must accumulate daily tax")
	var tax_res: Dictionary = gs.collect_stronghold_tax("chiyang_outpost")
	assert(bool(tax_res.get("ok", false)) and int(tax_res.get("stones", 0)) > 0, "Collect stronghold tax must grant stones")

	gs.spirit_stones = 5000
	var roster_pre_hire: int = gs.sect_roster.size()
	var hire_res: Dictionary = gs.hire_mercenary_guest("purple")
	assert(bool(hire_res.get("ok", false)) and gs.sect_roster.size() == roster_pre_hire + 1, "Hire purple guest must add disciple")
	assert(gs.spirit_stones == 5000 - 580, "Hire purple guest must cost 580 stones")
	var pwr_pre_arm: int = gs.estimate_player_power()
	var arm_res: Dictionary = gs.upgrade_sect_armory()
	assert(bool(arm_res.get("ok", false)) and gs.sect_armory_level == 1, "Upgrade armory must raise level to 1")
	assert(gs.estimate_player_power() > pwr_pre_arm, "Upgrade armory must increase player power")

	assert(gs.can_claim_seven_day_checkin(), "Day 1 checkin must be claimable")
	var c1: Dictionary = gs.claim_seven_day_checkin(false)
	assert(bool(c1.get("ok", false)) and gs.checkin_days_claimed == 1, "Claim Day 1 checkin failed")
	assert(not gs.can_claim_seven_day_checkin(), "Cannot claim twice in same game day")
	gs.day_minutes = 1439
	gs.advance_time(2.0)
	assert(gs.can_claim_seven_day_checkin(), "Next day checkin must unlock")
	var st_c2_pre: int = gs.spirit_stones
	var c2: Dictionary = gs.claim_seven_day_checkin(true)
	assert(bool(c2.get("ok", false)) and gs.checkin_days_claimed == 2 and gs.spirit_stones >= st_c2_pre + 700, "Double Day 2 checkin failed")

	assert(gs.save_to_slot(1), "Save v3.0.0 state failed")
	gs.new_game_defaults()
	assert(gs.load_from_slot(1), "Load v3.0.0 state failed")
	assert(str(gs.strongholds["chiyang_outpost"].get("owner", "")) == "player", "Loaded stronghold owner mismatch")
	assert(gs.sect_armory_level == 1 and gs.checkin_days_claimed == 2, "Loaded armory/checkin state mismatch")

	for _tmp in ["user://_smoke_save_1.json", "user://_smoke_save_2.json", "user://_smoke_settings.json"]:
		if FileAccess.file_exists(_tmp):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_tmp))

	print("SMOKE_DEEP_PASS")
	quit()
