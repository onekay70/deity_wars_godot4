extends Control

enum Mode { ENHANCE, EVOLVE }

var current_mode: Mode = Mode.ENHANCE
var selected_base_uid: String = ""
var selected_material_uids: Array[String] = []

@onready var lbl_gil: Label = %LblGil
@onready var lbl_archive: Label = %LblArchive
@onready var btn_mode_enhance: Button = %BtnModeEnhance
@onready var btn_mode_evolve: Button = %BtnModeEvolve
@onready var lbl_base_info: RichTextLabel = %LblBaseInfo
@onready var lbl_preview: RichTextLabel = %LblPreview
@onready var btn_execute: Button = %BtnExecute
@onready var btn_clear: Button = %BtnClear
@onready var lbl_status: Label = %LblStatus
@onready var card_list_box: VBoxContainer = %CardListBox

func _ready() -> void:
	theme = UIThemeHelper.build_game_theme()
	UIThemeHelper.style_heading($Margin/VBox/HeaderRow/Title, UIThemeHelper.GOLD_RELIC)
	AudioManager.play_music("workshop")
	GameManager.state_changed.connect(_refresh_all)
	btn_mode_enhance.pressed.connect(func(): _switch_mode(Mode.ENHANCE))
	btn_mode_evolve.pressed.connect(func(): _switch_mode(Mode.EVOLVE))
	btn_execute.pressed.connect(_on_execute_pressed)
	btn_clear.pressed.connect(_on_clear_pressed)
	%BtnAddPack.pressed.connect(_on_add_test_pack)
	%BtnReset.pressed.connect(_on_reset_pressed)
	%BtnAddPack.visible = OS.is_debug_build()
	%BtnReset.visible = OS.is_debug_build()
	_switch_mode(Mode.ENHANCE)

func _switch_mode(m: Mode) -> void:
	current_mode = m
	selected_material_uids.clear()
	btn_mode_enhance.disabled = (m == Mode.ENHANCE)
	btn_mode_evolve.disabled = (m == Mode.EVOLVE)
	_refresh_all()

func _refresh_all() -> void:
	lbl_gil.text = "GIL: %d" % GameManager.gil
	lbl_archive.text = "ARCHIVE: %d/%d Discovered | %d LvMAX" % [
		GameManager.archive_discovered.size(),
		GameManager.templates.size(),
		GameManager.archive_max_lv.size()
	]

	# Validate existing selections
	if selected_base_uid != "":
		var base := GameManager.find_card(selected_base_uid)
		if base == null or (current_mode == Mode.EVOLVE and base.locked):
			selected_base_uid = ""
	var valid_mats: Array[String] = []
	for uid in selected_material_uids:
		if uid != selected_base_uid and GameManager.find_card(uid) != null:
			valid_mats.append(uid)
	selected_material_uids = valid_mats

	_update_base_and_preview()
	_rebuild_card_list()

func _update_base_and_preview() -> void:
	var base := GameManager.find_card(selected_base_uid)
	if not base:
		lbl_base_info.text = "[b]BASE CARD:[/b] (Pilih kad dari senarai di bawah untuk dijadikan Base)"
		lbl_preview.text = "Pilih Base Card terlebih dahulu."
		btn_execute.disabled = true
		btn_execute.text = "EXECUTE"
		return

	var tpl := base.get_template()
	var fac_str := _faction_name(tpl.faction)
	var rar_str := _rarity_name(tpl.rarity)
	lbl_base_info.text = "[b][%s] %s[/b] (%s | Stage %d/%d)\nLv: %d/%d (EXP: %d/%d) | COST: %d\nATK: %d  |  DEF: %d\nSkill: [i]%s[/i] - %s" % [
		rar_str, tpl.card_name, fac_str, tpl.evolution_stage, tpl.max_evolution_stage,
		base.level, base.get_max_level(), base.exp, base.get_exp_to_next_level(), tpl.cost,
		base.get_current_atk(), base.get_current_def(),
		tpl.skill_name, tpl.skill_desc
	]

	if current_mode == Mode.ENHANCE:
		btn_execute.text = "ENHANCE (%d Bahan)" % selected_material_uids.size()
		var mats: Array[CardInstance] = []
		for uid in selected_material_uids:
			var c := GameManager.find_card(uid)
			if c:
				mats.append(c)
		var prev := CardFusionController.preview_enhance(base, mats)
		if not prev.get("valid", false):
			lbl_preview.text = "[color=yellow]%s[/color]" % prev.get("reason", "")
			btn_execute.disabled = true
		else:
			lbl_preview.text = "[b]PREVIEW ENHANCE:[/b]\nLv: %d -> [color=lime]%d[/color] (+%d EXP)\nATK: %d -> [color=lime]%d[/color] | DEF: %d -> [color=lime]%d[/color]\nKos Gil: [color=gold]%d Gil[/color]" % [
				prev["old_level"], prev["new_level"], prev["total_exp"],
				prev["old_atk"], prev["new_atk"],
				prev["old_def"], prev["new_def"],
				prev["gil_cost"]
			]
			btn_execute.disabled = false
	else:
		btn_execute.text = "EVOLVE CARD"
		if selected_material_uids.is_empty():
			lbl_preview.text = "Pilih [b]1 kad kembar (%s)[/b] untuk Evolve." % tpl.card_name
			btn_execute.disabled = true
		else:
			var partner := GameManager.find_card(selected_material_uids[0])
			var prev := CardFusionController.preview_evolve(base, partner)
			if not prev.get("valid", false):
				lbl_preview.text = "[color=yellow]%s[/color]" % prev.get("reason", "")
				btn_execute.disabled = true
			else:
				var next_t: CardData = prev["next_template"]
				lbl_preview.text = "[b]PREVIEW EVOLVE:[/b]\nHasil: [color=cyan][%s] %s[/color] (Stage %d/%d)\nATK Baharu: [color=lime]%d[/color] | DEF Baharu: [color=lime]%d[/color] | COST: %d\nKos Gil: [color=gold]%d Gil[/color]" % [
					_rarity_name(next_t.rarity), next_t.card_name,
					next_t.evolution_stage, next_t.max_evolution_stage,
					prev["result_atk"], prev["result_def"], next_t.cost,
					prev["gil_cost"]
				]
				btn_execute.disabled = false

func _rebuild_card_list() -> void:
	for child in card_list_box.get_children():
		child.queue_free()

	for card in GameManager.inventory:
		var tpl := card.get_template()
		if not tpl:
			continue

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var is_base := (card.uid == selected_base_uid)
		var is_mat := selected_material_uids.has(card.uid)

		var tag := ""
		if is_base:
			tag = "[BASE] "
		elif is_mat:
			tag = "[BAHAN] " if current_mode == Mode.ENHANCE else "[PARTNER] "

		var lock_txt := " [LOCK]" if card.locked else ""
		var info_lbl := Label.new()
		info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_lbl.text = "%s[%s] %s (%s) | Lv.%d/%d | ATK:%d DEF:%d%s" % [
			tag, _rarity_name(tpl.rarity), tpl.card_name, _faction_name(tpl.faction),
			card.level, card.get_max_level(), card.get_current_atk(), card.get_current_def(), lock_txt
		]
		if is_base:
			info_lbl.modulate = Color(0.4, 0.9, 1.0)
		elif is_mat:
			info_lbl.modulate = Color(0.5, 1.0, 0.5)
		row.add_child(info_lbl)

		var btn_base := Button.new()
		btn_base.text = "Base"
		btn_base.disabled = is_base or tpl.is_material or (current_mode == Mode.EVOLVE and card.locked)
		btn_base.pressed.connect(func(): _select_base(card.uid))
		row.add_child(btn_base)

		var btn_mat := Button.new()
		btn_mat.text = "Pilih" if not is_mat else "Batal"
		btn_mat.disabled = is_base or card.locked
		btn_mat.pressed.connect(func(): _toggle_material(card.uid))
		row.add_child(btn_mat)

		var btn_lock := Button.new()
		btn_lock.text = "Unlock" if card.locked else "Lock"
		btn_lock.pressed.connect(func(): GameManager.toggle_lock(card.uid))
		row.add_child(btn_lock)

		card_list_box.add_child(row)

func _select_base(uid: String) -> void:
	selected_base_uid = uid
	selected_material_uids.erase(uid)
	_refresh_all()

func _toggle_material(uid: String) -> void:
	if selected_material_uids.has(uid):
		selected_material_uids.erase(uid)
	else:
		if current_mode == Mode.EVOLVE:
			selected_material_uids.clear()
		selected_material_uids.append(uid)
	_refresh_all()

func _on_execute_pressed() -> void:
	if current_mode == Mode.ENHANCE:
		var res := GameManager.execute_enhance(selected_base_uid, selected_material_uids)
		lbl_status.text = res.get("msg", "")
		if res.get("ok", false):
			selected_material_uids.clear()
	else:
		if selected_material_uids.is_empty():
			return
		var res := GameManager.execute_evolve(selected_base_uid, selected_material_uids[0])
		lbl_status.text = res.get("msg", "")
		if res.get("ok", false):
			selected_base_uid = res.get("evolved_uid", "")
			selected_material_uids.clear()
	_refresh_all()

func _on_clear_pressed() -> void:
	selected_base_uid = ""
	selected_material_uids.clear()
	lbl_status.text = "Pilihan dikosongkan."
	_refresh_all()

func _on_add_test_pack() -> void:
	GameManager.gil += 5000
	GameManager.add_card("arth_1", 1)
	GameManager.add_card("jackal_1", 1)
	GameManager.add_card("seraph_1", 1)
	GameManager.add_card("mat_slime", 1)
	GameManager.add_card("mat_kujata", 1)
	GameManager.save_game()
	lbl_status.text = "+5000 Gil & 5 kad ujian ditambah ke Inventory!"
	_refresh_all()

func _on_reset_pressed() -> void:
	selected_base_uid = ""
	selected_material_uids.clear()
	GameManager.reset_starter_data()
	lbl_status.text = "Data permainan ditetapkan semula ke Starter Pack."

func _faction_name(f: CardData.Faction) -> String:
	match f:
		CardData.Faction.EARTH: return "Earth"
		CardData.Faction.HEAVEN: return "Heaven"
		CardData.Faction.HELL: return "Hell"
		CardData.Faction.MATERIAL: return "Material"
	return "Unknown"

func _rarity_name(r: CardData.Rarity) -> String:
	match r:
		CardData.Rarity.N: return "N"
		CardData.Rarity.R: return "R"
		CardData.Rarity.R_PLUS: return "R+"
		CardData.Rarity.RR: return "RR"
		CardData.Rarity.SR: return "SR"
		CardData.Rarity.SSR: return "SSR"
		CardData.Rarity.LR: return "LR"
	return "N"
