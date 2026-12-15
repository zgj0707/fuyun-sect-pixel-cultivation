extends Control
## 2D 水墨像素实时战场画布：青石道场、Trauma²震屏、居中翻转、刀光/粒子/Boss预警、延迟血条与抛物线飘字

signal ground_clicked(pos: Vector2)
signal ground_dragged(pos: Vector2)

var units: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var ripples: Array[Dictionary] = []
var floating_texts: Array[Dictionary] = []
var dead_ghosts: Array[Dictionary] = []
var sky_swords: Array[Dictionary] = []
var slashes: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var telegraphs: Array[Dictionary] = []
var edict_fx: Array[Dictionary] = []
var flares: Array[Dictionary] = []
var shockwaves: Array[Dictionary] = []
var spirit_motes: Array[Dictionary] = []

var cam_zoom: float = 1.0
var cam_target_zoom: float = 1.0
var cam_focus: Vector2 = Vector2(640, 360)
var cam_target_focus: Vector2 = Vector2(640, 360)
var cam_hold_timer: float = 0.0

var phase: String = "deploy"
var active_array: String = "xuangui"
var selected_squad_tag: String = "all"
var elapsed: float = 0.0
var shield_aura_time: float = 0.0
var move_order_pos: Vector2 = Vector2.ZERO
var move_order_timer: float = 0.0

var trauma: float = 0.0
var _shake_t: float = 0.0
var _dragging_deploy: bool = false
var tower_mod: String = ""
var flash_alpha: float = 0.0
var flash_color: Color = Color.WHITE

var _arena_tex: ImageTexture
var _leaves: Array[Dictionary] = []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_arena_tex = PixelArtGen.get_bg_texture("battle_arena_ink")
	for i in range(18):
		_leaves.append({
			"pos": Vector2(randf_range(0, 1280), randf_range(60, 620)),
			"vx": randf_range(-24, -10), "vy": randf_range(8, 18)
		})
	for i in range(30):
		spirit_motes.append({
			"pos": Vector2(randf_range(20, 1260), randf_range(80, 640)),
			"vy": randf_range(-16, -6), "r": randf_range(1.6, 3.6), "phase": randf() * TAU
		})

func add_trauma(amount: float) -> void:
	var mult := 0.25 if AudioMgr.reduce_shake else 1.0
	trauma = clampf(trauma + amount * mult, 0.0, 1.0)

func focus_camera(pos: Vector2, zoom: float = 1.14, hold: float = 0.36) -> void:
	if AudioMgr.reduce_shake:
		return
	cam_target_zoom = clampf(zoom, 1.0, 1.18)
	cam_target_focus = Vector2(640, 360).lerp(Vector2(clampf(pos.x, 220, 1060), clampf(pos.y, 160, 560)), 0.42)
	cam_hold_timer = maxf(cam_hold_timer, hold)

func _process(delta: float) -> void:
	if trauma > 0.0:
		trauma = maxf(0.0, trauma - 1.8 * delta)
		_shake_t += delta * 34.0
	if flash_alpha > 0.0:
		flash_alpha = maxf(0.0, flash_alpha - 2.2 * delta)
	if cam_hold_timer > 0.0:
		cam_hold_timer = maxf(0.0, cam_hold_timer - delta)
	else:
		cam_target_zoom = 1.0
		cam_target_focus = Vector2(640, 360)
	cam_zoom = lerpf(cam_zoom, cam_target_zoom, minf(1.0, delta * 9.0))
	cam_focus = cam_focus.lerp(cam_target_focus, minf(1.0, delta * 9.0))
	move_order_timer = maxf(0.0, move_order_timer - delta)
	for lf in _leaves:
		lf.pos.x += lf.vx * delta
		lf.pos.y += lf.vy * delta
		if lf.pos.x < -10 or lf.pos.y > 660:
			lf.pos = Vector2(randf_range(900, 1300), randf_range(40, 320))
	for sm in spirit_motes:
		sm.pos.y += float(sm.vy) * delta
		if sm.pos.y < 60.0:
			sm.pos.y = 650.0
			sm.pos.x = randf_range(20, 1260)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging_deploy = event.pressed
		if event.pressed:
			ground_clicked.emit(event.position)
	elif event is InputEventMouseMotion and _dragging_deploy and phase == "deploy":
		ground_dragged.emit(event.position)

func _draw() -> void:
	var shake_off := Vector2.ZERO
	var shake_rot := 0.0
	if trauma > 0.001:
		var s := trauma * trauma
		shake_off = Vector2(14.0 * s * sin(_shake_t * 1.7), 10.0 * s * sin(_shake_t * 2.3))
		shake_rot = 0.012 * s * sin(_shake_t * 1.1)
	var cam_xform := Transform2D(shake_rot, Vector2(640, 360) + shake_off).scaled_local(Vector2(cam_zoom, cam_zoom)).translated_local(-cam_focus)
	draw_set_transform_matrix(cam_xform)

	if _arena_tex != null:
		draw_texture_rect(_arena_tex, Rect2(0, 0, 1280, 720), false)
	else:
		draw_rect(Rect2(0, 0, 1280, 720), Color("#586860"))

	if tower_mod != "":
		var mod_tint := Color(0.18, 0.14, 0.28, 0.16)
		match tower_mod:
			"frost_mire": mod_tint = Color(0.14, 0.28, 0.36, 0.16)
			"blood_mist": mod_tint = Color(0.32, 0.10, 0.12, 0.16)
			"sword_echo": mod_tint = Color(0.32, 0.26, 0.12, 0.14)
			"spirit_surge": mod_tint = Color(0.12, 0.28, 0.24, 0.14)
			"iron_seal": mod_tint = Color(0.20, 0.18, 0.15, 0.16)
		draw_rect(Rect2(0, 0, 1280, 720), mod_tint)

	# 微风竹叶
	for lf in _leaves:
		draw_rect(Rect2(lf.pos.x, lf.pos.y, 4, 2), Color("#36594b", 0.65))

	# 我方古阵地面水墨阵纹光环
	var array_center := Vector2(390, 340)
	var array_col := Color("#76d4b3", 0.48) if active_array == "xuangui" else (Color("#e0bc75", 0.48) if active_array in ["qinglian", "bagua"] else Color("#c9574b", 0.48))
	draw_arc(array_center, 138.0, elapsed * 0.25, elapsed * 0.25 + TAU, 8 if active_array == "bagua" else 24, array_col, 2.4)
	draw_arc(array_center, 96.0, -elapsed * 0.35, -elapsed * 0.35 + TAU, 6 if active_array == "xuangui" else 18, Color(array_col, 0.34), 1.8)

	# 战前部署中线虚线
	if phase == "deploy":
		draw_dashed_line(Vector2(640, 96), Vector2(640, 610), Color("#e8dfd0", 0.72), 3.0, 10.0)

	# 战中点地行军指示圈
	if move_order_timer > 0.0 and phase == "combat":
		var mp := clampf(move_order_timer / 2.2, 0.0, 1.0)
		draw_arc(move_order_pos, 18.0 + sin(elapsed * 8.0) * 3.0, 0, TAU, 24, Color(InkTheme.JADE_LIGHT, 0.75 * mp), 2.0)
		draw_circle(move_order_pos, 4.0, Color(InkTheme.GOLD, 0.85 * mp))

	# Boss 地面红圈蓄力预警
	for tg in telegraphs:
		var p := clampf(float(tg.age) / maxf(0.01, float(tg.life)), 0.0, 1.0)
		var r: float = float(tg.radius)
		var c_fill := Color("#d94036", 0.16 + 0.18 * p)
		draw_circle(tg.pos, r * p, c_fill)
		draw_arc(tg.pos, r, 0, TAU, 36, Color("#ff6b5e", 0.85), 2.5)
		draw_arc(tg.pos, r * p, 0, TAU, 32, Color("#ffd180", 0.9), 2.0)

	# 地面波纹
	for rp in ripples:
		var p := clampf(float(rp.age) / float(rp.life), 0.0, 1.0)
		var c: Color = rp.color
		c.a = 1.0 - p
		draw_arc(rp.pos, 16.0 + 95.0 * p, 0, TAU, 32, c, 2.5)

	# 阵亡水墨消散残影
	for g in dead_ghosts:
		var p := clampf(float(g.age) / float(g.life), 0.0, 1.0)
		var sz := 48.0 if g.is_boss else 32.0
		var tex := PixelArtGen.get_cultivator_texture(g.role_key)
		var rect := Rect2(g.pos.x - sz * 0.5, g.pos.y - sz * 0.5 - p * 16.0, sz, sz)
		draw_texture_rect(tex, rect, false, Color(0.85, 0.9, 0.88, 0.65 * (1.0 - p)))

	# Y-Sort 单位绘制
	var alive_list: Array[Dictionary] = []
	for u in units:
		if u.alive:
			alive_list.append(u)
	alive_list.sort_custom(func(a, b): return a.pos.y < b.pos.y)

	var font := ThemeDB.fallback_font
	for u in alive_list:
		var anim_t: float = float(u.anim_time)
		var bounce := absf(sin(anim_t * 11.0)) * 3.0 if u.moving else sin(anim_t * 3.0) * 0.6
		var lunge: float = (float(u.attack_anim) / 0.2) * 5.0 * float(u.facing) if float(u.attack_anim) > 0.0 else 0.0
		var pos := Vector2(float(u.pos.x) + float(u.knock.x) + lunge, float(u.pos.y) + float(u.knock.y))
		var draw_y := pos.y - bounce
		var is_boss: bool = (u.role == "boss")
		var is_leader: bool = u.is_leader
		var sz := 72.0 if is_boss else (44.0 if is_leader else 40.0)

		draw_circle(Vector2(pos.x, pos.y + sz * 0.34), sz * 0.36, Color(0, 0, 0, 0.35))
		if is_leader:
			draw_arc(Vector2(pos.x, pos.y + sz * 0.30), 20, 0, TAU, 20, InkTheme.GOLD_BRIGHT, 2.4)
		elif u.team == "ally" and (selected_squad_tag == "all" or selected_squad_tag == u.unit_id):
			draw_arc(Vector2(pos.x, pos.y + sz * 0.34), 16, 0, TAU, 16, Color(InkTheme.JADE_LIGHT, 0.86), 2.0)
		elif u.team == "enemy":
			draw_arc(Vector2(pos.x, pos.y + sz * 0.34), 23 if is_boss else 16, 0, TAU, 16, Color(InkTheme.CINNABAR, 0.88), 2.0)

		if u.team == "ally" and (shield_aura_time > 0.0 or u.order == "guard"):
			draw_arc(Vector2(pos.x, draw_y), sz * 0.56, 0, TAU, 20, Color("#76d4b3", 0.72), 2.2)

		# 局部变换居中翻转 + 挤压拉伸（彻底修复敌方贴图偏移）
		var sq: Vector2 = u.get("squash", Vector2.ONE)
		var tilt: float = float(u.get("tilt", 0.0))
		var tex := PixelArtGen.get_cultivator_texture("leader" if is_leader else u.unit_id)
		var u_xform := cam_xform * Transform2D(tilt, Vector2(pos.x, draw_y)).scaled_local(Vector2(float(u.facing) * sq.x, sq.y))
		draw_set_transform_matrix(u_xform)
		draw_texture_rect(tex, Rect2(-sz * 0.5, -sz * 0.5, sz, sz), false)
		draw_set_transform_matrix(cam_xform)

		if float(u.hit_flash) > 0.0:
			draw_circle(Vector2(pos.x, draw_y), sz * 0.40, Color(1, 1, 1, 0.72 * (float(u.hit_flash) / 0.12)))

		# 血条 + 延迟白色缓冲条
		var max_hp := maxf(1.0, float(u.max_hp))
		var hp_ratio := clampf(float(u.hp) / max_hp, 0.0, 1.0)
		var trail_ratio := clampf(float(u.get("hp_trail", float(u.hp))) / max_hp, hp_ratio, 1.0)
		if hp_ratio < 0.999 or is_leader or is_boss:
			var bw := 56.0 if is_boss else (36.0 if is_leader else 28.0)
			var bx := pos.x - bw * 0.5
			var by := draw_y - sz * 0.5 - 10.0
			draw_rect(Rect2(bx - 1, by - 1, bw + 2, 7), Color("#0e1114"))
			if trail_ratio > hp_ratio:
				draw_rect(Rect2(bx, by, bw * trail_ratio, 5), Color("#f5efe2", 0.92))
			var bc := InkTheme.CINNABAR if u.team == "enemy" else (InkTheme.GOLD if is_leader else InkTheme.JADE_LIGHT)
			draw_rect(Rect2(bx, by, bw * hp_ratio, 5), bc)
			var sh_hp: float = float(u.get("shield_hp", 0.0))
			if sh_hp > 0.0:
				var sh_ratio := clampf(sh_hp / max_hp, 0.0, 1.0)
				draw_rect(Rect2(bx, by - 3.0, bw * sh_ratio, 2.5), Color("#9ce8ff"))

	# 近战水墨斩击弧光
	for sl in slashes:
		var p := clampf(float(sl.age) / float(sl.life), 0.0, 1.0)
		var a_start: float = float(sl.angle) - 0.85
		var a_end: float = float(sl.angle) + 0.85
		var c: Color = sl.color
		c.a = (1.0 - p) * 0.92
		draw_arc(sl.pos, float(sl.radius) * (0.85 + 0.25 * p), a_start, a_end, 12, c, 4.0 * (1.0 - p * 0.5))
		draw_arc(sl.pos, float(sl.radius) * 0.72, a_start + 0.2, a_end - 0.2, 10, Color(0.12, 0.14, 0.16, 0.5 * (1.0 - p)), 2.5)

	# 飞剑/符箓弹道
	for pr in projectiles:
		var p := clampf(float(pr.age) / float(pr.life), 0.0, 1.0)
		var cur: Vector2 = pr.start.lerp(pr.target, p)
		var dir: Vector2 = (pr.target - pr.start).normalized()
		var tail := cur - dir * 20.0
		var col: Color = Color("#e87b4a") if pr.kind == "talisman" else (Color("#d95b4e") if pr.team == "enemy" else Color("#9cdcf2"))
		draw_line(tail, cur, Color(col, 0.58), 2.6)
		draw_line(cur - dir * 8.0, cur + dir * 5.0, col, 3.4)

	# 落剑/天雷特效
	for sw in sky_swords:
		var p := clampf(float(sw.age) / float(sw.life), 0.0, 1.0)
		var y_cur := lerpf(float(sw.pos.y) - 260.0, float(sw.pos.y), minf(1.0, p * 1.4))
		var c: Color = sw.color
		draw_line(Vector2(sw.pos.x, y_cur - 30.0), Vector2(sw.pos.x, y_cur), c, 3.5)
		if p > 0.68:
			draw_arc(sw.pos, (p - 0.68) * 95.0, 0, TAU, 16, Color(c, 1.0 - p), 2.2)

	# 墨点/金芒/火星粒子
	for pt in particles:
		var p := clampf(float(pt.age) / float(pt.life), 0.0, 1.0)
		var c: Color = pt.color
		c.a = 1.0 - p
		var sz: float = float(pt.size) * (1.0 - p * 0.4)
		draw_rect(Rect2(float(pt.pos.x) - sz * 0.5, float(pt.pos.y) - sz * 0.5, sz, sz), c)

	# 法旨阵法全屏/区域光效
	for ef in edict_fx:
		var p := clampf(float(ef.age) / float(ef.life), 0.0, 1.0)
		var fade := 1.0 - p
		if ef.kind == "turtle":
			var r := 120.0 + p * 60.0
			draw_arc(ef.pos, r, 0, TAU, 6, Color("#76d4b3", 0.72 * fade), 3.0)
			draw_arc(ef.pos, r * 0.72, p * 1.5, p * 1.5 + TAU, 6, Color("#c89e54", 0.6 * fade), 2.0)
		elif ef.kind == "five":
			draw_arc(ef.pos, 118.0, p * 3.0, p * 3.0 + TAU * 0.85, 24, Color("#e8c55a", 0.8 * fade), 3.2)
			draw_arc(ef.pos, 82.0, -p * 4.0, -p * 4.0 + TAU * 0.85, 20, Color("#e85d46", 0.7 * fade), 2.4)
		elif ef.kind == "rain":
			draw_rect(Rect2(0, 0, 1280, 720), Color(0.06, 0.09, 0.12, 0.18 * fade))
		elif ef.kind == "beauty_aura":
			var bcol: Color = ef.get("color", Color("#9cdcf2"))
			draw_rect(Rect2(0, 0, 1280, 720), Color(bcol, 0.14 * fade))
			draw_arc(ef.pos, 70.0 + p * 280.0, p * 2.0, p * 2.0 + TAU, 24, Color(bcol, 0.85 * fade), 4.0)
			draw_arc(ef.pos, 40.0 + p * 180.0, -p * 3.0, -p * 3.0 + TAU, 8, Color(InkTheme.GOLD_BRIGHT, 0.82 * fade), 2.8)
			for i in range(8):
				var ang := float(i) * (TAU / 8.0) + p * 1.4
				draw_line(ef.pos + Vector2(cos(ang), sin(ang)) * 32.0, ef.pos + Vector2(cos(ang), sin(ang)) * (110.0 + p * 190.0), Color(bcol, 0.75 * fade), 2.5)
		elif ef.kind == "leader_slash":
			var st: Vector2 = ef.get("start", ef.pos - Vector2(120, 0))
			var en: Vector2 = ef.pos
			var dir: Vector2 = (en - st).normalized()
			var perp := Vector2(-dir.y, dir.x)
			draw_circle(st, 22.0 * fade, Color("#fff3b8", 0.85 * fade))
			draw_line(st, en, Color("#fff9dc", 0.96 * fade), 16.0 * fade)
			draw_line(st + perp * 12.0, en + perp * 12.0, Color("#e0bc75", 0.80 * fade), 5.0 * fade)
			draw_line(st - perp * 12.0, en - perp * 12.0, Color("#76d4b3", 0.80 * fade), 5.0 * fade)
			draw_arc(en, 35.0 + p * 95.0, 0, TAU, 24, Color("#ffe885", 0.92 * fade), 4.0)
			draw_arc(en, 20.0 + p * 60.0, 0, TAU, 18, Color("#1b2228", 0.75 * fade), 2.5)

	# 抛物线弹性飘字（高对比亮色 + 浓墨粗描边）
	for ft in floating_texts:
		var p := clampf(float(ft.age) / float(ft.life), 0.0, 1.0)
		var c: Color = ft.color
		c.a = 1.0 - p * p
		var fsz: int = int(ft.size)
		if p < 0.22:
			fsz = int(float(fsz) * (1.28 - p))
		var oc := Color(0.04, 0.05, 0.07, c.a)
		for off in [Vector2(-1.5, 0), Vector2(1.5, 0), Vector2(0, -1.5), Vector2(0, 1.5), Vector2(-1, -1), Vector2(1, 1)]:
			draw_string(font, ft.pos + off, ft.text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz, oc)
		draw_string(font, ft.pos, ft.text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz, c)

	# 十字星芒炫光爆发
	for fl in flares:
		var p := clampf(float(fl.age) / float(fl.life), 0.0, 1.0)
		var fade := 1.0 - p
		var fcol: Color = fl.get("color", InkTheme.GOLD_BRIGHT)
		var rad := float(fl.get("radius", 64.0)) * (0.55 + p * 0.65)
		draw_circle(fl.pos, rad * 0.42, Color(fcol, 0.22 * fade))
		draw_circle(fl.pos, rad * 0.16, Color(1.0, 0.98, 0.90, 0.85 * fade))
		draw_line(fl.pos - Vector2(rad, 0), fl.pos + Vector2(rad, 0), Color(fcol, 0.90 * fade), 3.0 * fade)
		draw_line(fl.pos - Vector2(0, rad), fl.pos + Vector2(0, rad), Color(fcol, 0.90 * fade), 3.0 * fade)
		var dr := rad * 0.52
		draw_line(fl.pos - Vector2(dr, dr), fl.pos + Vector2(dr, dr), Color(1.0, 0.95, 0.82, 0.65 * fade), 1.8 * fade)
		draw_line(fl.pos - Vector2(dr, -dr), fl.pos + Vector2(dr, -dr), Color(1.0, 0.95, 0.82, 0.65 * fade), 1.8 * fade)

	# 双层水墨震荡波
	for sw in shockwaves:
		var p := clampf(float(sw.age) / float(sw.life), 0.0, 1.0)
		var fade := 1.0 - p
		var scol: Color = sw.get("color", InkTheme.GOLD_BRIGHT)
		var max_r := float(sw.get("radius", 140.0))
		draw_arc(sw.pos, max_r * p, 0, TAU, 32, Color(scol, 0.85 * fade), 3.5 * fade)
		draw_arc(sw.pos, max_r * p * 0.72, 0, TAU, 24, Color(0.10, 0.14, 0.16, 0.65 * fade), 2.2 * fade)

	# 飘浮灵气浮尘
	var mote_col := Color(0.75, 0.92, 0.86, 0.35)
	if tower_mod == "blood_mist":
		mote_col = Color(0.92, 0.44, 0.40, 0.36)
	elif tower_mod == "thunder_domain":
		mote_col = Color(0.78, 0.62, 0.96, 0.36)
	elif tower_mod == "sword_echo":
		mote_col = Color(0.94, 0.82, 0.50, 0.36)
	for sm in spirit_motes:
		var a := 0.25 + 0.18 * sin(elapsed * 2.5 + float(sm.phase))
		draw_circle(sm.pos, float(sm.r), Color(mote_col.r, mote_col.g, mote_col.b, a))

	draw_set_transform_matrix(Transform2D.IDENTITY)
	if flash_alpha > 0.005:
		draw_rect(Rect2(0, 0, 1280, 720), Color(flash_color, flash_alpha))
