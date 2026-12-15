extends Node
## 中式水墨像素 UI 主题生成器（9-Slice 九宫格皮肤 + 楷宋字体链 + 宣纸/深墨双风格面板）

signal settings_changed

var SETTINGS_PATH: String = "user://settings.json"

const INK_DARK := Color("#12191e")
const INK_PANEL := Color("#172026")
const INK_BORDER := Color("#5c5344")
const GOLD := Color("#c89e54")
const GOLD_BRIGHT := Color("#e4be73")
const JADE := Color("#4f7d70")
const JADE_LIGHT := Color("#6ca393")
const CINNABAR := Color("#a83c32")
const PAPER := Color("#efe6d5")
const PAPER_DIM := Color("#c2b59d")
const PAPER_PARCHMENT := Color("#e6dac4")
const TIER_COLORS := {
	"blue": Color("#6eb5ff"),
	"purple": Color("#c586ff"),
	"gold": Color("#f2c96b"),
	"red": Color("#ff665c")
}

var theme: Theme
var _tex_cache: Dictionary = {}
var ui_mode: String = "pc" # pc | mobile
var quality_level: String = "high" # high | medium | low

func _ready() -> void:
	load_settings()
	theme = _build_theme()

func fs(base_size: int) -> int:
	return base_size + 3 if ui_mode == "mobile" else base_size

func apply_settings(new_mode: String, new_quality: String) -> void:
	ui_mode = "mobile" if new_mode == "mobile" else "pc"
	if new_quality in ["high", "medium", "low"]:
		quality_level = new_quality
	if theme != null:
		theme.default_font_size = 19 if ui_mode == "mobile" else 16
	save_settings()
	settings_changed.emit()

func save_settings() -> void:
	var data := {
		"ui_mode": ui_mode,
		"quality_level": quality_level,
		"sfx_enabled": AudioMgr.sfx_enabled,
		"bgm_enabled": AudioMgr.bgm_enabled,
		"bgm_volume": AudioMgr.bgm_volume,
		"sfx_volume": AudioMgr.sfx_volume,
		"reduce_shake": AudioMgr.reduce_shake
	}
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))
		f.close()

func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	ui_mode = "mobile" if str(d.get("ui_mode", "pc")) == "mobile" else "pc"
	var ql := str(d.get("quality_level", "high"))
	if ql in ["high", "medium", "low"]:
		quality_level = ql
	AudioMgr.sfx_enabled = bool(d.get("sfx_enabled", not bool(d.get("muted", false))))
	AudioMgr.reduce_shake = bool(d.get("reduce_shake", false))
	AudioMgr.set_bgm_volume(float(d.get("bgm_volume", 0.70)))
	AudioMgr.set_sfx_volume(float(d.get("sfx_volume", 0.85)))
	AudioMgr.set_bgm_enabled(bool(d.get("bgm_enabled", true)))

func _load_ui_tex(name: String) -> ImageTexture:
	if _tex_cache.has(name):
		return _tex_cache[name]
	var p := ProjectSettings.globalize_path("res://assets/pixel/" + name + ".png")
	if FileAccess.file_exists(p):
		var img := Image.load_from_file(p)
		if img != null and not img.is_empty():
			var t := ImageTexture.create_from_image(img)
			_tex_cache[name] = t
			return t
	return null

func _make_9slice(tex_name: String, margin: float = 14.0, pad_x: float = 12.0, pad_y: float = 8.0) -> StyleBox:
	var tex := _load_ui_tex(tex_name)
	if tex == null:
		var fb := StyleBoxFlat.new()
		fb.bg_color = INK_PANEL
		fb.border_color = GOLD
		fb.set_border_width_all(2)
		return fb
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb

func make_panel_style(bg: Color = INK_PANEL, border: Color = INK_BORDER, border_w: int = 2, pad: int = 10) -> StyleBox:
	if bg.r > 0.6:
		return _make_9slice("ui_panel_paper", 16.0, float(pad), float(pad))
	return _make_9slice("ui_panel_ink", 16.0, float(pad), float(pad))

func apply_ink_panel(panel: PanelContainer, pad: float = 12.0) -> void:
	panel.add_theme_stylebox_override("panel", _make_9slice("ui_panel_ink", 16.0, pad, pad))

func apply_paper_panel(panel: PanelContainer, pad: float = 10.0) -> void:
	panel.add_theme_stylebox_override("panel", _make_9slice("ui_panel_paper", 16.0, pad, pad))

func animate_modal_open(panel: Control, dim: ColorRect = null) -> void:
	if panel == null:
		return
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.92, 0.92)
	panel.modulate.a = 0.0
	var tw := panel.create_tween().set_parallel(true)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.16).set_ease(Tween.EASE_OUT)
	if dim != null:
		var target_a := dim.color.a
		dim.color.a = 0.0
		var dtw := dim.create_tween()
		dtw.tween_property(dim, "color:a", target_a, 0.16)

func bind_button_juice(btn: Button) -> void:
	if btn == null:
		return
	btn.mouse_entered.connect(func():
		if not btn.disabled:
			AudioMgr.play_sfx("ui_hover", -14.0, 0.05)
	)
	btn.pressed.connect(func():
		AudioMgr.play_sfx("ui_click", -7.0, 0.06)
	)

func apply_button_variant(btn: Button, variant: String = "default") -> void:
	btn.add_theme_color_override("font_color", PAPER)
	btn.add_theme_color_override("font_hover_color", Color("#fff8eb"))
	btn.add_theme_color_override("font_pressed_color", GOLD_BRIGHT)
	btn.add_theme_constant_override("outline_size", 0)
	match variant:
		"primary":
			btn.add_theme_stylebox_override("normal", _make_9slice("ui_btn_jade", 12.0, 12.0, 6.0))
			btn.add_theme_stylebox_override("hover", _make_9slice("ui_btn_hover", 12.0, 12.0, 6.0))
			btn.add_theme_stylebox_override("pressed", _make_9slice("ui_btn_normal", 12.0, 12.0, 6.0))
		"danger":
			btn.add_theme_stylebox_override("normal", _make_9slice("ui_btn_cinnabar", 12.0, 12.0, 6.0))
			btn.add_theme_stylebox_override("hover", _make_9slice("ui_btn_hover", 12.0, 12.0, 6.0))
			btn.add_theme_stylebox_override("pressed", _make_9slice("ui_btn_normal", 12.0, 12.0, 6.0))
		"gold":
			btn.add_theme_stylebox_override("normal", _make_9slice("ui_btn_gold", 12.0, 12.0, 6.0))
			btn.add_theme_stylebox_override("hover", _make_9slice("ui_btn_hover", 12.0, 12.0, 6.0))
			btn.add_theme_stylebox_override("pressed", _make_9slice("ui_btn_normal", 12.0, 12.0, 6.0))
			btn.add_theme_color_override("font_color", Color("#18120a"))
			btn.add_theme_color_override("font_hover_color", Color("#fff8eb"))
			btn.add_theme_color_override("font_pressed_color", Color("#18120a"))
			btn.add_theme_color_override("font_shadow_color", Color(1.0, 0.94, 0.78, 0.45))
			btn.add_theme_constant_override("outline_size", 0)
		"parchment":
			btn.add_theme_stylebox_override("normal", _make_9slice("ui_btn_paper", 12.0, 10.0, 6.0))
			btn.add_theme_stylebox_override("hover", _make_9slice("ui_btn_gold", 12.0, 10.0, 6.0))
			btn.add_theme_stylebox_override("pressed", _make_9slice("ui_btn_normal", 12.0, 10.0, 6.0))
			btn.add_theme_color_override("font_color", INK_DARK)
			btn.add_theme_color_override("font_hover_color", PAPER)
			btn.add_theme_color_override("font_pressed_color", GOLD_BRIGHT)
		_:
			btn.add_theme_stylebox_override("normal", _make_9slice("ui_btn_normal", 12.0, 10.0, 6.0))
			btn.add_theme_stylebox_override("hover", _make_9slice("ui_btn_hover", 12.0, 10.0, 6.0))
			btn.add_theme_stylebox_override("pressed", _make_9slice("ui_btn_gold", 12.0, 10.0, 6.0))

func make_divider() -> ColorRect:
	var d := ColorRect.new()
	d.custom_minimum_size = Vector2(0, 1)
	d.color = Color(GOLD.r, GOLD.g, GOLD.b, 0.35)
	return d

func apply_card_panel(ctrl: Control, accent: Color = GOLD, pad: float = 12.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#182229")
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.85)
	sb.border_width_left = 4
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	sb.content_margin_left = pad + 4.0
	sb.content_margin_right = pad
	sb.content_margin_top = pad - 2.0
	sb.content_margin_bottom = pad - 2.0
	ctrl.add_theme_stylebox_override("panel", sb)

func make_rich(bbcode: String, base_size: int = 14) -> RichTextLabel:
	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.selection_enabled = false
	rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rtl.add_theme_font_size_override("normal_font_size", fs(base_size))
	rtl.add_theme_font_size_override("bold_font_size", fs(base_size + 1))
	rtl.add_theme_color_override("default_color", PAPER)
	rtl.text = bbcode
	return rtl

func make_badge(txt: String, bg_col: Color, txt_col: Color = Color("#12171b")) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	p.add_theme_stylebox_override("panel", sb)
	var lb := Label.new()
	lb.text = txt
	lb.add_theme_font_size_override("font_size", fs(12))
	lb.add_theme_color_override("font_color", txt_col)
	lb.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	p.add_child(lb)
	return p

func style_progress(bar: ProgressBar, fill_color: Color = JADE, bg_color: Color = INK_DARK) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_color
	bg.border_color = INK_BORDER
	bg.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.border_color = fill_color.lightened(0.25)
	fill.set_border_width_all(1)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)

func _build_theme() -> Theme:
	var t := Theme.new()
	var sys_font := SystemFont.new()
	sys_font.font_names = PackedStringArray(["KaiTi", "STKaiti", "FangSong", "SimSun", "Microsoft YaHei"])
	t.default_font = sys_font
	t.default_font_size = 19 if ui_mode == "mobile" else 16

	t.set_color("font_color", "Label", PAPER)
	t.set_color("font_shadow_color", "Label", Color(0.05, 0.06, 0.07, 0.8))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 1)

	t.set_color("font_color", "Button", PAPER)
	t.set_color("font_hover_color", "Button", Color("#fff8eb"))
	t.set_color("font_pressed_color", "Button", GOLD_BRIGHT)
	t.set_color("font_disabled_color", "Button", Color(0.76, 0.73, 0.68, 0.88))

	t.set_stylebox("normal", "Button", _make_9slice("ui_btn_normal", 12.0, 10.0, 6.0))
	t.set_stylebox("hover", "Button", _make_9slice("ui_btn_hover", 12.0, 10.0, 6.0))
	t.set_stylebox("pressed", "Button", _make_9slice("ui_btn_gold", 12.0, 10.0, 6.0))
	var dis := StyleBoxFlat.new()
	dis.bg_color = Color("#1d2124")
	dis.border_color = Color("#34393d")
	dis.set_border_width_all(1)
	dis.content_margin_left = 10; dis.content_margin_right = 10
	t.set_stylebox("disabled", "Button", dis)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())

	t.set_stylebox("panel", "PanelContainer", _make_9slice("ui_panel_ink", 16.0, 12.0, 10.0))
	t.set_stylebox("panel", "Panel", _make_9slice("ui_panel_ink", 16.0, 0.0, 0.0))

	var le := StyleBoxFlat.new()
	le.bg_color = INK_DARK
	le.border_color = GOLD
	le.set_border_width_all(1)
	le.content_margin_left = 8; le.content_margin_right = 8
	t.set_stylebox("normal", "LineEdit", le)
	t.set_color("font_color", "LineEdit", PAPER)
	return t
