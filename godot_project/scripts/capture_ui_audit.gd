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

	# 2. 3步问道玉简
	main_scene.show_creation()
	await _snap("02_creation.png")

	# 3. 九州大地图
	main_scene.show_world_map(false)
	await _snap("03_world_map.png")

	# 4. 浮云山门炼丹房
	var world: Control = main_scene._current_view
	world._open_settlement(gs.settlements[0], "alchemy")
	await _snap("04_sect_hall.png")
	for c in world._modal_layer.get_children():
		c.queue_free()

	# 5. 御敌遭遇战书
	world._trigger_encounter(gs.world_enemies[1])
	await _snap("05_encounter.png")
	for c in world._modal_layer.get_children():
		c.queue_free()

	# 6. 本命法宝与乾坤袋 (5大法位)
	var modal_res: GDScript = load("res://scripts/ui/manage_modals.gd")
	var m_items: Control = Control.new()
	m_items.set_script(modal_res)
	m_items.open_tab("items")
	world._modal_layer.add_child(m_items)
	await _snap("06_modal_items.png")
	m_items.queue_free()

	# 7. 破境台与四大道脉功法
	var m_spells: Control = Control.new()
	m_spells.set_script(modal_res)
	m_spells.open_tab("spells")
	world._modal_layer.add_child(m_spells)
	await _snap("07_modal_spells.png")
	m_spells.queue_free()

	# 8. 宗门五阶晋升星图
	var m_sect: Control = Control.new()
	m_sect.set_script(modal_res)
	m_sect.open_tab("sect")
	m_sect._sect_tree_mode = true
	world._modal_layer.add_child(m_sect)
	await _snap("08_modal_sect_tree.png")
	m_sect.queue_free()

	# 9. 实时斗法战场（古阵+宗门灵力池+神通）
	main_scene.show_battle(gs.world_enemies[3])
	await create_timer(0.5).timeout
	var battle: Control = main_scene._current_view
	battle._apply_formation("qinglian")
	battle._set_phase("combat")
	battle._mana = 100.0
	for _k in range(40):
		await process_frame
	battle._cast_edict("turtle")
	battle._cast_edict("rain")
	for _k in range(8):
		await process_frame
	await _snap("09_battle_combat.png")

	print("AUDIT_CAPTURE_DONE")
	quit()
