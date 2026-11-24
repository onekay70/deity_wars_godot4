class_name UIThemeHelper
extends RefCounted

const CYAN_NEON := Color("#6bdfeb")
const GOLD_RELIC := Color("#edc785")
const MAGENTA_CYBER := Color("#ed7bb2")
const OBSIDIAN_PANEL := Color("#131b2b")
const HEADING_FONT := preload("res://assets/fonts/DejaVuSerif-Bold.ttf")

static func style_heading(label: Label, color: Color) -> void:
	label.add_theme_font_override("font", HEADING_FONT)
	label.add_theme_color_override("font_color", color)

static func build_game_theme() -> Theme:
	var t := Theme.new()

	var panel_st := StyleBoxFlat.new()
	panel_st.bg_color = OBSIDIAN_PANEL
	panel_st.border_width_left = 2
	panel_st.border_width_top = 1
	panel_st.border_width_right = 1
	panel_st.border_width_bottom = 2
	panel_st.border_color = Color("#645741")
	panel_st.corner_radius_top_left = 10
	panel_st.corner_radius_top_right = 2
	panel_st.corner_radius_bottom_left = 2
	panel_st.corner_radius_bottom_right = 10
	panel_st.content_margin_left = 12
	panel_st.content_margin_top = 10
	panel_st.content_margin_right = 12
	panel_st.content_margin_bottom = 10
	t.set_stylebox("panel", "PanelContainer", panel_st)

	var btn_norm := StyleBoxFlat.new()
	btn_norm.bg_color = Color(0.09, 0.13, 0.22, 0.96)
	btn_norm.border_width_left = 2
	btn_norm.border_width_top = 1
	btn_norm.border_width_right = 1
	btn_norm.border_width_bottom = 2
	btn_norm.border_color = Color("#4a7182")
	btn_norm.corner_radius_top_left = 7
	btn_norm.corner_radius_top_right = 2
	btn_norm.corner_radius_bottom_left = 2
	btn_norm.corner_radius_bottom_right = 7
	btn_norm.content_margin_left = 12
	btn_norm.content_margin_top = 6
	btn_norm.content_margin_right = 12
	btn_norm.content_margin_bottom = 6

	var btn_hover := btn_norm.duplicate()
	btn_hover.bg_color = Color(0.14, 0.21, 0.34, 1.0)
	btn_hover.border_color = GOLD_RELIC

	var btn_press := btn_norm.duplicate()
	btn_press.bg_color = Color(0.06, 0.09, 0.16, 1.0)
	btn_press.border_color = MAGENTA_CYBER

	var focus := btn_norm.duplicate() as StyleBoxFlat
	focus.draw_center = false
	focus.border_color = CYAN_NEON
	focus.set_border_width_all(2)

	var btn_dis := btn_norm.duplicate()
	btn_dis.bg_color = Color(0.07, 0.08, 0.12, 0.60)
	btn_dis.border_color = Color(0.24, 0.28, 0.36, 0.50)

	for ctrl_type in ["Button", "OptionButton"]:
		t.set_stylebox("normal", ctrl_type, btn_norm)
		t.set_stylebox("hover", ctrl_type, btn_hover)
		t.set_stylebox("pressed", ctrl_type, btn_press)
		t.set_stylebox("disabled", ctrl_type, btn_dis)
		t.set_stylebox("focus", ctrl_type, focus)
		t.set_color("font_color", ctrl_type, Color(0.92, 0.97, 1.0))
		t.set_color("font_hover_color", ctrl_type, Color(1.0, 0.90, 0.55))
		t.set_color("font_disabled_color", ctrl_type, Color(0.45, 0.50, 0.58))

	t.set_stylebox("panel", "PopupMenu", panel_st)
	t.set_stylebox("hover", "PopupMenu", btn_hover)
	t.set_color("font_color", "Label", Color("#e2ded4"))
	t.set_color("default_color", "RichTextLabel", Color("#e2ded4"))

	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.03, 0.04, 0.07, 0.95)
	pb_bg.border_width_left = 1
	pb_bg.border_width_top = 1
	pb_bg.border_width_right = 1
	pb_bg.border_width_bottom = 1
	pb_bg.border_color = Color(0.0, 0.78, 0.92, 0.55)
	pb_bg.corner_radius_top_left = 5
	pb_bg.corner_radius_top_right = 5
	pb_bg.corner_radius_bottom_left = 5
	pb_bg.corner_radius_bottom_right = 5

	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = GOLD_RELIC
	pb_fill.corner_radius_top_left = 4
	pb_fill.corner_radius_top_right = 4
	pb_fill.corner_radius_bottom_left = 4
	pb_fill.corner_radius_bottom_right = 4

	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)

	var tab_panel := StyleBoxFlat.new()
	tab_panel.bg_color = Color(0.045, 0.056, 0.098, 0.76)
	tab_panel.border_width_left = 2
	tab_panel.border_width_top = 2
	tab_panel.border_width_right = 2
	tab_panel.border_width_bottom = 2
	tab_panel.border_color = Color("#465e70")
	tab_panel.corner_radius_top_right = 10
	tab_panel.corner_radius_bottom_left = 4
	tab_panel.corner_radius_bottom_right = 10
	tab_panel.content_margin_left = 14
	tab_panel.content_margin_top = 12
	tab_panel.content_margin_right = 14
	tab_panel.content_margin_bottom = 12
	t.set_stylebox("panel", "TabContainer", tab_panel)

	var tab_sel := StyleBoxFlat.new()
	tab_sel.bg_color = Color(0.14, 0.12, 0.09, 0.98)
	tab_sel.border_width_left = 2
	tab_sel.border_width_top = 2
	tab_sel.border_width_right = 2
	tab_sel.border_color = GOLD_RELIC
	tab_sel.corner_radius_top_left = 8
	tab_sel.corner_radius_top_right = 3
	tab_sel.content_margin_left = 15
	tab_sel.content_margin_right = 15
	tab_sel.content_margin_top = 7
	tab_sel.content_margin_bottom = 7

	var tab_unsel := tab_sel.duplicate()
	tab_unsel.bg_color = Color(0.06, 0.08, 0.13, 0.90)
	tab_unsel.border_color = Color(0.24, 0.32, 0.44, 0.75)

	var tab_hov := tab_sel.duplicate()
	tab_hov.bg_color = Color(0.09, 0.14, 0.22, 0.95)
	tab_hov.border_color = CYAN_NEON

	t.set_stylebox("tab_selected", "TabContainer", tab_sel)
	t.set_stylebox("tab_unselected", "TabContainer", tab_unsel)
	t.set_stylebox("tab_hovered", "TabContainer", tab_hov)
	t.set_color("font_selected_color", "TabContainer", Color(1.0, 0.88, 0.42))
	t.set_color("font_unselected_color", "TabContainer", Color(0.62, 0.72, 0.82))
	t.set_color("font_hovered_color", "TabContainer", CYAN_NEON)

	return t

static func style_accent_panel(panel: Control, border_col: Color, bg_col: Color = OBSIDIAN_PANEL) -> void:
	if not panel:
		return
	var st := StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_width_left = 2
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 2
	st.border_color = border_col
	st.corner_radius_top_left = 9
	st.corner_radius_top_right = 2
	st.corner_radius_bottom_left = 2
	st.corner_radius_bottom_right = 9
	st.content_margin_left = 12
	st.content_margin_top = 10
	st.content_margin_right = 12
	st.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", st)

static func style_primary_cta(btn: Button, fill_col: Color, border_col: Color) -> void:
	if not btn:
		return
	var norm := StyleBoxFlat.new()
	norm.bg_color = fill_col
	norm.border_width_left = 2
	norm.border_width_top = 2
	norm.border_width_right = 2
	norm.border_width_bottom = 3
	norm.border_color = border_col
	norm.corner_radius_top_left = 8
	norm.corner_radius_top_right = 2
	norm.corner_radius_bottom_left = 2
	norm.corner_radius_bottom_right = 8
	norm.content_margin_left = 14
	norm.content_margin_top = 8
	norm.content_margin_right = 14
	norm.content_margin_bottom = 8

	var hov := norm.duplicate()
	hov.bg_color = fill_col.lightened(0.16)
	hov.border_color = border_col.lightened(0.22)

	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_font_size_override("font_size", 14)

static func style_progress_fill(bar: ProgressBar, fill_col: Color) -> void:
	if not bar:
		return
	var st := StyleBoxFlat.new()
	st.bg_color = fill_col
	st.corner_radius_top_left = 4
	st.corner_radius_top_right = 4
	st.corner_radius_bottom_left = 4
	st.corner_radius_bottom_right = 4
	bar.add_theme_stylebox_override("fill", st)
