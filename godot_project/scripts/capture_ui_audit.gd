extends SceneTree

const OUT_DIR := "e:/aigc/xiangsu/docs/audit_screens"

func _snap(fname: String) -> void:
	await create_timer(0.45).timeout
	for _i in range(3):
		await process_frame
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT_DIR + "/" + fname)
	print("CAPTURED:", fname)

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	await process_frame
	var gs: Node = root.get_node("GameState")
	var main_scene: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main_scene)

	# 1. 主菜单
	await _snap("01_title.png")
	gs.tutorial_done = true

	# 2. 九州大地图
	main_scene.show_world_map(false)
	await _snap("03_world_map.png")

	# 3. 浮云山门四堂建设
	var world: Control = main_scene._current_view
	world._open_settlement(gs.settlements[0], "halls")
	await _snap("04_sect_halls.png")
	for c in world._modal_layer.get_children():
		c.queue_free()

	# 4. 九州奇遇玉简弹窗
	world._trigger_world_event(0)
	await _snap("05_world_event.png")
	for c in world._modal_layer.get_children():
		c.queue_free()

	# 5. 大境界天劫渡劫仪式弹窗
	gs.realm_idx = 2
	gs.cultivation_qi = 260
	gs.add_item("trib_pill", 1)
	var modal_res: GDScript = load("res://scripts/ui/manage_modals.gd")
	var m_spells: Control = Control.new()
	m_spells.set_script(modal_res)
	m_spells.open_tab("spells")
	world._modal_layer.add_child(m_spells)
	await create_timer(0.3).timeout
	m_spells._open_tribulation_modal()
	await _snap("07_tribulation.png")
	m_spells.queue_free()

	# 6. 实时斗法战场（对阵上古剑傀儡阵 + 释放掌门本命绝技）
	main_scene.show_battle(gs.world_enemies[4])
	await create_timer(0.5).timeout
	var battle: Control = main_scene._current_view
	battle._apply_formation("pojun")
	battle._set_phase("combat")
	battle._mana = 100.0
	for _k in range(36):
		await process_frame
	battle._cast_leader_skill()
	battle._cast_edict("turtle")
	for _k in range(4):
		await process_frame
	await _snap("09_battle_golem.png")

	# 7. v1.2.0 宗门师徒谱系树
	main_scene.show_world_map(false)
	await create_timer(0.3).timeout
	var world2: Control = main_scene._current_view
	var m_sect: Control = Control.new()
	m_sect.set_script(modal_res)
	m_sect.open_tab("sect")
	world2._modal_layer.add_child(m_sect)
	await _snap("10_sect_lineage.png")
	m_sect.queue_free()

	# 8. v1.2.0 红颜阁（苏清璃立绘与双修互动）
	var m_bty: Control = Control.new()
	m_bty.set_script(modal_res)
	m_bty.open_tab("beauty")
	world2._modal_layer.add_child(m_bty)
	await _snap("11_beauty_hall.png")
	m_bty.queue_free()

	# 9. v1.2.0 四大道脉 12 节点悟道盘
	gs.skill_points = 5
	gs.cultivation_qi = 400
	gs.upgrade_spell("sword_art")
	gs.upgrade_spell("sword_art")
	var m_sp2: Control = Control.new()
	m_sp2.set_script(modal_res)
	m_sp2.open_tab("spells")
	world2._modal_layer.add_child(m_sp2)
	await _snap("12_skill_tree.png")
	m_sp2.queue_free()

	# 10. v1.2.0 镇妖古塔分支节点图 + 天道赐福三选一
	main_scene.show_tower(false, true)
	await _snap("13_tower_map.png")
	var twr: Control = main_scene._current_view
	twr._open_blessing_modal(true)
	await _snap("14_tower_blessing.png")

	# 11. v1.2.0 镇妖古塔三层赤炎妖虎 Boss 战 + 红颜同心援护(G)
	var t_eg: Dictionary = gs.build_tower_enemy_group(3, {"type": "boss", "mod_id": "thunder_domain"})
	main_scene.show_battle(t_eg, true)
	await create_timer(0.5).timeout
	var tbattle: Control = main_scene._current_view
	tbattle._apply_formation("qinglian")
	tbattle._set_phase("combat")
	tbattle._mana = 100.0
	for _k in range(28):
		await process_frame
	tbattle._cast_beauty_skill()
	for _k in range(4):
		await process_frame
	await _snap("15_tower_battle.png")

	# 12. v1.4.0 实画飞剑/防御/变阵/月牙剑气/天雷/仙莲综合实机帧
	tbattle._apply_formation("bagua")
	tbattle._set_stance("hold")
	tbattle._cast_leader_skill()
	tbattle._cast_edict("five")
	tbattle._cast_edict("rain")
	await create_timer(0.10).timeout
	for _k in range(2):
		await process_frame
	var img_cin: Image = root.get_texture().get_image()
	img_cin.save_png(OUT_DIR + "/18_battle_cinematic.png")
	print("CAPTURED:18_battle_cinematic.png")

	# 12b. v1.7.0 左侧弟子栏收起态 + 底部技能长按详情浮卡
	tbattle._toggle_squad_drawer()
	tbattle._show_skill_detail("rain")
	await process_frame
	await _snap("26_battle_skill_detail_collapsed.png")
	tbattle._hide_skill_detail()
	tbattle._toggle_squad_drawer()

	# 13. v1.3.0 开宗序章《浮云残灯》剧场
	main_scene.show_world_map(false)
	await create_timer(0.3).timeout
	var world3: Control = main_scene._current_view
	world3.play_story("story_prologue", false)
	await create_timer(0.9).timeout
	await _snap("16_story_prologue.png")
	for c in world3._modal_layer.get_children():
		c.queue_free()

	# 14. v1.3.0 苏清璃红颜仙缘《冷月孤剑》分支抉择剧场
	var sd2: Control = Control.new()
	sd2.set_script(load("res://scripts/ui/story_dialog.gd"))
	sd2.setup("story_su_qingli", false)
	world3._modal_layer.add_child(sd2)
	await create_timer(0.2).timeout
	sd2._line_idx = 2
	sd2._show_current_line()
	sd2._advance_line()
	await _snap("17_story_beauty.png")
	for c in world3._modal_layer.get_children():
		c.queue_free()

	# 15. v1.5.0 城池赶路/灵阵传送确认弹窗 + 青云坊市(含城池立绘与每日行情) + 统一设置中心 + 红颜盛装
	var qy_s: Dictionary = {}
	for sd_item in gs.settlements:
		if str(sd_item.id) == "qingyun_market":
			qy_s = sd_item
			break
	if not qy_s.is_empty():
		world3._on_settlement_clicked(qy_s)
		await create_timer(0.25).timeout
		await _snap("19_city_travel_confirm.png")
		for c in world3._modal_layer.get_children():
			c.queue_free()

		world3._open_settlement(qy_s)
		await create_timer(0.25).timeout
		await _snap("20_city_qingyun_market.png")
		for c in world3._modal_layer.get_children():
			c.queue_free()

	world3._open_save_menu("mode")
	await create_timer(0.25).timeout
	await _snap("21_settings_hub.png")
	for c in world3._modal_layer.get_children():
		c.queue_free()

	gs.beauties_state["su_qingli"] = {
		"met": true, "unlocked": true, "affinity": 120, "dual_day": -1,
		"bonded_story_done": true, "use_bonded_skin": true
	}
	gs.active_beauty_id = "su_qingli"
	world3._open_manage_modal("beauty")
	await create_timer(0.25).timeout
	await _snap("22_beauty_bonded.png")
	for c in world3._modal_layer.get_children():
		c.queue_free()

	# 15b. v2.0.0 弟子列表、资质、修为、寿限、功勋与突破晋升界面
	if gs.sect_roster.size() > 0:
		var target_d: Dictionary = gs.sect_roster[0]
		target_d["talent_id"] = "purple"
		target_d["unit_id"] = "outer_disciple"
		target_d["qi"] = 150
		target_d["merit"] = 200
		target_d["battles"] = 4
		target_d["total_dmg"] = 1280
		gs.sync_squads_from_roster()
		world3._open_manage_modal("sect")
		await create_timer(0.15).timeout
		if world3._modal_layer.get_child_count() > 0:
			var mm: Control = world3._modal_layer.get_child(0)
			mm._sect_sub_mode = "squads"
			mm._selected_roster_id = str(target_d.get("id", ""))
			mm._render()
			await create_timer(0.25).timeout
			await _snap("31_sect_disciple_roster.png")
			# 15c. v2.1.0 外门三维展示 + 内门四维养成与亲传/托管界面
			mm._render()
			await create_timer(0.15).timeout
			await _snap("33_outer_disciple_stats.png")

			var inner_d: Dictionary = {}
			for rd_i in gs.sect_roster:
				if gs.is_inner_or_above(str(rd_i.get("unit_id", ""))):
					inner_d = rd_i
					break
			if not inner_d.is_empty():
				var irid: String = str(inner_d.get("id", ""))
				inner_d["merit"] = 260
				inner_d["qi"] = 180
				gs.set_roster_as_player_direct(irid)
				gs.add_item("iron_sword", 1)
				gs.equip_roster_item(irid, "weapon", "iron_sword")
				gs.upgrade_roster_spell(irid, "sword_art")
				mm._selected_roster_id = irid
				mm._roster_cult_tab = "equip"
				mm._render()
				await create_timer(0.2).timeout
				await _snap("32_inner_disciple_cultivation.png")

				# 15d. v2.2.0 弟子列表 4 分类筛选 + 资质降序 + 同系徒孙拜师界面
				mm._roster_filter = "inner"
				mm._selected_roster_id = ""
				mm._render()
				await create_timer(0.2).timeout
				await _snap("34_sect_roster_filtered.png")
		for c in world3._modal_layer.get_children():
			c.queue_free()

		# 15e. v2.2.0 设置中心音效与 BGM/音效双音量滑块
		world3._open_save_menu("audio")
		await create_timer(0.25).timeout
		await _snap("35_settings_audio_sliders.png")
		for c in world3._modal_layer.get_children():
			c.queue_free()

		# 15f. v2.3.0 修为满【可破境】金色按钮 + 左侧常驻「宗门待办」任务栏
		gs.cultivation_qi = 260
		world3._refresh_hud()
		await create_timer(0.25).timeout
		await _snap("36_world_quest_tracker_breakthrough.png")

		# 15g. v2.3.0 五步新手教程弹窗
		gs.tutorial_done = false
		world3._show_tutorial_step(0)
		await create_timer(0.25).timeout
		await _snap("37_beginner_tutorial.png")
		for c in world3._modal_layer.get_children():
			c.queue_free()

	# 16. v1.6.0 独立城池场景地图 + 建筑地标 + 右侧快捷导航
	main_scene.show_city(gs.settlements[0])
	await create_timer(0.8).timeout
	await _snap("23_city_scene_fuyun.png")
	var city_fy: Control = main_scene._current_view
	city_fy._open_facility_modal("halls", "宗门建设")
	await create_timer(0.25).timeout
	await _snap("27_city_halls_redesigned.png")

	city_fy._open_facility_modal("recruit", "收徒堂")
	await create_timer(0.25).timeout
	await _snap("28_city_recruit_dice.png")

	# 16b. v1.9.0 玉骰盘抛掷翻滚中真实物理帧
	var roll_tray: Control = city_fy._active_stage_box.get_child(0)
	if roll_tray != null and roll_tray.has_method("start_roll"):
		roll_tray.start_roll([6, 4, 5, 2, 6], Color("#ff665c"))
		for _rs in range(12):
			roll_tray.step_sim(0.03)
		await process_frame
		await _snap("30_city_recruit_rolling.png")

	var gold_mock: Dictionary = {
		"ok": true, "dice_count": 5, "cost": 300, "rolls": [5, 4, 5, 4, 3], "total": 21,
		"tier": gs.get_talent_tier_by_sum(21), "can_inner": true,
		"name": "沈星河", "trait": gs.DISCIPLE_TRAITS[0], "portrait": "portrait_female"
	}
	gs.pending_recruit_res = gold_mock
	city_fy._render_recruit_card_reveal(gold_mock, city_fy._active_stage_box, city_fy._active_modal_msg, city_fy._active_rebuild_cb, false)
	await create_timer(0.15).timeout
	await _snap("29_city_recruit_card_reveal.png")
	gs.pending_recruit_res = {}

	if not qy_s.is_empty():
		main_scene.show_city(qy_s)
		await create_timer(0.8).timeout
		await _snap("24_city_scene_qingyun.png")
		var city_qy: Control = main_scene._current_view
		city_qy._open_facility_modal("sell_market", "灵材行")
		await create_timer(0.25).timeout
		await _snap("25_city_market_modal.png")

	print("AUDIT_CAPTURE_DONE")
	quit()
