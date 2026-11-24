class_name CardWidget
extends PanelContainer

signal primary_clicked(uid: String)
signal secondary_clicked(uid: String)
signal lock_clicked(uid: String)

var card_uid: String = ""
static var _art_cache: Dictionary = {}

static func _get_card_texture(card_id: String) -> Texture2D:
	if _art_cache.has(card_id):
		return _art_cache[card_id]
	var path := "res://assets/cards/%s.png" % card_id
	if ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		_art_cache[card_id] = tex
		return tex
	_art_cache[card_id] = null
	return null

static func create_card_view(
		card: CardInstance,
		compact: bool = false,
		badge_text: String = "",
		border_override: Color = Color(0, 0, 0, 0),
		btn1_label: String = "",
		btn1_disabled: bool = false,
		btn2_label: String = "",
		btn2_disabled: bool = false,
		show_lock: bool = false,
		arena_mode: bool = false
	) -> CardWidget:
	var w := CardWidget.new()
	w.card_uid = card.uid
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL if not arena_mode else Control.SIZE_SHRINK_CENTER
	if arena_mode:
		w.custom_minimum_size = Vector2(162, 214)
	else:
		w.custom_minimum_size = Vector2(210, 304) if not compact else Vector2(188, 256)

	var tpl := card.get_template()
	if not tpl:
		return w

	var fac_color := _get_faction_color(tpl.faction)
	var rar_color := _get_rarity_color(tpl.rarity)

	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color("#131b2b")
	frame_style.border_width_left = 3
	frame_style.border_width_top = 2
	frame_style.border_width_right = 2
	frame_style.border_width_bottom = 3
	frame_style.border_color = border_override if border_override.a > 0.0 else rar_color
	frame_style.corner_radius_top_left = 9
	frame_style.corner_radius_top_right = 3
	frame_style.corner_radius_bottom_left = 3
	frame_style.corner_radius_bottom_right = 9
	frame_style.content_margin_left = 6
	frame_style.content_margin_top = 6
	frame_style.content_margin_right = 6
	frame_style.content_margin_bottom = 6
	w.add_theme_stylebox_override("panel", frame_style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3 if arena_mode else 4)
	w.add_child(vbox)

	var header_panel := PanelContainer.new()
	var hdr_style := StyleBoxFlat.new()
	hdr_style.bg_color = fac_color.darkened(0.50)
	hdr_style.border_width_bottom = 2
	hdr_style.border_color = rar_color.lerp(UIThemeHelper.GOLD_RELIC, 0.18)
	hdr_style.corner_radius_top_left = 5
	hdr_style.corner_radius_top_right = 2
	hdr_style.content_margin_left = 6
	hdr_style.content_margin_right = 6
	hdr_style.content_margin_top = 2
	hdr_style.content_margin_bottom = 2
	header_panel.add_theme_stylebox_override("panel", hdr_style)
	vbox.add_child(header_panel)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 4)
	header_panel.add_child(hdr_row)

	var lbl_rar := Label.new()
	lbl_rar.text = "[%s]" % _rarity_name(tpl.rarity)
	lbl_rar.add_theme_color_override("font_color", rar_color)
	lbl_rar.add_theme_font_size_override("font_size", 11 if arena_mode else 13)
	hdr_row.add_child(lbl_rar)

	var lbl_name := Label.new()
	lbl_name.text = tpl.card_name
	lbl_name.tooltip_text = tpl.card_name
	lbl_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl_name.add_theme_font_size_override("font_size", 11 if arena_mode else 12)
	hdr_row.add_child(lbl_name)

	if not arena_mode:
		var lbl_cost := Label.new()
		lbl_cost.text = "C:%d" % tpl.cost
		lbl_cost.add_theme_color_override("font_color", Color(0.0, 0.90, 1.0))
		lbl_cost.add_theme_font_size_override("font_size", 11)
		hdr_row.add_child(lbl_cost)

	var art_panel := PanelContainer.new()
	art_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art_panel.clip_contents = true
	art_panel.custom_minimum_size = Vector2(0, 82 if arena_mode else (98 if compact else 122))
	var art_style := StyleBoxFlat.new()
	art_style.bg_color = fac_color.darkened(0.72)
	art_style.border_width_left = 1
	art_style.border_width_top = 1
	art_style.border_width_right = 1
	art_style.border_width_bottom = 1
	art_style.border_color = fac_color.lightened(0.18)
	art_style.corner_radius_top_left = 5
	art_style.corner_radius_top_right = 5
	art_style.corner_radius_bottom_left = 5
	art_style.corner_radius_bottom_right = 5
	art_style.content_margin_left = 0
	art_style.content_margin_top = 0
	art_style.content_margin_right = 0
	art_style.content_margin_bottom = 0
	art_panel.add_theme_stylebox_override("panel", art_style)
	vbox.add_child(art_panel)

	var art_tex := _get_card_texture(tpl.card_id)
	if art_tex != null:
		var tex_rect := TextureRect.new()
		tex_rect.texture = art_tex
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art_panel.add_child(tex_rect)

	var overlay_margin := MarginContainer.new()
	overlay_margin.add_theme_constant_override("margin_left", 6)
	overlay_margin.add_theme_constant_override("margin_right", 6)
	overlay_margin.add_theme_constant_override("margin_top", 4)
	overlay_margin.add_theme_constant_override("margin_bottom", 4)
	art_panel.add_child(overlay_margin)

	var art_vbox := VBoxContainer.new()
	overlay_margin.add_child(art_vbox)

	var art_top := HBoxContainer.new()
	art_vbox.add_child(art_top)

	var lbl_fac := Label.new()
	lbl_fac.text = _faction_name(tpl.faction).to_upper()
	lbl_fac.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_fac.add_theme_color_override("font_color", fac_color.lightened(0.45))
	lbl_fac.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	lbl_fac.add_theme_constant_override("outline_size", 3)
	lbl_fac.add_theme_font_size_override("font_size", 10 if arena_mode else 11)
	art_top.add_child(lbl_fac)

	var diamonds := ""
	for s in range(1, tpl.max_evolution_stage + 1):
		diamonds += "◆" if s <= tpl.evolution_stage else "◇"
	var lbl_evo := Label.new()
	lbl_evo.text = diamonds
	lbl_evo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	lbl_evo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	lbl_evo.add_theme_constant_override("outline_size", 3)
	lbl_evo.add_theme_font_size_override("font_size", 10 if arena_mode else 12)
	art_top.add_child(lbl_evo)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art_vbox.add_child(spacer)

	var status_str := badge_text
	if card.locked and not arena_mode:
		status_str = ("[LOCK] " + status_str).strip_edges()
	if status_str != "":
		var badge_bg := PanelContainer.new()
		var b_style := StyleBoxFlat.new()
		b_style.bg_color = Color(0.04, 0.05, 0.09, 0.88)
		b_style.corner_radius_top_left = 4
		b_style.corner_radius_top_right = 4
		b_style.corner_radius_bottom_left = 4
		b_style.corner_radius_bottom_right = 4
		b_style.content_margin_left = 4
		b_style.content_margin_right = 4
		b_style.content_margin_top = 1
		b_style.content_margin_bottom = 1
		badge_bg.add_theme_stylebox_override("panel", b_style)
		art_vbox.add_child(badge_bg)

		var lbl_badge := Label.new()
		lbl_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_badge.text = status_str
		lbl_badge.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30) if arena_mode else Color(0.0, 0.92, 1.0))
		lbl_badge.add_theme_font_size_override("font_size", 10 if arena_mode else 11)
		badge_bg.add_child(lbl_badge)

	if not arena_mode:
		var lv_row := HBoxContainer.new()
		lv_row.add_theme_constant_override("separation", 6)
		vbox.add_child(lv_row)

		var lbl_lv := Label.new()
		lbl_lv.text = "Lv.%d/%d" % [card.level, card.get_max_level()]
		lbl_lv.add_theme_font_size_override("font_size", 11)
		lv_row.add_child(lbl_lv)

		var exp_bar := ProgressBar.new()
		exp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		exp_bar.custom_minimum_size = Vector2(0, 10)
		exp_bar.show_percentage = false
		if card.level >= card.get_max_level():
			exp_bar.max_value = 1
			exp_bar.value = 1
		else:
			exp_bar.max_value = card.get_exp_to_next_level()
			exp_bar.value = card.exp
		lv_row.add_child(exp_bar)
	else:
		var lbl_lv_mini := Label.new()
		lbl_lv_mini.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_lv_mini.text = "Lv.%d/%d" % [card.level, card.get_max_level()]
		lbl_lv_mini.add_theme_font_size_override("font_size", 10)
		vbox.add_child(lbl_lv_mini)

	var stat_panel := PanelContainer.new()
	var stat_style := StyleBoxFlat.new()
	stat_style.bg_color = Color(0.10, 0.13, 0.20, 0.96)
	stat_style.corner_radius_top_left = 4
	stat_style.corner_radius_top_right = 4
	stat_style.corner_radius_bottom_left = 4
	stat_style.corner_radius_bottom_right = 4
	stat_style.content_margin_left = 6
	stat_style.content_margin_right = 6
	stat_style.content_margin_top = 2
	stat_style.content_margin_bottom = 2
	stat_panel.add_theme_stylebox_override("panel", stat_style)
	vbox.add_child(stat_panel)

	var stat_row := HBoxContainer.new()
	stat_panel.add_child(stat_row)

	var lbl_atk := Label.new()
	lbl_atk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_atk.text = ("A:%d" if arena_mode else "ATK %d") % card.get_current_atk()
	lbl_atk.add_theme_color_override("font_color", Color(1.0, 0.45, 0.62))
	lbl_atk.add_theme_font_size_override("font_size", 11 if arena_mode else 12)
	stat_row.add_child(lbl_atk)

	var lbl_def := Label.new()
	lbl_def.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_def.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_def.text = ("D:%d" if arena_mode else "DEF %d") % card.get_current_def()
	lbl_def.add_theme_color_override("font_color", Color(0.0, 0.88, 1.0))
	lbl_def.add_theme_font_size_override("font_size", 11 if arena_mode else 12)
	stat_row.add_child(lbl_def)

	var lbl_skill := Label.new()
	lbl_skill.text = "★ %s" % tpl.skill_name
	lbl_skill.tooltip_text = "%s: %s" % [tpl.skill_name, tpl.skill_desc]
	lbl_skill.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl_skill.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35))
	lbl_skill.add_theme_font_size_override("font_size", 10 if arena_mode else 11)
	vbox.add_child(lbl_skill)

	if btn1_label != "" or btn2_label != "" or show_lock:
		var btn_row := HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 4)
		vbox.add_child(btn_row)

		if btn1_label != "":
			var b1 := Button.new()
			b1.text = btn1_label
			b1.disabled = btn1_disabled
			b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b1.add_theme_font_size_override("font_size", 11)
			b1.pressed.connect(func():
				AudioManager.play_click()
				w.primary_clicked.emit(w.card_uid)
			)
			btn_row.add_child(b1)

		if btn2_label != "":
			var b2 := Button.new()
			b2.text = btn2_label
			b2.disabled = btn2_disabled
			b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b2.add_theme_font_size_override("font_size", 11)
			b2.pressed.connect(func():
				AudioManager.play_click()
				w.secondary_clicked.emit(w.card_uid)
			)
			btn_row.add_child(b2)

		if show_lock:
			var bl := Button.new()
			bl.text = "🔓" if card.locked else "🔒"
			bl.tooltip_text = "Unlock Card" if card.locked else "Lock Card"
			bl.add_theme_font_size_override("font_size", 11)
			bl.pressed.connect(func():
				AudioManager.play_click()
				w.lock_clicked.emit(w.card_uid)
			)
			btn_row.add_child(bl)

	return w

static func _get_faction_color(f: CardData.Faction) -> Color:
	match f:
		CardData.Faction.EARTH: return Color(0.18, 0.78, 0.48)
		CardData.Faction.HEAVEN: return Color(0.0, 0.82, 1.0)
		CardData.Faction.HELL: return Color(1.0, 0.24, 0.56)
		CardData.Faction.MATERIAL: return Color(0.68, 0.42, 0.98)
	return Color(0.5, 0.5, 0.5)

static func _get_rarity_color(r: CardData.Rarity) -> Color:
	match r:
		CardData.Rarity.N: return Color(0.72, 0.76, 0.84)
		CardData.Rarity.R: return Color(0.25, 0.88, 0.56)
		CardData.Rarity.R_PLUS: return Color(0.0, 0.90, 1.0)
		CardData.Rarity.RR: return Color(0.45, 0.62, 1.0)
		CardData.Rarity.SR: return Color(0.88, 0.42, 1.0)
		CardData.Rarity.SSR: return Color(1.0, 0.82, 0.24)
		CardData.Rarity.LR: return Color(1.0, 0.28, 0.62)
	return Color.WHITE

static func _faction_name(f: CardData.Faction) -> String:
	match f:
		CardData.Faction.EARTH: return "Earth"
		CardData.Faction.HEAVEN: return "Heaven"
		CardData.Faction.HELL: return "Hell"
		CardData.Faction.MATERIAL: return "Material"
	return "Unknown"

static func _rarity_name(r: CardData.Rarity) -> String:
	match r:
		CardData.Rarity.N: return "N"
		CardData.Rarity.R: return "R"
		CardData.Rarity.R_PLUS: return "R+"
		CardData.Rarity.RR: return "RR"
		CardData.Rarity.SR: return "SR"
		CardData.Rarity.SSR: return "SSR"
		CardData.Rarity.LR: return "LR"
	return "N"
