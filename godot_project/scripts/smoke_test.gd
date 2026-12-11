extends SceneTree

func _init() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	var main_scene: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main_scene)
	await process_frame

	# 0. AudioMgr 音效合成与开关验证
	var am: Node = root.get_node("AudioMgr")
	assert(am.get_sfx_count() >= 14, "AudioMgr sfx count mismatch")
	for sfx_key in ["ui_click", "sword_slash", "hit_crit", "edict_rain", "boss_warn", "victory"]:
		assert(am.has_sfx(sfx_key), "Missing sfx: " + sfx_key)
	am.play_sfx("ui_click")

	# 1. 问道玉简、灵根、存档/读档验证
	main_scene.show_creation()
	await process_frame
	gs.player_name = "测试真君"
	gs.spirit_root = gs.SPIRIT_ROOTS[2] # 水灵根
	gs.world_wave = 2
	assert(gs.save_to_slot(1), "Save slot 1 failed")
	gs.player_name = "临时"
	gs.world_wave = 1
	assert(gs.load_from_slot(1), "Load slot 1 failed")
	assert(gs.player_name == "测试真君", "Loaded name mismatch")
	assert(gs.spirit_root.id == "water", "Loaded spirit_root mismatch")
	assert(gs.world_wave == 2, "Loaded world_wave mismatch")
	gs.world_wave = 1
	gs.spawn_world_enemies()
	assert(gs.estimate_player_power() > 0, "Player power invalid")
	assert(gs.estimate_enemy_power(gs.world_enemies[0]) > 0, "Enemy power invalid")

	# 2. 破境、5法位祭炼温养、炼丹房、功法与晋升验证
	main_scene.show_world_map(false)
	await process_frame
	gs.cultivation_qi = 120
	assert(gs.can_breakthrough(), "Should be able to breakthrough")
	var brk_msg: String = gs.attempt_breakthrough()
	assert(gs.realm_idx == 1, "Realm did not advance")
	var ref_msg: String = gs.refine_equipped_slot("weapon")
	assert(int(gs.artifact_refine.weapon) == 1, "Weapon refine failed")
	var craft_msg: String = gs.craft_alchemy("heal_pill")
	var spell_ok: bool = gs.upgrade_spell("body_forge")
	gs.squads[0].xp = 200
	var promo_msg: String = gs.promote_disciple("outer_disciple", "inner_sword")
	print("SMOKE_BRK:", brk_msg)
	print("SMOKE_REFINE:", ref_msg)
	print("SMOKE_ALCHEMY:", craft_msg)
	print("SMOKE_SPELL:", spell_ok)
	print("SMOKE_PROMO:", promo_msg)

	# 3. 4大玉简弹窗全页签验证
	var modal_res: GDScript = load("res://scripts/ui/manage_modals.gd")
	for tab in ["items", "spells", "sect", "quests"]:
		var m: Control = Control.new()
		m.set_script(modal_res)
		m.open_tab(tab)
		root.add_child(m)
		await process_frame
		m.queue_free()

	# 4. 五大古阵布阵 -> 斗法 -> 灵力池与三大神通 -> 点地移军
	main_scene.show_battle(gs.world_enemies[3])
	await process_frame
	var battle: Control = main_scene._current_view
	battle._apply_formation("qinglian")
	battle._set_phase("combat")
	battle._set_stance("volley")
	battle._on_ground_clicked(Vector2(560, 340))
	assert(battle._canvas.move_order_timer > 0.0, "Move order indicator missing")
	battle._mana = 100.0
	battle._cast_edict("rain")
	battle._cast_edict("turtle")
	battle._mana = 100.0
	battle._cast_edict("five")
	assert(battle._canvas.edict_fx.size() >= 3, "Edict VFX missing")
	for _i in range(10):
		battle._step_combat(0.1)
		await process_frame

	print("SMOKE_DEEP_PASS")
	quit()
