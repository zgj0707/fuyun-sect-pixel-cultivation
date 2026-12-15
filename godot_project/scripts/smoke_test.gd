extends SceneTree

func _init() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	var main_scene: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main_scene)
	await process_frame

	# 0. AudioMgr 音效合成（含 v1.1.0 新增 3 种音效）
	var am: Node = root.get_node("AudioMgr")
	assert(am.get_sfx_count() >= 17, "AudioMgr sfx count mismatch")
	for sfx_key in ["ui_click", "sword_slash", "hit_crit", "edict_rain", "boss_warn", "victory", "tribulation_thunder", "alchemy_done", "event_chime"]:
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
	var hall_msg: String = gs.upgrade_sect_hall("preach_hall")
	assert(int(gs.sect_halls.get("preach_hall", 1)) == 2, "Hall upgrade failed: " + hall_msg)
	gs.add_item("blood_core", 1)
	var trib_pill_msg: String = gs.craft_alchemy("trib_pill")
	assert(trib_pill_msg.find("天劫护脉丹") >= 0, "Lv2 alchemy failed: " + trib_pill_msg)
	gs.realm_idx = 2
	gs.cultivation_qi = 300
	assert(gs.is_major_breakthrough(), "Realm 2->3 must be major tribulation")
	var trib_res: Dictionary = gs.attempt_tribulation(true)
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
	for tab in ["items", "spells", "sect", "quests"]:
		var m: Control = Control.new()
		m.set_script(modal_res)
		m.open_tab(tab)
		root.add_child(m)
		await process_frame
		m.queue_free()

	# 4. 对阵上古剑冢傀儡阵 + 掌门本命绝技(F) + 灵力神通
	main_scene.show_battle(gs.world_enemies[4])
	await process_frame
	var battle: Control = main_scene._current_view
	battle._apply_formation("pojun")
	battle._set_phase("combat")
	battle._set_stance("engage")
	battle._cast_leader_skill()
	assert(battle._leader_skill_cd > 0.0, "Leader skill cooldown not triggered")
	battle._mana = 100.0
	battle._cast_edict("rain")
	battle._cast_edict("turtle")
	battle._mana = 100.0
	battle._cast_edict("five")
	assert(battle._canvas.edict_fx.size() >= 4, "Edict & leader slash VFX missing")
	for _i in range(10):
		battle._step_combat(0.1)
		await process_frame

	print("SMOKE_DEEP_PASS")
	quit()
