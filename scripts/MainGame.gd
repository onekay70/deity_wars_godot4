extends Control

enum FusionMode { ENHANCE, EVOLVE }

var fusion_mode: FusionMode = FusionMode.ENHANCE
var selected_base_uid: String = ""
var selected_material_uids: Array[String] = []
var quest_log_lines: Array[String] = []
var pending_quest_index: int = -1
var pending_abandon_only: bool = false
var close_quest_dialog: ConfirmationDialog
var archive_filter_faction: int = -1

var deck_filter_faction: int = -1
var deck_filter_rarity: int = -1
var deck_sort_mode: int = 0

var fusion_filter_faction: int = -1
var fusion_filter_rarity: int = -1
var fusion_sort_mode: int = 2

@onready var top_status_panel: PanelContainer = %TopStatusPanel
@onready var lbl_player_stat: Label = %LblPlayerStat
@onready var bar_ap: ProgressBar = %BarAP
@onready var lbl_ap: Label = %LblAP
@onready var lbl_bp: Label = %LblBP
@onready var bar_exp: ProgressBar = %BarEXP
@onready var lbl_exp: Label = %LblEXP
@onready var lbl_gil_pill: Label = %LblGilPill
@onready var lbl_fp_pill: Label = %LblFpPill
@onready var lbl_tic_pill: Label = %LblTicPill
@onready var lbl_mp_summary: Label = %LblMpSummary
@onready var btn_mute_music: Button = %BtnMuteMusic
@onready var btn_mute_sfx: Button = %BtnMuteSfx
@onready var tabs: TabContainer = %Tabs

@onready var opt_quest: OptionButton = %OptQuest
@onready var lbl_quest_info: RichTextLabel = %LblQuestInfo
@onready var bar_quest_prgs: ProgressBar = %BarQuestPrgs
@onready var lbl_quest_prgs: Label = %LblQuestPrgs
@onready var btn_proceed: Button = %BtnProceed
@onready var btn_abandon_quest: Button = %BtnAbandonQuest
@onready var btn_refill_ap: Button = %BtnRefillAP
@onready var lbl_quest_log: RichTextLabel = %LblQuestLog
@onready var lbl_relics: Label = %LblRelics

@onready var lbl_battle_record: Label = %LblBattleRecord
@onready var rival_list_box: VBoxContainer = %RivalListBox
@onready var clash_stage_panel: PanelContainer = %ClashStagePanel
@onready var lbl_enemy_stage_title: Label = %LblEnemyStageTitle
@onready var enemy_battle_row: HBoxContainer = %EnemyBattleRow
@onready var vs_badge_panel: PanelContainer = %VsBadgePanel
@onready var lbl_vs_banner: Label = %LblVsBanner
@onready var lbl_player_stage_title: Label = %LblPlayerStageTitle
@onready var player_battle_row: HBoxContainer = %PlayerBattleRow
@onready var lbl_battle_report: RichTextLabel = %LblBattleReport

@onready var lbl_unalloc_mp: Label = %LblUnallocMP
@onready var lbl_atk_mp_detail: Label = %LblAtkMpDetail
@onready var lbl_def_mp_detail: Label = %LblDefMpDetail
@onready var btn_add_atk_mp: Button = %BtnAddAtkMP
@onready var btn_add_def_mp: Button = %BtnAddDefMP
@onready var atk_formation_row: HBoxContainer = %AtkFormationRow
@onready var def_formation_row: HBoxContainer = %DefFormationRow
@onready var opt_deck_faction: OptionButton = %OptDeckFaction
@onready var opt_deck_rarity: OptionButton = %OptDeckRarity
@onready var opt_deck_sort: OptionButton = %OptDeckSort
@onready var deck_card_grid: GridContainer = %DeckCardGrid
@onready var lbl_deck_status: Label = %LblDeckStatus

@onready var btn_mode_enhance: Button = %BtnModeEnhance
@onready var btn_mode_evolve: Button = %BtnModeEvolve
@onready var fusion_stage_row: HBoxContainer = %FusionStageRow
@onready var lbl_preview: RichTextLabel = %LblPreview
@onready var btn_execute_fusion: Button = %BtnExecuteFusion
@onready var btn_clear_fusion: Button = %BtnClearFusion
@onready var lbl_fusion_status: Label = %LblFusionStatus
@onready var opt_fusion_faction: OptionButton = %OptFusionFaction
@onready var opt_fusion_rarity: OptionButton = %OptFusionRarity
@onready var opt_fusion_sort: OptionButton = %OptFusionSort
@onready var fusion_card_grid: GridContainer = %FusionCardGrid

@onready var lbl_summon_currency: Label = %LblSummonCurrency
@onready var lbl_summon_status: Label = %LblSummonStatus
@onready var summon_pull_grid: GridContainer = %SummonPullGrid

@onready var lbl_gift_header: Label = %LblGiftHeader
@onready var gift_list_box: VBoxContainer = %GiftListBox
@onready var lbl_archive_summary: Label = %LblArchiveSummary
@onready var archive_card_grid: GridContainer = %ArchiveCardGrid

@onready var popup_levelup = %LevelUpPanel

func _ready() -> void:
	_apply_polished_theme()
	resized.connect(_on_viewport_resized)
	_on_viewport_resized()
	var show_test_controls := OS.is_debug_build()
	btn_refill_ap.visible = show_test_controls
	%BtnResetSave.visible = show_test_controls

	GameManager.state_changed.connect(_on_state_changed)
	GameManager.level_up_triggered.connect(_on_level_up_triggered)
	GameManager.battle_finished.connect(_on_battle_finished)

	close_quest_dialog = ConfirmationDialog.new()
	close_quest_dialog.title = "Tutup Adventure?"
	close_quest_dialog.ok_button_text = "Tutup & Reset"
	close_quest_dialog.cancel_button_text = "Teruskan"
	close_quest_dialog.confirmed.connect(_on_close_quest_confirmed)
	close_quest_dialog.canceled.connect(_on_close_quest_canceled)
	add_child(close_quest_dialog)

	tabs.tab_changed.connect(_on_tab_changed)
	_apply_tab_atmosphere(tabs.current_tab)

	_refresh_audio_buttons()
	btn_mute_music.pressed.connect(func():
		GameManager.set_music_muted(not GameManager.music_muted)
		_refresh_audio_buttons()
	)
	btn_mute_sfx.pressed.connect(func():
		GameManager.set_sfx_muted(not GameManager.sfx_muted)
		_refresh_audio_buttons()
	)

	_setup_filter_dropdowns()

	opt_quest.clear()
	for q in GameManager.quests:
		opt_quest.add_item("%s (AP -%d)" % [q["title"], q["ap_cost"]])
	opt_quest.selected = GameManager.current_quest_index
	opt_quest.item_selected.connect(_on_quest_selected)
	_refresh_quest_options()

	btn_proceed.pressed.connect(_on_proceed_pressed)
	btn_abandon_quest.pressed.connect(_on_abandon_quest_pressed)
	btn_refill_ap.pressed.connect(func():
		AudioManager.play_click()
		GameManager.refill_ap_bp()
		_append_quest_log("[color=cyan]AP & BP dipulihkan sepenuhnya![/color]")
	)

	btn_add_atk_mp.pressed.connect(func(): AudioManager.play_click(); GameManager.allocate_mp(true, 1))
	btn_add_def_mp.pressed.connect(func(): AudioManager.play_click(); GameManager.allocate_mp(false, 1))
	%BtnAutoAtk.pressed.connect(func():
		AudioManager.play_click()
		var res := GameManager.auto_build_best_deck(true)
		lbl_deck_status.text = res.get("msg", "")
	)
	%BtnAutoDef.pressed.connect(func():
		AudioManager.play_click()
		var res := GameManager.auto_build_best_deck(false)
		lbl_deck_status.text = res.get("msg", "")
	)

	btn_mode_enhance.pressed.connect(func(): AudioManager.play_click(); _switch_fusion_mode(FusionMode.ENHANCE))
	btn_mode_evolve.pressed.connect(func(): AudioManager.play_click(); _switch_fusion_mode(FusionMode.EVOLVE))
	btn_execute_fusion.pressed.connect(_on_execute_fusion)
	btn_clear_fusion.pressed.connect(func():
		AudioManager.play_click()
		selected_base_uid = ""
		selected_material_uids.clear()
		lbl_fusion_status.text = "Pilihan dikosongkan."
		_refresh_fusion_tab()
	)

	%BtnNormal1.pressed.connect(func(): _do_gacha("NORMAL", 1))
	%BtnNormal5.pressed.connect(func(): _do_gacha("NORMAL", 5))
	%BtnTicket1.pressed.connect(func(): _do_gacha("RARE_TICKET", 1))
	%BtnTicket5.pressed.connect(func(): _do_gacha("RARE_TICKET", 5))
	%BtnGil1.pressed.connect(func(): _do_gacha("RARE_GIL", 1))
	%BtnGil5.pressed.connect(func(): _do_gacha("RARE_GIL", 5))

	%BtnClaimAll.pressed.connect(func():
		AudioManager.play_click()
		var r := GameManager.claim_all_gifts()
		lbl_gift_header.text = r.get("msg", "")
	)
	%BtnArchAll.pressed.connect(func(): AudioManager.play_click(); archive_filter_faction = -1; _refresh_archive_grid())
	%BtnArchEarth.pressed.connect(func(): AudioManager.play_click(); archive_filter_faction = CardData.Faction.EARTH; _refresh_archive_grid())
	%BtnArchHeaven.pressed.connect(func(): AudioManager.play_click(); archive_filter_faction = CardData.Faction.HEAVEN; _refresh_archive_grid())
	%BtnArchHell.pressed.connect(func(): AudioManager.play_click(); archive_filter_faction = CardData.Faction.HELL; _refresh_archive_grid())

	%BtnResetSave.pressed.connect(func():
		AudioManager.play_click()
		selected_base_uid = ""
		selected_material_uids.clear()
		quest_log_lines.clear()
		for ch in summon_pull_grid.get_children():
			ch.queue_free()
		_reset_battle_stage()
		lbl_summon_status.text = "Hasil kad summon akan dipaparkan secara visual di bawah."
		GameManager.reset_starter_data()
	)

	_reset_battle_stage()
	_append_quest_log("Selamat datang ke Deadly Wars — Cyber Relics Edition!")
	_switch_fusion_mode(FusionMode.ENHANCE)
	_refresh_all()

func _on_tab_changed(index: int) -> void:
	AudioManager.play_click()
	_apply_tab_atmosphere(index)

func _apply_tab_atmosphere(index: int) -> void:
	match index:
		1:
			$BgArena.texture = preload("res://assets/bg/bg_arena.jpg")
			AudioManager.play_music("arena")
		3, 4:
			$BgArena.texture = preload("res://assets/bg/bg_workshop.jpg")
			AudioManager.play_music("workshop")
		_:
			$BgArena.texture = preload("res://assets/bg/bg_gate.jpg")
			AudioManager.play_music("hall")

func _apply_polished_theme() -> void:
	theme = UIThemeHelper.build_game_theme()

	UIThemeHelper.style_accent_panel(top_status_panel, Color("#94724b"), Color("#101727"))
	UIThemeHelper.style_heading(%GameTitle, UIThemeHelper.GOLD_RELIC)
	UIThemeHelper.style_heading(%LblMission, Color("#f2d5a0"))
	%LblChapter.add_theme_color_override("font_color", UIThemeHelper.CYAN_NEON)
	UIThemeHelper.style_accent_panel(%QuestInfoPanel, Color("#9b7954"), Color("#192232"))
	UIThemeHelper.style_accent_panel(%LblQuestLog.get_parent(), Color("#554734"), Color(0.07, 0.095, 0.15, 0.86))
	lbl_player_stat.add_theme_color_override("font_color", UIThemeHelper.GOLD_RELIC)
	lbl_player_stat.add_theme_font_size_override("font_size", 17)

	UIThemeHelper.style_accent_panel(%GilPill, UIThemeHelper.GOLD_RELIC, Color(0.11, 0.09, 0.05, 0.92))
	UIThemeHelper.style_accent_panel(%FpPill, Color(0.20, 0.88, 0.58), Color(0.05, 0.11, 0.09, 0.92))
	UIThemeHelper.style_accent_panel(%TicPill, UIThemeHelper.MAGENTA_CYBER, Color(0.11, 0.06, 0.13, 0.92))
	lbl_gil_pill.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	lbl_fp_pill.add_theme_color_override("font_color", Color(0.42, 1.0, 0.72))
	lbl_tic_pill.add_theme_color_override("font_color", Color(1.0, 0.52, 0.76))

	UIThemeHelper.style_progress_fill(bar_ap, Color(0.20, 0.85, 0.52))
	UIThemeHelper.style_progress_fill(bar_exp, UIThemeHelper.CYAN_NEON)
	UIThemeHelper.style_progress_fill(bar_quest_prgs, UIThemeHelper.GOLD_RELIC)

	UIThemeHelper.style_primary_cta(btn_proceed, Color(0.08, 0.26, 0.34), UIThemeHelper.CYAN_NEON)
	UIThemeHelper.style_primary_cta(btn_execute_fusion, Color(0.28, 0.14, 0.24), UIThemeHelper.GOLD_RELIC)

	UIThemeHelper.style_accent_panel(clash_stage_panel, UIThemeHelper.GOLD_RELIC, Color(0.05, 0.065, 0.11, 0.94))
	UIThemeHelper.style_accent_panel(vs_badge_panel, UIThemeHelper.MAGENTA_CYBER, Color(0.12, 0.06, 0.12, 0.95))
	lbl_enemy_stage_title.add_theme_color_override("font_color", Color(1.0, 0.42, 0.65))
	lbl_player_stage_title.add_theme_color_override("font_color", Color(0.0, 0.90, 1.0))

	UIThemeHelper.style_accent_panel(%NormalBannerPanel, Color(0.22, 0.85, 0.56), Color(0.06, 0.10, 0.11, 0.92))
	UIThemeHelper.style_accent_panel(%RareBannerPanel, UIThemeHelper.GOLD_RELIC, Color(0.11, 0.09, 0.07, 0.92))

func _on_viewport_resized() -> void:
	var w := size.x
	var cols := clampi(int((w - 90.0) / 226.0), 1, 7)
	%QuestArt.visible = w >= 890.0
	bar_ap.custom_minimum_size.x = clampf(w * 0.10, 44.0, 120.0)
	bar_exp.custom_minimum_size.x = bar_ap.custom_minimum_size.x
	%OptQuest.clip_text = true
	if deck_card_grid:
		deck_card_grid.columns = cols
	if fusion_card_grid:
		fusion_card_grid.columns = cols
	if summon_pull_grid:
		summon_pull_grid.columns = cols
	if archive_card_grid:
		archive_card_grid.columns = cols

func _setup_filter_dropdowns() -> void:
	opt_deck_faction.clear()
	opt_deck_faction.add_item("Faksi: Semua", -1)
	opt_deck_faction.add_item("Earth", CardData.Faction.EARTH)
	opt_deck_faction.add_item("Heaven", CardData.Faction.HEAVEN)
	opt_deck_faction.add_item("Hell", CardData.Faction.HELL)
	opt_deck_faction.item_selected.connect(func(idx: int):
		AudioManager.play_click()
		deck_filter_faction = opt_deck_faction.get_item_id(idx)
		_refresh_deck_tab()
	)

	opt_fusion_faction.clear()
	opt_fusion_faction.add_item("Faksi: Semua", -1)
	opt_fusion_faction.add_item("Earth", CardData.Faction.EARTH)
	opt_fusion_faction.add_item("Heaven", CardData.Faction.HEAVEN)
	opt_fusion_faction.add_item("Hell", CardData.Faction.HELL)
	opt_fusion_faction.add_item("Material (EXP)", CardData.Faction.MATERIAL)
	opt_fusion_faction.item_selected.connect(func(idx: int):
		AudioManager.play_click()
		fusion_filter_faction = opt_fusion_faction.get_item_id(idx)
		_refresh_fusion_tab()
	)

	for opt in [opt_deck_rarity, opt_fusion_rarity]:
		opt.clear()
		opt.add_item("Rarity: Semua", -1)
		opt.add_item("N", CardData.Rarity.N)
		opt.add_item("R", CardData.Rarity.R)
		opt.add_item("R+", CardData.Rarity.R_PLUS)
		opt.add_item("RR", CardData.Rarity.RR)
		opt.add_item("SR", CardData.Rarity.SR)
		opt.add_item("SSR", CardData.Rarity.SSR)
		opt.add_item("LR", CardData.Rarity.LR)

	opt_deck_rarity.item_selected.connect(func(idx: int):
		AudioManager.play_click()
		deck_filter_rarity = opt_deck_rarity.get_item_id(idx)
		_refresh_deck_tab()
	)
	opt_fusion_rarity.item_selected.connect(func(idx: int):
		AudioManager.play_click()
		fusion_filter_rarity = opt_fusion_rarity.get_item_id(idx)
		_refresh_fusion_tab()
	)

	for opt in [opt_deck_sort, opt_fusion_sort]:
		opt.clear()
		opt.add_item("Susun: ATK Tertinggi", 0)
		opt.add_item("Susun: DEF Tertinggi", 1)
		opt.add_item("Susun: Rarity Tertinggi", 2)
		opt.add_item("Susun: Level Tertinggi", 3)
		opt.add_item("Susun: Cost Terendah", 4)
		opt.add_item("Susun: Nama (A-Z)", 5)

	opt_deck_sort.selected = deck_sort_mode
	opt_deck_sort.item_selected.connect(func(idx: int):
		AudioManager.play_click()
		deck_sort_mode = opt_deck_sort.get_item_id(idx)
		_refresh_deck_tab()
	)

	opt_fusion_sort.selected = fusion_sort_mode
	opt_fusion_sort.item_selected.connect(func(idx: int):
		AudioManager.play_click()
		fusion_sort_mode = opt_fusion_sort.get_item_id(idx)
		_refresh_fusion_tab()
	)

func _on_level_up_triggered(new_level: int, bonus_mp: int) -> void:
	AudioManager.play_summon()
	popup_levelup.show_level(new_level, bonus_mp)

func _reset_battle_stage() -> void:
	lbl_enemy_stage_title.text = "BARISAN KAD MUSUH (ENEMY FORMATION)"
	lbl_player_stage_title.text = "BARISAN KAD ANDA (PLAYER FORMATION)"
	lbl_vs_banner.text = "⚡  VS  ⚡  (Pilih Rival di panel kiri atau jumpa musuh semasa Quest)"
	lbl_battle_report.text = "Laporan pertarungan terperinci akan dipaparkan di sini selepas pertempuran."
	_populate_battle_row(enemy_battle_row, [], [])
	_populate_battle_row(player_battle_row, GameManager.get_deck_cards(true), [])

func _on_battle_finished(res: Dictionary) -> void:
	AudioManager.play_clash()
	var enemy_name: String = str(res.get("enemy_name", "Enemy"))
	var is_atk: bool = bool(res.get("is_player_attacking", true))
	var victory: bool = bool(res.get("victory", false))
	var p_final: int = int(res.get("player_final", 0))
	var e_final: int = int(res.get("enemy_final", 0))

	var e_cards: Array[CardInstance] = []
	for item in res.get("enemy_cards", []):
		if item is CardInstance:
			e_cards.append(item)

	var p_cards: Array[CardInstance] = []
	for item in res.get("player_cards", []):
		if item is CardInstance:
			p_cards.append(item)

	var e_trig: Array = res.get("enemy_triggered_indices", [])
	var p_trig_uids: Array = res.get("player_triggered_uids", [])

	lbl_enemy_stage_title.text = "BARISAN MUSUH: %s  (TOTAL KUASA: %d)" % [enemy_name.to_upper(), e_final]
	lbl_player_stage_title.text = "BARISAN ANDA [%s]  (TOTAL KUASA: %d)" % ["ATK DECK" if is_atk else "DEF DECK", p_final]

	if victory:
		lbl_vs_banner.text = "🏆 VICTORY!  [ ANDA: %d  vs  %s: %d ] 🏆" % [p_final, enemy_name, e_final]
		lbl_vs_banner.add_theme_color_override("font_color", Color(0.40, 1.0, 0.60))
	else:
		lbl_vs_banner.text = "💀 DEFEAT!  [ ANDA: %d  vs  %s: %d ] 💀" % [p_final, enemy_name, e_final]
		lbl_vs_banner.add_theme_color_override("font_color", Color(1.0, 0.35, 0.58))

	for ch in enemy_battle_row.get_children():
		ch.queue_free()
	if e_cards.is_empty():
		enemy_battle_row.add_child(_make_battle_empty_slot("TIADA KAD MUSUH"))
	else:
		for i in range(e_cards.size()):
			var ec := e_cards[i]
			var triggered := e_trig.has(i)
			var badge := "⚡ SKILL ACTIVATE!" if triggered else "FOE SLOT %d" % (i + 1)
			var border := Color(1.0, 0.85, 0.15) if triggered else Color(1.0, 0.24, 0.56)
			var cw := CardWidget.create_card_view(ec, true, badge, border, "", false, "", false, false, true)
			enemy_battle_row.add_child(cw)

	for ch in player_battle_row.get_children():
		ch.queue_free()
	if p_cards.is_empty():
		player_battle_row.add_child(_make_battle_empty_slot("DECK ANDA KOSONG!"))
	else:
		for i in range(p_cards.size()):
			var pc := p_cards[i]
			var triggered := p_trig_uids.has(pc.uid)
			var badge := "⚡ SKILL ACTIVATE!" if triggered else "YOUR SLOT %d" % (i + 1)
			var border := Color(1.0, 0.88, 0.20) if triggered else Color(0.0, 0.90, 1.0)
			var cw := CardWidget.create_card_view(pc, true, badge, border, "", false, "", false, false, true)
			player_battle_row.add_child(cw)

	var lines: Array = res.get("logs", [])
	lbl_battle_report.text = "\n".join(lines)

func _populate_battle_row(row: HBoxContainer, cards: Array[CardInstance], trig_uids: Array) -> void:
	for ch in row.get_children():
		ch.queue_free()
	if cards.is_empty():
		row.add_child(_make_battle_empty_slot("MENUNGGU PERTEMPURAN"))
		return
	for i in range(cards.size()):
		var c := cards[i]
		var badge := "⚡ SKILL!" if trig_uids.has(c.uid) else "SLOT %d" % (i + 1)
		var cw := CardWidget.create_card_view(c, true, badge, Color(0, 0, 0, 0), "", false, "", false, false, true)
		row.add_child(cw)

func _make_battle_empty_slot(txt: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(260, 175)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.08, 0.13, 0.72)
	st.border_width_left = 2
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 2
	st.border_color = Color(0.0, 0.80, 0.95, 0.45)
	st.corner_radius_top_left = 8
	st.corner_radius_bottom_right = 8
	p.add_theme_stylebox_override("panel", st)
	var lbl := Label.new()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.text = txt
	lbl.modulate = Color(0.65, 0.72, 0.82)
	p.add_child(lbl)
	return p

func _refresh_all() -> void:
	_refresh_header()
	_refresh_quest_tab()
	_refresh_battle_tab()
	_refresh_deck_tab()
	_refresh_fusion_tab()
	_refresh_gacha_tab()
	_refresh_gift_and_archive_tab()

func _on_state_changed(scope: int) -> void:
	_refresh_header()
	if (scope & GameManager.UI_QUEST) != 0:
		_refresh_quest_tab()
	if (scope & GameManager.UI_ARENA) != 0:
		_refresh_battle_tab()
	if (scope & GameManager.UI_DECK) != 0:
		_refresh_deck_tab()
	if (scope & GameManager.UI_FUSION) != 0:
		_refresh_fusion_tab()
	if (scope & GameManager.UI_GACHA) != 0:
		_refresh_gacha_tab()
	if (scope & GameManager.UI_GIFT) != 0:
		_refresh_gift_and_archive_tab()

func _refresh_header() -> void:
	lbl_player_stat.text = "⚔ KNIGHT Lv.%d" % GameManager.player_level
	bar_ap.max_value = GameManager.max_ap
	bar_ap.value = GameManager.ap
	lbl_ap.text = "AP %d/%d" % [GameManager.ap, GameManager.max_ap]
	lbl_bp.text = "BP %d/%d" % [GameManager.bp, GameManager.max_bp]
	lbl_ap.tooltip_text = "Pulih +1 AP setiap %d minit, termasuk semasa permainan ditutup." % int(GameManager.AP_REGEN_SECONDS / 60.0)
	lbl_bp.tooltip_text = "Pulih +1 BP setiap %d minit, termasuk semasa permainan ditutup." % int(GameManager.BP_REGEN_SECONDS / 60.0)

	var req_exp := GameManager.get_exp_to_next_player_level()
	bar_exp.max_value = req_exp
	bar_exp.value = GameManager.player_exp
	lbl_exp.text = "EXP %d/%d" % [GameManager.player_exp, req_exp]

	lbl_gil_pill.text = "💰 GIL: %d" % GameManager.gil
	lbl_fp_pill.text = "🤝 FP: %d" % GameManager.friend_pts
	lbl_tic_pill.text = "🎟 TIKET: %d" % GameManager.rare_tickets

	lbl_mp_summary.text = "ATK Deck: %d/%d MP (PWR %d)   •   DEF Deck: %d/%d MP (PWR %d)   •   MP Bebas: %d   •   Gift Box: %d Hadiah" % [
		GameManager.get_deck_total_cost(true), GameManager.atk_mp, GameManager.get_deck_total_power(true),
		GameManager.get_deck_total_cost(false), GameManager.def_mp, GameManager.get_deck_total_power(false),
		GameManager.unallocated_mp, GameManager.gift_box.size()
	]

	tabs.set_tab_title(0, "Quest")
	tabs.set_tab_title(1, "Arena")
	tabs.set_tab_title(2, "Deck")
	tabs.set_tab_title(3, "Card Lab")
	tabs.set_tab_title(4, "Summon")
	tabs.set_tab_title(5, "Hadiah (%d) & Arkib" % GameManager.gift_box.size())

func _refresh_quest_tab() -> void:
	_refresh_quest_options()
	var idx := GameManager.current_quest_index
	if idx < 0 or idx >= GameManager.quests.size():
		return
	var q: Dictionary = GameManager.quests[idx]
	var q_id: String = q["id"]
	var prgs: int = int(GameManager.quest_progress.get(q_id, 0))
	var cleared_tag := "  [color=lime][STAGE CLEAR][/color]" if GameManager.quest_cleared.get(q_id, false) else ""
	var reward_status := "50% (ulangan; peluang drop juga 50%)" if int(GameManager.quest_replay_counts.get(q_id, 0)) > 0 else "100% (cubaan pertama)"

	%LblChapter.text = q["chapter"]
	var art_path: String = q.get("chapter_art", "res://assets/bg/bg_gate.jpg")
	var art: TextureRect = %QuestArt
	if art.texture == null or art.texture.resource_path != art_path:
		art.texture = load(art_path) as Texture2D
	%LblMission.text = q["title"]
	# Faksi musuh kad biasa (faksi bos sudah tertera pada baris Boss Stage di atas).
	var enemy_faction := int(q["enemy_faction"])
	var faction_line := "\nFaksi Musuh: [b]%s[/b] (kad biasa)" % CardData.faction_name(enemy_faction)
	var deck_cards := GameManager.get_deck_cards(true)
	if not deck_cards.is_empty():
		var deck_dom := BattleEngine.get_dominant_faction(deck_cards)
		var mult := BattleEngine.get_faction_multiplier(deck_dom, enemy_faction)
		var tag := "[color=gray]NEUTRAL x1.00[/color]"
		if mult > 1.0:
			tag = "[color=lime]UNTUNG x%.2f[/color]" % mult
		elif mult < 1.0:
			tag = "[color=red]RUGI x%.2f[/color]" % mult
		faction_line += "   |   Deck anda: [b]%s[/b] %s" % [CardData.faction_name(deck_dom), tag]
	lbl_quest_info.text = "Kos Tenaga: [color=cyan]-%d AP[/color]   |   Ganjaran: [color=lime]+%d EXP[/color], [color=gold]%d~%d Gil[/color], +%d FP\nBoss Stage: [b]%s[/b] (%s | DEF %d)   |   Kuasa ATK Deck Anda: [color=lime][b]%d[/b][/color]%s\nGanjaran run ini: [color=gold]%s[/color]%s" % [
		q["ap_cost"], q["exp_gain"], q["gil_min"], q["gil_max"], q.get("friend_pts_gain", 15),
		q["boss_name"], CardData.faction_name(q["boss_faction"]), q["boss_def"], GameManager.get_deck_total_power(true), cleared_tag,
		reward_status, faction_line
	]

	bar_quest_prgs.value = prgs
	lbl_quest_prgs.text = "Progres %d%%" % prgs
	btn_proceed.text = "Teruskan   ›   %d AP" % q["ap_cost"]
	btn_proceed.disabled = not GameManager.is_quest_unlocked(idx) or GameManager.ap < int(q["ap_cost"])
	btn_abandon_quest.visible = prgs > 0

	var relic_parts: Array[String] = []
	for r_name in GameManager.relics_found.keys():
		relic_parts.append("%s x%d" % [r_name, GameManager.relics_found[r_name]])
	lbl_relics.text = "🏺 Relik Ditemui: " + (", ".join(relic_parts) if not relic_parts.is_empty() else "Tiada lagi (Kumpul 3x untuk bonus King Kujata!)")

func _refresh_quest_options() -> void:
	if opt_quest.item_count != GameManager.quests.size():
		return
	for idx in range(GameManager.quests.size()):
		var q: Dictionary = GameManager.quests[idx]
		var unlocked := GameManager.is_quest_unlocked(idx)
		var option_text := "%s (AP -%d)" % [q["title"], q["ap_cost"]]
		if not unlocked:
			option_text += " [TERKUNCI]"
		opt_quest.set_item_text(idx, option_text)
		opt_quest.set_item_disabled(idx, not unlocked)
	if GameManager.current_quest_index >= 0 and GameManager.current_quest_index < opt_quest.item_count:
		opt_quest.select(GameManager.current_quest_index)

func _on_quest_selected(idx: int) -> void:
	AudioManager.play_click()
	pending_quest_index = -1
	pending_abandon_only = false
	var result := GameManager.select_quest(idx)
	if result.get("requires_confirmation", false):
		pending_quest_index = idx
		opt_quest.select(GameManager.current_quest_index)
		var current_q: Dictionary = GameManager.quests[GameManager.current_quest_index]
		var current_q_id: String = current_q["id"]
		var current_progress := int(GameManager.quest_progress.get(current_q_id, 0))
		close_quest_dialog.dialog_text = "Adventure %s belum selesai (%d%%). Menutupnya akan reset progres dan menjadikan ganjaran run seterusnya 50%%, termasuk peluang drop. Teruskan?" % [
			current_q["title"], current_progress
		]
		close_quest_dialog.popup_centered()
		return
	if not result.get("ok", false):
		_append_quest_log("[color=red]%s[/color]" % result.get("msg", "Gagal memilih Adventure."))
		opt_quest.select(GameManager.current_quest_index)

func _on_abandon_quest_pressed() -> void:
	AudioManager.play_click()
	var current_q: Dictionary = GameManager.quests[GameManager.current_quest_index]
	var current_q_id: String = current_q["id"]
	var current_progress := int(GameManager.quest_progress.get(current_q_id, 0))
	if current_progress <= 0:
		return
	pending_quest_index = -1
	pending_abandon_only = true
	close_quest_dialog.dialog_text = "Tutup Adventure %s pada progres %d%%? Progres akan direset dan ganjaran ulangan seterusnya menjadi 50%%, termasuk peluang drop." % [
		current_q["title"], current_progress
	]
	close_quest_dialog.popup_centered()

func _on_close_quest_confirmed() -> void:
	AudioManager.play_click()
	if pending_abandon_only:
		var result := GameManager.abandon_current_quest()
		pending_abandon_only = false
		if result.get("ok", false):
			_append_quest_log("[color=orange]Adventure %s ditutup; progres direset. Ganjaran ulangan seterusnya ialah 50%%.[/color]" % result["quest_title"])
		else:
			_append_quest_log("[color=red]%s[/color]" % result.get("msg", "Gagal menutup Adventure."))
		return
	if pending_quest_index < 0:
		return
	var closed_q: Dictionary = GameManager.quests[GameManager.current_quest_index]
	var result := GameManager.select_quest(pending_quest_index, true)
	pending_quest_index = -1
	opt_quest.select(GameManager.current_quest_index)
	if result.get("ok", false):
		_append_quest_log("[color=orange]Adventure %s ditutup; progres direset. Ganjaran ulangan seterusnya ialah 50%%.[/color]" % closed_q["title"])
	else:
		_append_quest_log("[color=red]%s[/color]" % result.get("msg", "Gagal menutup Adventure."))

func _on_close_quest_canceled() -> void:
	AudioManager.play_click()
	pending_quest_index = -1
	pending_abandon_only = false
	opt_quest.select(GameManager.current_quest_index)

func _on_proceed_pressed() -> void:
	AudioManager.play_click()
	var res := GameManager.proceed_quest(GameManager.current_quest_index)
	if not res.get("ok", false):
		_append_quest_log("[color=red]%s[/color]" % res.get("msg", ""))
		return

	var ev: String = res.get("event_type", "MARCH")
	var color := "white"
	if ev == "BOSS_BATTLE":
		color = "gold"
	elif ev == "TREASURE_CARD" or ev == "RELIC":
		color = "lime"
	elif ev == "ENEMY_BATTLE":
		color = "orange"

	var line := "[color=%s]%s[/color] (+%d EXP, +%d Gil)" % [
		color, res.get("detail", ""), res.get("exp_gained", 0), res.get("gil_gained", 0)
	]
	_append_quest_log(line)

func _refresh_audio_buttons() -> void:
	btn_mute_music.text = "🔇 Muzik Off" if GameManager.music_muted else "🔊 Muzik On"
	btn_mute_sfx.text = "🔇 SFX Off" if GameManager.sfx_muted else "🔊 SFX On"

func _append_quest_log(bbcode_line: String) -> void:
	quest_log_lines.push_front(bbcode_line)
	if quest_log_lines.size() > 16:
		quest_log_lines.resize(16)
	lbl_quest_log.text = "\n".join(quest_log_lines)
	var scroll := lbl_quest_log.get_parent() as ScrollContainer
	if scroll:
		scroll.scroll_vertical = 0

func _refresh_battle_tab() -> void:
	lbl_battle_record.text = "REKOD ARENA: %d Menang / %d Kalah  |  Segi Tiga Elemen: Earth > Heaven > Hell > Earth (+15%%)" % [
		GameManager.battle_wins, GameManager.battle_losses
	]

	for ch in rival_list_box.get_children():
		ch.queue_free()

	for i in range(GameManager.rivals.size()):
		var r: Dictionary = GameManager.rivals[i]
		var card_box := PanelContainer.new()
		UIThemeHelper.style_accent_panel(card_box, Color(0.0, 0.82, 0.96, 0.60), Color(0.06, 0.08, 0.14, 0.92))

		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		card_box.add_child(v)

		var tic_str := " +1 Tiket" if int(r.get("reward_tickets", 0)) > 0 else ""
		var lbl_title := Label.new()
		lbl_title.text = "[%s] %s" % [r["rank"], r["name"]]
		lbl_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
		lbl_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_title.add_theme_font_size_override("font_size", 13)
		v.add_child(lbl_title)

		var lbl_sub := Label.new()
		lbl_sub.text = "Faksi: %s (%d Kad)  |  Kos: %d BP  |  Hadiah: +%d Gil, +%d EXP%s" % [
			CardData.faction_name(r["faction"]), r["card_ids"].size(),
			r["bp_cost"], r["reward_gil"], r["reward_exp"], tic_str
		]
		lbl_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_sub.add_theme_font_size_override("font_size", 11)
		lbl_sub.modulate = Color(0.82, 0.88, 0.96)
		v.add_child(lbl_sub)

		var duel := GameManager.rival_duel_power(r)
		var lbl_power := Label.new()
		lbl_power.text = "Kuasa Duel: Serang lwn DEF %d  |  Bertahan lwn ATK %d" % [duel["def"], duel["atk"]]
		lbl_power.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_power.add_theme_font_size_override("font_size", 11)
		lbl_power.modulate = Color(0.72, 0.92, 1.0)
		v.add_child(lbl_power)

		var btn_row := HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 8)
		v.add_child(btn_row)

		var btn_atk_duel := Button.new()
		btn_atk_duel.text = "⚔ Serang (ATK)"
		btn_atk_duel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_atk_duel.disabled = GameManager.bp < int(r["bp_cost"])
		btn_atk_duel.pressed.connect(func():
			AudioManager.play_click()
			var out := GameManager.fight_rival(i, true)
			if not out.get("ok", false):
				lbl_battle_report.text = "[color=red]%s[/color]" % out.get("msg", "")
		)
		btn_row.add_child(btn_atk_duel)

		var btn_def_clash := Button.new()
		btn_def_clash.text = "🛡 Bertahan (DEF)"
		btn_def_clash.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_def_clash.disabled = GameManager.bp < int(r["bp_cost"])
		btn_def_clash.pressed.connect(func():
			AudioManager.play_click()
			var out := GameManager.fight_rival(i, false)
			if not out.get("ok", false):
				lbl_battle_report.text = "[color=red]%s[/color]" % out.get("msg", "")
		)
		btn_row.add_child(btn_def_clash)

		rival_list_box.add_child(card_box)

func _refresh_deck_tab() -> void:
	lbl_unalloc_mp.text = "✨ Poin MP Bebas Tersedia: %d" % GameManager.unallocated_mp
	btn_add_atk_mp.disabled = GameManager.unallocated_mp <= 0
	btn_add_def_mp.disabled = GameManager.unallocated_mp <= 0

	lbl_atk_mp_detail.text = "⚔ ATK FORMATION (%d/5 Kad | COST %d/%d MP | TOTAL ATK: %d)" % [
		GameManager.atk_deck.size(),
		GameManager.get_deck_total_cost(true),
		GameManager.atk_mp,
		GameManager.get_deck_total_power(true)
	]
	lbl_def_mp_detail.text = "🛡 DEF FORMATION (%d/5 Kad | COST %d/%d MP | TOTAL DEF: %d)" % [
		GameManager.def_deck.size(),
		GameManager.get_deck_total_cost(false),
		GameManager.def_mp,
		GameManager.get_deck_total_power(false)
	]

	_rebuild_formation_slots(atk_formation_row, GameManager.atk_deck, true)
	_rebuild_formation_slots(def_formation_row, GameManager.def_deck, false)

	for ch in deck_card_grid.get_children():
		ch.queue_free()

	var filtered := CardQueryHelper.filter_and_sort(
		GameManager.inventory,
		deck_filter_faction,
		deck_filter_rarity,
		deck_sort_mode,
		true
	)

	lbl_deck_status.text = "KOLEKSI KAD BATTLE (Menunjukkan %d kad):" % filtered.size()

	for card in filtered:
		var in_atk := GameManager.atk_deck.has(card.uid)
		var in_def := GameManager.def_deck.has(card.uid)
		var badges := ""
		if in_atk:
			badges += "[ATK] "
		if in_def:
			badges += "[DEF] "

		var border_col := Color(0, 0, 0, 0)
		if in_atk and in_def:
			border_col = Color(0.85, 0.55, 1.0)
		elif in_atk:
			border_col = Color(1.0, 0.24, 0.56)
		elif in_def:
			border_col = Color(0.0, 0.90, 1.0)

		var cw := CardWidget.create_card_view(
			card,
			true,
			badges.strip_edges(),
			border_col,
			"-ATK" if in_atk else "+ATK",
			false,
			"-DEF" if in_def else "+DEF",
			false,
			false
		)
		cw.primary_clicked.connect(func(uid: String):
			var r := GameManager.toggle_card_in_deck(uid, true)
			lbl_deck_status.text = r.get("msg", "")
		)
		cw.secondary_clicked.connect(func(uid: String):
			var r := GameManager.toggle_card_in_deck(uid, false)
			lbl_deck_status.text = r.get("msg", "")
		)
		deck_card_grid.add_child(cw)

func _rebuild_formation_slots(container: HBoxContainer, deck_uids: Array[String], is_atk: bool) -> void:
	for ch in container.get_children():
		ch.queue_free()

	for slot_idx in range(5):
		if slot_idx < deck_uids.size():
			var c := GameManager.find_card(deck_uids[slot_idx])
			if c:
				var cw := CardWidget.create_card_view(
					c,
					true,
					"SLOT %d" % (slot_idx + 1),
					Color(1.0, 0.24, 0.56) if is_atk else Color(0.0, 0.90, 1.0),
					"Keluarkan",
					false,
					"",
					false,
					false
				)
				cw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				cw.custom_minimum_size = Vector2(165, 228)
				cw.primary_clicked.connect(func(uid: String):
					var r := GameManager.toggle_card_in_deck(uid, is_atk)
					lbl_deck_status.text = r.get("msg", "")
				)
				container.add_child(cw)
				continue

		var empty_slot := PanelContainer.new()
		empty_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_slot.custom_minimum_size = Vector2(165, 228)
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.06, 0.08, 0.13, 0.65)
		st.border_width_left = 2
		st.border_width_top = 1
		st.border_width_right = 1
		st.border_width_bottom = 2
		st.border_color = Color(0.0, 0.80, 0.95, 0.45)
		st.corner_radius_top_left = 9
		st.corner_radius_bottom_right = 9
		empty_slot.add_theme_stylebox_override("panel", st)

		var lbl_empty := Label.new()
		lbl_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_empty.text = "[ SLOT %d KOSONG ]" % (slot_idx + 1)
		lbl_empty.modulate = Color(0.6, 0.68, 0.78)
		empty_slot.add_child(lbl_empty)
		container.add_child(empty_slot)

func _switch_fusion_mode(m: FusionMode) -> void:
	fusion_mode = m
	selected_material_uids.clear()
	btn_mode_enhance.disabled = (m == FusionMode.ENHANCE)
	btn_mode_evolve.disabled = (m == FusionMode.EVOLVE)
	_refresh_fusion_tab()

func _refresh_fusion_tab() -> void:
	if selected_base_uid != "":
		var selected_base := GameManager.find_card(selected_base_uid)
		if selected_base == null or (fusion_mode == FusionMode.EVOLVE and selected_base.locked):
			selected_base_uid = ""
	var valid_mats: Array[String] = []
	for uid in selected_material_uids:
		if uid != selected_base_uid and GameManager.find_card(uid) != null:
			valid_mats.append(uid)
	selected_material_uids = valid_mats

	for ch in fusion_stage_row.get_children():
		ch.queue_free()

	var base := GameManager.find_card(selected_base_uid)
	if not base:
		fusion_stage_row.add_child(_make_placeholder_pedestal("1. PILIH BASE CARD\n(Klik 'Base' pada kad di bawah)"))
		fusion_stage_row.add_child(_make_placeholder_pedestal("2. PREVIEW HASIL FUSION"))
		lbl_preview.text = "Pilih kad dari koleksi di bawah untuk mula Enhance atau Evolve."
		btn_execute_fusion.disabled = true
	else:
		var base_view := CardWidget.create_card_view(base, true, "BASE CARD", Color(0.0, 0.90, 1.0))
		base_view.custom_minimum_size = Vector2(205, 244)
		fusion_stage_row.add_child(base_view)

		var tpl := base.get_template()
		if not tpl:
			fusion_stage_row.add_child(_make_placeholder_pedestal("TEMPLAT KAD TIDAK DIJUMPAI"))
			lbl_preview.text = "[color=red]Templat kad tidak dijumpai: %s[/color]" % base.card_id
			btn_execute_fusion.disabled = true
		elif fusion_mode == FusionMode.ENHANCE:
			btn_execute_fusion.text = "✨ ENHANCE (%d Bahan)" % selected_material_uids.size()
			var mats: Array[CardInstance] = []
			for uid in selected_material_uids:
				var c := GameManager.find_card(uid)
				if c:
					mats.append(c)
			var prev := CardFusionController.preview_enhance(base, mats)
			if not prev.get("valid", false):
				fusion_stage_row.add_child(_make_placeholder_pedestal("PILIH BAHAN ENHANCE\n(Klik 'Bahan' pada kad lain)"))
				lbl_preview.text = "[color=yellow]%s[/color]" % prev.get("reason", "")
				btn_execute_fusion.disabled = true
			else:
				var sim_inst := CardInstance.new(
					"preview", base.card_id, prev["new_level"], prev["new_exp"],
					base.skill_level, base.locked, base.bonus_atk, base.bonus_def
				)
				var res_view := CardWidget.create_card_view(sim_inst, true, "HASIL ENHANCE", Color(0.25, 1.0, 0.55))
				res_view.custom_minimum_size = Vector2(205, 244)
				fusion_stage_row.add_child(res_view)
				lbl_preview.text = "[b]PREVIEW ENHANCE:[/b]\nLv.%d -> [color=lime]Lv.%d[/color] (+%d EXP)\nATK %d -> [color=lime]%d[/color]  |  DEF %d -> [color=lime]%d[/color]\nKos Gil: [color=gold]%d Gil[/color]" % [
					prev["old_level"], prev["new_level"], prev["total_exp"],
					prev["old_atk"], prev["new_atk"], prev["old_def"], prev["new_def"], prev["gil_cost"]
				]
				btn_execute_fusion.disabled = false
		else:
			btn_execute_fusion.text = "🔥 EVOLVE CARD"
			if selected_material_uids.is_empty():
				fusion_stage_row.add_child(_make_placeholder_pedestal("PILIH 1 KAD KEMBAR\n(%s)" % tpl.card_name))
				lbl_preview.text = "Pilih [b]1 kad kembar (%s)[/b] untuk Evolve." % tpl.card_name
				btn_execute_fusion.disabled = true
			else:
				var partner := GameManager.find_card(selected_material_uids[0])
				var prev := CardFusionController.preview_evolve(base, partner)
				if not prev.get("valid", false):
					fusion_stage_row.add_child(_make_placeholder_pedestal("TIDAK SAH UNTUK EVOLVE"))
					lbl_preview.text = "[color=yellow]%s[/color]" % prev.get("reason", "")
					btn_execute_fusion.disabled = true
				else:
					var nt: CardData = prev["next_template"]
					var evo_inst := CardInstance.new(
						"preview_evo", nt.card_id, 1, 0, 1, false,
						int(prev["inherit_bonus_atk"]), int(prev["inherit_bonus_def"])
					)
					var evo_view := CardWidget.create_card_view(evo_inst, true, "EVOLVED FORM!", Color(1.0, 0.84, 0.20))
					evo_view.custom_minimum_size = Vector2(205, 244)
					fusion_stage_row.add_child(evo_view)
					lbl_preview.text = "[b]PREVIEW EVOLVE:[/b]\nHasil: [color=cyan][%s] %s[/color]\nATK Baharu: [color=lime]%d[/color]  |  DEF Baharu: [color=lime]%d[/color]  |  COST: %d\nKos Gil: [color=gold]%d Gil[/color]" % [
						CardData.rarity_name(nt.rarity), nt.card_name, prev["result_atk"], prev["result_def"], nt.cost, prev["gil_cost"]
					]
					btn_execute_fusion.disabled = false

	for ch in fusion_card_grid.get_children():
		ch.queue_free()

	var filtered := CardQueryHelper.filter_and_sort(
		GameManager.inventory,
		fusion_filter_faction,
		fusion_filter_rarity,
		fusion_sort_mode,
		false
	)

	for card in filtered:
		var tpl := card.get_template()
		if not tpl:
			continue
		var is_base := (card.uid == selected_base_uid)
		var is_mat := selected_material_uids.has(card.uid)
		var in_deck := GameManager.is_in_any_deck(card.uid)

		var badge := ""
		var border := Color(0, 0, 0, 0)
		if is_base:
			badge = "BASE"
			border = Color(0.0, 0.90, 1.0)
		elif is_mat:
			badge = "BAHAN" if fusion_mode == FusionMode.ENHANCE else "PARTNER"
			border = Color(0.25, 1.0, 0.55)
		if in_deck:
			badge = (badge + " [DECK]").strip_edges()

		var cw := CardWidget.create_card_view(
			card,
			true,
			badge,
			border,
			"Base",
			is_base or tpl.is_material or (fusion_mode == FusionMode.EVOLVE and card.locked),
			"Batal" if is_mat else ("Bahan" if fusion_mode == FusionMode.ENHANCE else "Partner"),
			is_base or card.locked or in_deck,
			true
		)
		cw.primary_clicked.connect(func(uid: String):
			selected_base_uid = uid
			selected_material_uids.erase(uid)
			_refresh_fusion_tab()
		)
		cw.secondary_clicked.connect(func(uid: String):
			if selected_material_uids.has(uid):
				selected_material_uids.erase(uid)
			else:
				if fusion_mode == FusionMode.EVOLVE:
					selected_material_uids.clear()
				selected_material_uids.append(uid)
			_refresh_fusion_tab()
		)
		cw.lock_clicked.connect(func(uid: String): GameManager.toggle_lock(uid))
		fusion_card_grid.add_child(cw)

func _make_placeholder_pedestal(msg: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(205, 244)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.08, 0.13, 0.72)
	st.border_width_left = 2
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 2
	st.border_color = Color(0.0, 0.80, 0.95, 0.45)
	st.corner_radius_top_left = 9
	st.corner_radius_bottom_right = 9
	p.add_theme_stylebox_override("panel", st)
	var lbl := Label.new()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	lbl.text = msg
	lbl.modulate = Color(0.68, 0.76, 0.86)
	p.add_child(lbl)
	return p

func _on_execute_fusion() -> void:
	AudioManager.play_summon()
	if fusion_mode == FusionMode.ENHANCE:
		var res := GameManager.execute_enhance(selected_base_uid, selected_material_uids)
		lbl_fusion_status.text = res.get("msg", "")
		if res.get("ok", false):
			selected_material_uids.clear()
	else:
		if selected_material_uids.is_empty():
			return
		var res := GameManager.execute_evolve(selected_base_uid, selected_material_uids[0])
		lbl_fusion_status.text = res.get("msg", "")
		if res.get("ok", false):
			selected_base_uid = res.get("evolved_uid", "")
			selected_material_uids.clear()
	_refresh_fusion_tab()

func _refresh_gacha_tab() -> void:
	lbl_summon_currency.text = "BAKI SUMMON:  Friendship Points: %d FP   |   Rare Summon Tickets: %d Tiket   |   Gil: %d" % [
		GameManager.friend_pts, GameManager.rare_tickets, GameManager.gil
	]
	%BtnNormal1.disabled = GameManager.friend_pts < 200
	%BtnNormal5.disabled = GameManager.friend_pts < 1000
	%BtnTicket1.disabled = GameManager.rare_tickets < 1
	%BtnTicket5.disabled = GameManager.rare_tickets < 5
	%BtnGil1.disabled = GameManager.gil < 2500
	%BtnGil5.disabled = GameManager.gil < 12500

func _do_gacha(banner: String, count: int) -> void:
	AudioManager.play_summon()
	var res := GameManager.perform_gacha(banner, count)
	if not res.get("ok", false):
		lbl_summon_status.text = res.get("msg", "")
		return

	lbl_summon_status.text = res.get("msg", "")
	for ch in summon_pull_grid.get_children():
		ch.queue_free()

	var pulled_ids: Array = res.get("pulled_ids", [])
	for cid in pulled_ids:
		var temp_inst := CardInstance.new("summon_show", str(cid), 1, 0, 1, false)
		var cw := CardWidget.create_card_view(temp_inst, false, "NEW SUMMON!")
		summon_pull_grid.add_child(cw)

func _refresh_gift_and_archive_tab() -> void:
	lbl_gift_header.text = "🎁 GIFT BOX (%d Hadiah Menunggu Tuntutan):" % GameManager.gift_box.size()
	%BtnClaimAll.disabled = GameManager.gift_box.is_empty()

	for ch in gift_list_box.get_children():
		ch.queue_free()

	if GameManager.gift_box.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "Tiada hadiah baharu dalam Gift Box."
		gift_list_box.add_child(empty_lbl)
	else:
		for g in GameManager.gift_box:
			var row := HBoxContainer.new()
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

			var desc := ""
			var gtype: String = str(g.get("type", ""))
			var val = g.get("value", "")
			if gtype == "CARD":
				var tpl := GameManager.get_card_template(str(val))
				desc = "Kad: [%s] %s" % [CardData.rarity_name(tpl.rarity), tpl.card_name] if tpl else str(val)
			elif gtype == "GIL":
				desc = "+%d Gil" % int(val)
			elif gtype == "TICKET":
				desc = "+%d Rare Summon Ticket" % int(val)
			elif gtype == "FRIEND_PTS":
				desc = "+%d Friendship Points" % int(val)

			var lbl := Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.text = "• %s  —  (Sumber: %s)" % [desc, g.get("source", "System")]
			row.add_child(lbl)

			var gid: String = str(g.get("id", ""))
			var btn_claim := Button.new()
			btn_claim.text = "Receive"
			btn_claim.pressed.connect(func():
				AudioManager.play_click()
				var r := GameManager.claim_gift(gid)
				lbl_gift_header.text = r.get("msg", "")
			)
			row.add_child(btn_claim)

			gift_list_box.add_child(row)

	_refresh_archive_grid()

func _refresh_archive_grid() -> void:
	var total_cards := GameManager.templates.size()
	var disc_count := GameManager.archive_discovered.size()
	var max_lv_count := GameManager.archive_max_lv.size()
	lbl_archive_summary.text = "📖 CARD ARCHIVE (ALBUM): %d / %d Ditemui  |  %d Kad LvMAX" % [
		disc_count, total_cards, max_lv_count
	]

	for ch in archive_card_grid.get_children():
		ch.queue_free()

	var sorted_ids := GameManager.templates.keys()
	sorted_ids.sort()
	for cid in sorted_ids:
		var tpl: CardData = GameManager.templates[cid]
		if archive_filter_faction != -1 and tpl.faction != archive_filter_faction:
			continue

		var discovered := GameManager.archive_discovered.has(cid)
		var maxed := GameManager.archive_max_lv.has(cid)

		if discovered:
			var disp_lv := tpl.max_level if maxed else 1
			var badge := "LvMAX MASTERED!" if maxed else "DISCOVERED"
			var border := Color(1.0, 0.84, 0.22) if maxed else Color(0, 0, 0, 0)
			var inst := CardInstance.new("arch", cid, disp_lv, 0, 1, false)
			var cw := CardWidget.create_card_view(inst, true, badge, border)
			archive_card_grid.add_child(cw)
		else:
			var mystery := PanelContainer.new()
			mystery.custom_minimum_size = Vector2(188, 256)
			var st := StyleBoxFlat.new()
			st.bg_color = Color(0.06, 0.08, 0.13, 0.85)
			st.border_width_left = 2
			st.border_width_top = 1
			st.border_width_right = 1
			st.border_width_bottom = 2
			st.border_color = Color(0.24, 0.30, 0.40)
			st.corner_radius_top_left = 9
			st.corner_radius_bottom_right = 9
			mystery.add_theme_stylebox_override("panel", st)

			var lbl := Label.new()
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl.text = "[%s] ???\n(%s)\nBelum Ditemui" % [CardData.rarity_name(tpl.rarity), CardData.faction_name(tpl.faction)]
			lbl.modulate = Color(0.45, 0.50, 0.58)
			mystery.add_child(lbl)
			archive_card_grid.add_child(mystery)
