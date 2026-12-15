extends Control
## 全局主界面路由：主菜单 <-> 六步启程 <-> 九州仙域大地图 <-> 实时阵法斗法（含水墨像素过场）

const TitleScreenScript = preload("res://scripts/ui/title_screen.gd")
const CreationScreenScript = preload("res://scripts/ui/creation_screen.gd")
const WorldMapScreenScript = preload("res://scripts/world/world_map_screen.gd")
const BattleScreenScript = preload("res://scripts/battle/battle_screen.gd")
const TowerScreenScript = preload("res://scripts/ui/tower_screen.gd")
const CityScreenScript = preload("res://scripts/ui/city_screen.gd")
const LoadingOverlayScript = preload("res://scripts/ui/loading_overlay.gd")

var _current_view: Control = null

func _ready() -> void:
	theme = InkTheme.theme
	show_title()

func _swap_view(script_res: GDScript, pre_add_setup: Callable = Callable(), post_add_setup: Callable = Callable()) -> void:
	if _current_view and is_instance_valid(_current_view):
		_current_view.queue_free()
	var view := Control.new()
	view.set_script(script_res)
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	if pre_add_setup.is_valid():
		pre_add_setup.call(view)
	add_child(view)
	_current_view = view
	if post_add_setup.is_valid():
		post_add_setup.call(view)

func show_title() -> void:
	AudioMgr.play_bgm("world")
	_swap_view(TitleScreenScript, Callable(), func(v: Control) -> void:
		v.start_new_game.connect(show_creation)
		v.continue_game.connect(func(): show_world_map(true))
	)

func show_creation() -> void:
	AudioMgr.play_bgm("world")
	_swap_view(CreationScreenScript, Callable(), func(v: Control) -> void:
		v.back_to_title.connect(show_title)
		v.creation_completed.connect(func(): show_world_map(true))
	)

func show_world_map(with_loading: bool = false) -> void:
	AudioMgr.play_bgm("world")
	if with_loading:
		var ov := Control.new()
		ov.set_script(LoadingOverlayScript)
		add_child(ov)
		ov.show_loading("bg_loading_map", "展开九州行军图", "正在凝聚神识，推演灵脉与宗门动态……", 0.55)
	_swap_view(WorldMapScreenScript, Callable(), func(v: Control) -> void:
		v.back_to_title.connect(show_title)
		v.enter_battle.connect(func(eg: Dictionary): show_battle(eg, false))
		v.enter_tower.connect(func(): show_tower(false, true))
		v.enter_city.connect(show_city)
		if with_loading and not GameState.has_seen_story("story_prologue"):
			v.play_story("story_prologue", false)
	)
	for c in get_children():
		if c.get_script() == LoadingOverlayScript:
			c.move_to_front()

func show_tower(returning_from_battle: bool = false, battle_won: bool = true) -> void:
	AudioMgr.play_bgm("world")
	_swap_view(
		TowerScreenScript,
		func(v: Control) -> void: v.setup_return(returning_from_battle, battle_won),
		func(v: Control) -> void:
			v.back_to_world.connect(func(): show_world_map(false))
			v.enter_tower_battle.connect(func(eg: Dictionary): show_battle(eg, true))
	)

func show_city(settlement: Dictionary) -> void:
	AudioMgr.play_bgm("world")
	var ov := Control.new()
	ov.set_script(LoadingOverlayScript)
	add_child(ov)
	ov.show_loading("bg_loading_map", "步入【%s】" % str(settlement.get("name", "仙城")), "正在展开城内坊巷与建筑地标……", 0.35)
	_swap_view(
		CityScreenScript,
		func(v: Control) -> void: v.setup_city(settlement),
		func(v: Control) -> void:
			v.back_to_world.connect(func(): show_world_map(false))
	)
	for c in get_children():
		if c.get_script() == LoadingOverlayScript:
			c.move_to_front()

func show_battle(enemy_group: Dictionary, from_tower: bool = false) -> void:
	AudioMgr.play_bgm("battle")
	var ov := Control.new()
	ov.set_script(LoadingOverlayScript)
	add_child(ov)
	ov.show_loading("bg_loading_battle", "开赴斗法战场", "正在列阵集结弟子，布设水墨山门战阵……", 0.55)
	_swap_view(
		BattleScreenScript,
		func(v: Control) -> void: v.setup_encounter(enemy_group),
		func(v: Control) -> void:
			v.battle_finished.connect(func():
				if from_tower:
					show_tower(true, GameState.last_battle_won)
				else:
					show_world_map(false)
			)
	)
	for c in get_children():
		if c.get_script() == LoadingOverlayScript:
			c.move_to_front()
