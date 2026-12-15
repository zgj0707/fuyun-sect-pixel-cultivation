extends Control
## 真物理抛掷玉骰盘：抛射初速 + 重力弹跳 + 盘壁碰撞 + 伪3D翻滚 + 骨骰点阵

signal dice_settled(idx: int, val: int, running_sum: int)
signal roll_finished(total: int)

const TRAY_PAD := 28.0
const DICE_HALF := 25.0
const GRAVITY := 1650.0
const BOUNCE := 0.48

var _dice: Array[Dictionary] = []
var _ripples: Array[Dictionary] = []
var _rolling: bool = false
var _tier_color: Color = Color("#f2c96b")
var _running_sum: int = 0
var _emitted_done: bool = false

func _ready() -> void:
	custom_minimum_size = Vector2(0, 226)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _tray_size() -> Vector2:
	return Vector2(maxf(size.x, 860.0), maxf(size.y, 226.0))

func show_idle_dice(count: int) -> void:
	_rolling = false
	_emitted_done = false
	_dice.clear()
	_ripples.clear()
	var n := clampi(count, 1, 5)
	var ts := _tray_size()
	var gap := 86.0
	var start_x := ts.x * 0.5 - float(n - 1) * gap * 0.5
	var cy := ts.y * 0.5
	var preset_vals := [6, 5, 3, 4, 2]
	for i in range(n):
		_dice.append({
			"pos": Vector2(start_x + float(i) * gap, cy),
			"vel": Vector2.ZERO,
			"z": 0.0,
			"vz": 0.0,
			"rot": 0.0,
			"vrot": 0.0,
			"tumble": 0.0,
			"vtumble": 0.0,
			"target": preset_vals[i % preset_vals.size()],
			"shown": preset_vals[i % preset_vals.size()],
			"settled": false,
			"glow": 0.0
		})
	queue_redraw()

func start_roll(target_rolls: Array, tier_col: Color) -> void:
	_tier_color = tier_col
	_dice.clear()
	_ripples.clear()
	_running_sum = 0
	_emitted_done = false
	_rolling = true

	var n := target_rolls.size()
	var ts := _tray_size()
	var spread_w := minf(ts.x - 160.0, float(n) * 115.0)
	var base_x := ts.x * 0.5 - spread_w * 0.5
	for i in range(n):
		var tx := base_x + (float(i) + 0.5) * (spread_w / maxf(1.0, float(n))) + randf_range(-18.0, 18.0)
		var start_p := Vector2(clampf(tx, 70.0, ts.x - 70.0), ts.y - 36.0)
		var vx := (ts.x * 0.5 - start_p.x) * randf_range(0.55, 1.05) + randf_range(-150.0, 150.0)
		var vy := randf_range(-340.0, -210.0)
		_dice.append({
			"pos": start_p,
			"vel": Vector2(vx, vy),
			"z": randf_range(75.0, 118.0),
			"vz": randf_range(160.0, 290.0),
			"rot": randf() * TAU,
			"vrot": randf_range(-14.0, 14.0),
			"tumble": randf() * TAU,
			"vtumble": randf_range(18.0, 26.0),
			"target": int(target_rolls[i]),
			"shown": randi_range(1, 6),
			"settled": false,
			"glow": 0.0
		})
	AudioMgr.play_sfx("tower_gong", -6.0, 0.04)
	queue_redraw()

func is_rolling() -> bool:
	return _rolling

func _process(delta: float) -> void:
	if _rolling or _ripples.size() > 0:
		step_sim(minf(delta, 0.05))

func step_sim(dt: float) -> void:
	var ts := _tray_size()
	var min_x := TRAY_PAD + DICE_HALF
	var max_x := ts.x - TRAY_PAD - DICE_HALF
	var min_y := TRAY_PAD + DICE_HALF
	var max_y := ts.y - TRAY_PAD - DICE_HALF

	for i in range(_ripples.size() - 1, -1, -1):
		_ripples[i].age += dt
		if float(_ripples[i].age) >= float(_ripples[i].life):
			_ripples.remove_at(i)

	if not _rolling:
		queue_redraw()
		return

	var all_settled := true
	for i in range(_dice.size()):
		var d: Dictionary = _dice[i]
		if bool(d.settled):
			d["glow"] = maxf(0.0, float(d.glow) - dt * 1.4)
			continue
		all_settled = false

		# 垂直重力与弹性弹跳
		var vz := float(d.vz) - GRAVITY * dt
		var z := float(d.z) + vz * dt
		if z <= 0.0:
			z = 0.0
			if absf(vz) > 95.0:
				vz = -vz * BOUNCE
				d["vel"] = Vector2(d.vel) * 0.82
				d["vrot"] = float(d.vrot) * 0.78 + randf_range(-3.0, 3.0)
				_ripples.append({"pos": Vector2(d.pos), "age": 0.0, "life": 0.36, "col": Color("#e0bc75")})
				AudioMgr.play_sfx("ui_click", -8.0, 0.08)
			else:
				vz = 0.0
		d["z"] = z
		d["vz"] = vz

		# 平面惯性与摩擦
		var pos := Vector2(d.pos) + Vector2(d.vel) * dt
		var fric := 0.992 if z > 2.0 else pow(0.06, dt)
		var vel := Vector2(d.vel) * fric

		if pos.x < min_x:
			pos.x = min_x; vel.x = absf(vel.x) * 0.65
		elif pos.x > max_x:
			pos.x = max_x; vel.x = -absf(vel.x) * 0.65
		if pos.y < min_y:
			pos.y = min_y; vel.y = absf(vel.y) * 0.65
		elif pos.y > max_y:
			pos.y = max_y; vel.y = -absf(vel.y) * 0.65
		d["pos"] = pos
		d["vel"] = vel

		# 自转与伪 3D 翻滚切点数
		d["rot"] = float(d.rot) + float(d.vrot) * dt
		d["vrot"] = float(d.vrot) * pow(0.14, dt)
		var prev_t := float(d.tumble)
		var next_t := prev_t + float(d.vtumble) * dt
		d["tumble"] = next_t
		d["vtumble"] = float(d.vtumble) * pow(0.12, dt)
		if int(floor(prev_t / PI)) != int(floor(next_t / PI)) and float(d.vtumble) > 2.4:
			d["shown"] = randi_range(1, 6)

		# 停稳判定与归正
		if z <= 0.1 and absf(vz) < 15.0 and vel.length() < 18.0 and absf(float(d.vrot)) < 0.7 and float(d.vtumble) < 1.8:
			d["settled"] = true
			d["vel"] = Vector2.ZERO
			d["vrot"] = 0.0
			d["vtumble"] = 0.0
			d["shown"] = int(d.target)
			d["rot"] = snappedf(float(d.rot), PI * 0.5) * 0.12
			d["glow"] = 1.0
			_running_sum += int(d.target)
			_ripples.append({"pos": pos, "age": 0.0, "life": 0.52, "col": _tier_color})
			AudioMgr.play_sfx("ui_click", -3.0, 0.03)
			dice_settled.emit(i, int(d.target), _running_sum)

	# 骰子间圆形分离推力防重叠
	var min_sep := DICE_HALF * 2.25
	for i in range(_dice.size()):
		for j in range(i + 1, _dice.size()):
			var p1 := Vector2(_dice[i].pos)
			var p2 := Vector2(_dice[j].pos)
			var diff := p2 - p1
			var dist := diff.length()
			if dist < min_sep and dist > 0.01:
				var push := diff.normalized() * (min_sep - dist) * 0.5
				_dice[i]["pos"] = Vector2(clampf(p1.x - push.x, min_x, max_x), clampf(p1.y - push.y, min_y, max_y))
				_dice[j]["pos"] = Vector2(clampf(p2.x + push.x, min_x, max_x), clampf(p2.y + push.y, min_y, max_y))

	if all_settled and not _emitted_done:
		_emitted_done = true
		_rolling = false
		roll_finished.emit(_running_sum)
	queue_redraw()

func _draw() -> void:
	var ts := _tray_size()
	# 檀木暗金边框骰盘 + 青墨绒底
	draw_rect(Rect2(Vector2.ZERO, ts), Color("#2b2117"))
	draw_rect(Rect2(Vector2(6, 6), ts - Vector2(12, 12)), Color("#142228"))
	draw_rect(Rect2(Vector2(6, 6), ts - Vector2(12, 12)), Color("#c89e54", 0.72), false, 2.0)
	draw_rect(Rect2(Vector2(14, 14), ts - Vector2(28, 28)), Color("#c89e54", 0.25), false, 1.0)

	# 盘心淡金八卦圆阵底纹
	var center := ts * 0.5
	draw_arc(center, 74.0, 0, TAU, 48, Color("#c89e54", 0.16), 2.0)
	draw_arc(center, 52.0, 0, TAU, 36, Color("#6eb5a0", 0.14), 1.5)

	# 落地水墨波纹
	for rp in _ripples:
		var p := clampf(float(rp.age) / float(rp.life), 0.0, 1.0)
		var c: Color = rp.col
		draw_arc(Vector2(rp.pos), 20.0 + p * 46.0, 0, TAU, 28, Color(c.r, c.g, c.b, (1.0 - p) * 0.75), 2.5 * (1.0 - p))

	# 依次绘制玉骰（按高度排序让高空骰在上方）
	var order := range(_dice.size())
	order.sort_custom(func(a: int, b: int): return float(_dice[a].z) < float(_dice[b].z))
	for idx in order:
		_draw_die(_dice[idx])

func _draw_die(d: Dictionary) -> void:
	var base_pos := Vector2(d.pos)
	var z := float(d.z)
	var scale_z := 1.0 + z * 0.0022
	var sq_x := 1.0 if bool(d.settled) else maxf(0.32, absf(cos(float(d.tumble))))

	# 地面阴影随高度偏移与缩放
	var sh_pos := base_pos + Vector2(4.0 + z * 0.14, 7.0 + z * 0.18)
	var sh_sz := DICE_HALF * (1.05 - minf(0.35, z * 0.002))
	draw_set_transform(sh_pos, float(d.rot), Vector2(sq_x, 1.0))
	draw_rect(Rect2(-sh_sz, -sh_sz, sh_sz * 2.0, sh_sz * 2.0), Color(0, 0, 0, 0.36))

	# 玉骰本体（向上抬升 z）
	var draw_pos := base_pos - Vector2(0, z * 0.72)
	draw_set_transform(draw_pos, float(d.rot), Vector2(scale_z * sq_x, scale_z))

	# 侧边厚实玉质阴影 + 宣纸正面
	var h := DICE_HALF
	draw_rect(Rect2(-h, -h + 4.0, h * 2.0, h * 2.0), Color("#b7a78a"))
	draw_rect(Rect2(-h, -h, h * 2.0, h * 2.0), Color("#f5efe2"))
	var bcol := _tier_color if bool(d.settled) else Color("#3b2e22")
	draw_rect(Rect2(-h, -h, h * 2.0, h * 2.0), bcol, false, 2.6 if bool(d.settled) else 2.0)

	if bool(d.settled) and float(d.glow) > 0.02:
		draw_rect(Rect2(-h - 4.0, -h - 4.0, (h + 4.0) * 2.0, (h + 4.0) * 2.0), Color(_tier_color.r, _tier_color.g, _tier_color.b, float(d.glow) * 0.65), false, 2.0)

	# 中式骨骰点阵（1点大朱砂红，4点朱砂红，其余浓墨黑）
	var val := int(d.shown)
	var off := 12.5
	var pips := {
		1: [Vector2.ZERO],
		2: [Vector2(-off, -off), Vector2(off, off)],
		3: [Vector2(-off, -off), Vector2.ZERO, Vector2(off, off)],
		4: [Vector2(-off, -off), Vector2(off, -off), Vector2(-off, off), Vector2(off, off)],
		5: [Vector2(-off, -off), Vector2(off, -off), Vector2.ZERO, Vector2(-off, off), Vector2(off, off)],
		6: [Vector2(-off, -off), Vector2(off, -off), Vector2(-off, 0), Vector2(off, 0), Vector2(-off, off), Vector2(off, off)]
	}
	var pip_col := Color("#b8332a") if (val == 1 or val == 4) else Color("#181d22")
	var pip_r := 6.6 if val == 1 else 4.2
	for pt in pips.get(val, [Vector2.ZERO]):
		draw_circle(pt, pip_r, pip_col)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
