extends Node
# Harness simulasi imbangan Quest.
#
# Menjalankan ribuan pertempuran berbenih bagi setiap stage Quest (pertempuran
# biasa + boss) menggunakan dua profil deck:
#   tipikal = kad pada level kandungan (enemy_card_level), 60% MP bebas ke ATK
#   optimum = kad pada level maksimum, semua MP bebas ke ATK
#
# Deck dipilih secara optimum untuk kuasa + sinergi + nilai kemahiran dalam had
# 5 kad dan had MP, jadi keputusan "mustahil" bermaksud mustahil walaupun pemain
# memilih deck terbaik yang mampu dimiliki. Tiada data imbangan diubah.
#
# Guna: godot --headless --path . res://tools/balance_sim.tscn -- --runs=1000
# Keluar: laporan teks di stdout + exit code 0.

const RUNS_DEFAULT := 1000
const MAX_DECK := 5
const BASE_SEED := 20261201
const MP_ATK_SHARE_TYPICAL := 0.6
const MAX_CAP_PROBE := 150
# Profil deck yang disimulasikan. SUBOPTIMUM = kad realistik yang sama seperti
# tipikal, tetapi deck dipilih daripada beberapa calon tamak (satu per faksi)
# mengikut padanan faksi - mewakili pemain yang membaca faksi tetapi bukan
# pengoptimum penuh.
const PROFILES := ["tipikal", "suboptimum", "optimum"]

# Laluan ekonomi MP yang sedang diuji. Lalai = nilai sebenar dalam GameManager
# (+6 MP bebas setiap level, +2 MP clear pertama). Boleh di override melalui
# --mp-level=N dan --mp-clear=N untuk kajian kalibrasi tanpa ubah kod permainan.
const PROBE_RUNS := 200

var templates: Dictionary = {}
var mp_per_level := 6
var mp_first_clear := 2
# Nilai DEF gantian untuk kajian kalibrasi:
# --boss-def=q_1_2:7600,q_2_1:15000  |  --enemy-def=q_4_2:52000
# Tiada override ATK: Adventure sentiasa menyerang, dan BattleEngine mengira
# base_enemy_power daripada enemy_def dalam mod itu, jadi ATK musuh tidak
# mengubah win rate quest (disahkan 0 kesan pada 2-2/3-1/4-2/4-3).
var boss_def_override: Dictionary = {}
var enemy_def_override: Dictionary = {}
# --verbose: cetak setiap kad dalam kolam (ATK/kos/faksi) untuk siasatan sebab
# sesebuah deck dipilih. Tiada kesan pada keputusan simulasi.
var verbose := false
# Deck TIPIKAL/OPTIMUM mengejar kelebihan faksi (x1.15) lawan musuh, seperti
# pemain yang membaca baris faksi pada skrin quest. DEF 1-2/1-3 dikalibrasi untuk
# model ini. --faction-blind mematikan pencarian faksi (had bawah pembanding).
var faction_aware := true
# --quests=q_1_1,q_1_3 : hadkan larian kepada stage tertentu (kalibrasi pantas).
# Ringkasan MP hanya dicetak apabila tiada penapis.
var quest_filter: Array[String] = []
# --check: mod semakan baseline TIPIKAL (lihat TIPIKAL_BASELINE).
var check_mode := false
# --print-baseline: cetak blok TIPIKAL_BASELINE siap tampal daripada larian ini.
var print_baseline := false
# --defense: laporan tambahan pertempuran DEF (pemain bertahan). Belum digerbang.
var defense_mode := false
# --arena: laporan duel Arena (serang + bertahan) lwn semua rival. Belum digerbang.
var arena_mode := false
# --def-share: bahagian MP bebas yang diperuntukkan kepada deck DEF dalam laporan
# pertahanan. Lalai 0.4 = baki selepas 60% ke ATK; 1.0 = pemain khusus pertahanan.
var def_share := 1.0 - MP_ATK_SHARE_TYPICAL
var _check_failed := false
# Deck SUBOPTIMUM: calon = isian tamak ATK/MP bebas faksi + satu deck berat
# faksi per faksi; dipilih mengikut skor ATK + sinergi + EV kemahiran separa,
# didarab pendarab faksi lawan musuh. Tiada carian DP seperti TIPIKAL.
const SUBOPT_LABEL := "SUBOPT-FAKSI"
# Kredit EV kemahiran dalam pemilihan deck SUBOPTIMUM: ramalan penuh terlalu murah
# hati pada kad peringkat rendah berbanding keputusan enjin, jadi separuh sahaja.
const SKILL_EV_WEIGHT := 0.5
# --check: bandingkan 24 win rate TIPIKAL (12 stage x biasa/boss) dengan baseline
# di bawah. Nilai dikalibrasi pada RUNS_DEFAULT larian dengan BASE_SEED; toleransi
# CHECK_TOLERANCE mata peratus. Mod ini menuntut liputan penuh: stage yang dilangkau
# oleh --quests juga mengakibatkan kegagalan, kerana larian separa tidak boleh
# membuktikan tiada regresi. Sebarang sisihan atau angka tertinggal -> exit code 1.
const CHECK_TOLERANCE := 0.5
# Jalur kesukaran yang mesti dipatuhi walaupun baseline dijana semula. Kad biasa
# untuk pemain tipikal 80-90%, bos 55-75%: di luar jalur -> exit code 1, jadi
# penyelarasan DEF yang terlalu memudahkan atau menyusahkan stage tetap gagal.
const BAND_ENEMY_MIN := 80.0
const BAND_ENEMY_MAX := 90.0
const BAND_BOSS_MIN := 55.0
const BAND_BOSS_MAX := 75.0
# Jalur untuk deck SUBOPTIMUM (pemain yang membaca faksi tetapi bukan
# pengoptimum penuh): cukup sukar untuk tidak remeh, cukup mampu untuk adil.
const BAND_SUBOPT_MIN := 50.0
const BAND_SUBOPT_MAX := 95.0
# Arena: dua laluan duel yang berbeza. Serang (ATK deck lwn DEF rival) mesti
# mencabar; bertahan (DEF deck lwn ATK rival) lebih longgar kerana DEF memang
# lebih lemah daripada ATK.
const BAND_ARENA_SERANG_MIN := 50.0
const BAND_ARENA_SERANG_MAX := 95.0
const BAND_ARENA_DEF_MIN := 25.0
const BAND_ARENA_DEF_MAX := 95.0
# Jarak dari tepi jalur yang dianggap berisiko: angka dalam margin ini ditandakan
# HAMPIR sebagai amaran (tidak menggagalkan gate), kerana retune kecil boleh
# menolaknya keluar jalur.
const BAND_MARGIN := 2.0
const TIPIKAL_BASELINE := {
	"q_1_1": {"enemy": 87.3, "boss": 71.2},
	"q_1_2": {"enemy": 86.8, "boss": 73.6},
	"q_1_3": {"enemy": 86.6, "boss": 57.2},
	"q_2_1": {"enemy": 85.8, "boss": 63.3},
	"q_2_2": {"enemy": 88.3, "boss": 71.5},
	"q_2_3": {"enemy": 83.2, "boss": 58.2},
	"q_3_1": {"enemy": 83.7, "boss": 55.7},
	"q_3_2": {"enemy": 89.0, "boss": 74.7},
	"q_3_3": {"enemy": 84.9, "boss": 55.4},
	"q_4_1": {"enemy": 83.4, "boss": 66.5},
	"q_4_2": {"enemy": 87.5, "boss": 60.5},
	"q_4_3": {"enemy": 82.5, "boss": 71.7},
}
var _battle_count := 0

func _ready() -> void:
	var runs := RUNS_DEFAULT
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--runs="):
			runs = maxi(1, int(arg.substr("--runs=".length())))
		elif arg.begins_with("--mp-level="):
			mp_per_level = maxi(0, int(arg.substr("--mp-level=".length())))
		elif arg.begins_with("--mp-clear="):
			mp_first_clear = maxi(0, int(arg.substr("--mp-clear=".length())))
		elif arg.begins_with("--boss-def="):
			_parse_override(arg.substr("--boss-def=".length()), boss_def_override)
		elif arg.begins_with("--enemy-def="):
			_parse_override(arg.substr("--enemy-def=".length()), enemy_def_override)

		elif arg == "--verbose":
			verbose = true
		elif arg == "--faction-blind":
			faction_aware = false
		elif arg.begins_with("--quests="):
			for qid in arg.substr("--quests=".length()).split(",", false):
				quest_filter.append(qid)
		elif arg == "--check":
			check_mode = true
		elif arg == "--print-baseline":
			print_baseline = true
		elif arg == "--defense":
			defense_mode = true
		elif arg == "--arena":
			arena_mode = true
		elif arg.begins_with("--def-share="):
			def_share = clampf(float(arg.substr("--def-share=".length())), 0.0, 1.0)

	templates = CardDatabase.build_templates()
	var quests := QuestDatabase.get_quests()
	var started := Time.get_ticks_msec()

	print("=== DEADLY WARS - SIMULASI IMBANGAN QUEST ===")
	print("Larian per senario: %d | Seed asas: %d | Pemain sentiasa menyerang (ATK Deck)" % [runs, BASE_SEED])
	print("Ekonomi MP: +%d MP bebas/level, +%d MP clear pertama setiap stage" % [mp_per_level, mp_first_clear])
	print("Profil TIPIKAL : kad yang boleh dihasilkan setakat stage ini, level kandungan, MP ATK = 20 + 60% MP bebas")
	print("Profil SUBOPTIMUM: kolam kad tipikal, calon tamak ATK/MP + satu deck per faksi dipilih ikut padanan faksi")
	print("Profil OPTIMUM : kad level maksimum, MP ATK = 20 + 100% MP bebas")
	print("Deck: maksimum 5 kad, kos MP mesti muat; cara pemilihan berbeza mengikut profil di atas.")
	print("Faksi: %s" % ("deck mengejar kelebihan faksi (lalai; padan dengan UI)" if faction_aware else "deck tidak mengejar faksi (--faction-blind; had bawah)"))
	if check_mode:
		print("--check: 24 angka TIPIKAL lwn baseline (+/-%.1f mata) + jalur SUBOPT %.0f-%.0f%%; sisihan -> exit code 1" % [
			CHECK_TOLERANCE, BAND_SUBOPT_MIN, BAND_SUBOPT_MAX
		])
	print("")

	var exp_total := 0
	var rows: Array[Dictionary] = []
	var selected: Array[Dictionary] = []
	for idx in range(quests.size()):
		var q: Dictionary = quests[idx]
		if not quest_filter.is_empty() and not quest_filter.has(str(q["id"])):
			exp_total += int(q["exp_gain"])
			continue
		selected.append(q)
		var level := _player_level_after_exp(exp_total)
		var free_mp := 3 + mp_per_level * (level - 1) + mp_first_clear * idx
		var typical_cap := 20 + int(round(free_mp * MP_ATK_SHARE_TYPICAL))
		var caps := {
			"tipikal": typical_cap,
			"suboptimum": typical_cap,
			"optimum": 20 + free_mp,
		}
		print("--- %s  [%s]  Lv.%d pemain | MP bebas %d ---" % [
			q["title"], q["id"], level, free_mp
		])

		for profile in PROFILES:
			var pool := _make_pool(profile, idx, int(q.get("enemy_card_level", 1)), quests)
			var cap: int = caps[profile]
			var deck := _pick_deck_subopt(pool, cap, int(q["enemy_faction"]) if faction_aware else -1) if profile == "suboptimum" else _pick_deck(pool, cap, int(q["enemy_faction"]))
			var deck_power := _deck_power(deck)
			_print_pool(pool, deck, cap)
			_print_deck_faction(deck, int(q["enemy_faction"]))
			var profile_label: String = SUBOPT_LABEL if profile == "suboptimum" else profile.to_upper()
			print("  %-13s %2d kad tersedia | deck %d kad / %2d MP | ATK %d | %s" % [
				profile_label, pool.size(), deck.size(), _deck_cost(deck), deck_power, _deck_names(deck)
			])
			for event_key in ["enemy", "boss"]:
				var scenario := "%s|%s|%s" % [q["id"], event_key, profile]
				var res := _run_scenario(q, event_key, deck, runs, scenario)
				rows.append({
					"quest": q["id"],
					"title": q["title"],
					"event": event_key,
					"profile": profile,
					"level": level,
					"cap": cap,
					"deck_size": deck.size(),
					"deck_cost": _deck_cost(deck),
					"deck_power": deck_power,
					"enemy_power": res["enemy_power"],
					"win_rate": res["win_rate"],
					"ratio": res["ratio"],
					"verdict": _verdict(res["win_rate"]),
				})
				print("    %-5s %7d vs %7d kuasa | menang %5.1f%% | nisbah %.2f | %s" % [
					event_key.to_upper(), res["player_power"], res["enemy_power"],
					res["win_rate"] * 100.0, res["ratio"], _verdict(res["win_rate"])
				])
		if defense_mode:
			var def_mp := int(round(free_mp * def_share))
			var def_cap := 20 + def_mp
			var def_pool := _make_pool("tipikal", idx, int(q.get("enemy_card_level", 1)), quests)
			var def_deck := _pick_deck_def(def_pool, def_cap, int(q["enemy_faction"]))
			print("  %-13s %2d kad | deck %d kad / %2d MP | DEF %d | %s" % [
				"DEFENSI", def_pool.size(), def_deck.size(), _deck_cost(def_deck),
				_deck_def_power(def_deck), _deck_names(def_deck)
			])
			for event_key in ["enemy", "boss"]:
				var def_res := _run_scenario(q, event_key, def_deck, runs, "%s|%s|defense" % [q["id"], event_key], false)
				print("    DEF %-5s %7d DEF vs %7d ATK | menang %5.1f%% | %s" % [
					event_key.to_upper(), def_res["player_power"], def_res["enemy_power"],
					def_res["win_rate"] * 100.0, _verdict(def_res["win_rate"])
				])

		exp_total += int(q["exp_gain"])
		print("")

	var arena_ok := true
	if (arena_mode or check_mode) and quest_filter.is_empty():
		arena_ok = _report_arena(quests, runs)

	_print_summary(selected, rows)
	var mp_shortfalls := 0
	if quest_filter.is_empty():
		mp_shortfalls = _print_mp_requirement(quests)
	var deterministic := _print_determinism_check(selected, runs)
	if check_mode:
		var reasons: Array[String] = []
		var baseline_ok := _check_baseline(rows, runs)
		if mp_shortfalls > 0:
			reasons.append("jurang MP: %d stage" % mp_shortfalls)
		if not deterministic:
			reasons.append("determinisme gagal")
		if not arena_ok:
			reasons.append("Arena di luar jalur")
		_check_failed = (not baseline_ok) or not reasons.is_empty()
		print("  Keputusan --check: %s%s" % [
			"GAGAL" if _check_failed else "LULUS",
			"" if reasons.is_empty() else " (%s)" % ", ".join(reasons)
		])
	if print_baseline:
		_print_baseline_block(rows, runs)

	var elapsed := Time.get_ticks_msec() - started
	print("")
	print("Selesai: %d pertempuran, %d ms." % [_battle_count, elapsed])
	get_tree().quit(1 if _check_failed else 0)

func _parse_override(spec: String, out: Dictionary) -> void:
	for pair in spec.split(",", false):
		var kv := pair.split(":", false)
		if kv.size() == 2:
			out[kv[0]] = int(kv[1])

# ---------------------------------------------------------------- progression

func _player_level_after_exp(total_exp: int) -> int:
	# Sama seperti GameManager.get_exp_to_next_player_level(): 40 + (lv-1)*25.
	var lv := 1
	var exp := total_exp
	while exp >= 40 + (lv - 1) * 25:
		exp -= 40 + (lv - 1) * 25
		lv += 1
	return lv

func _level_for_cap(cap: int) -> int:
	# atk_mp = 20 + 3 + 6*(lv-1) apabila semua MP bebas (tanpa bonus stage)
	# diberi kepada ATK.
	var free_mp := maxi(0, cap - 20)
	if free_mp <= 3:
		return 1
	return 1 + int(ceil(float(free_mp - 3) / float(maxi(1, mp_per_level))))

# --------------------------------------------------------------------- deck

func _make_pool(profile: String, stage_idx: int, stage_level: int, quests: Array[Dictionary]) -> Array[CardInstance]:
	# TIPIKAL: hanya kad yang realistik boleh diperoleh setakat stage ini (drop
	# pool stage 1..kini, kad permulaan, gacha biasa) + rantai evolusi yang setara
	# dengan bab semasa. OPTIMUM: semua kad tidak material pada level maksimum.
	# TIPIKAL dan SUBOPTIMUM guna kolam kad yang sama (realistik); hanya cara
	# deck dipilih berbeza. OPTIMUM guna semua kad pada level maksimum.
	var allowed := {}
	if profile != "optimum":
		allowed = _tipikal_ids(stage_idx, quests)
	var out: Array[CardInstance] = []
	for card_id in templates.keys():
		var t: CardData = templates[card_id]
		if t.is_material:
			continue
		if profile != "optimum" and not allowed.has(str(card_id)):
			continue
		var lv := t.max_level if profile == "optimum" else clampi(stage_level, 1, t.max_level)
		out.append(CardInstance.new("sim_" + str(card_id), str(card_id), lv, 0, 1, false))
	return out

func _tipikal_ids(stage_idx: int, quests: Array[Dictionary]) -> Dictionary:
	var allowed := {}
	for cid in ["arth_1", "jackal_1", "seraph_1", "goblin_1", "imp_1", "cherub_1"]:
		if templates.has(cid):
			allowed[cid] = true
	for i in range(stage_idx + 1):
		for cid in quests[i].get("drop_pool", []):
			if templates.has(str(cid)):
				allowed[str(cid)] = true
	# Had tahap evolusi: bab 1 -> 2, bab 2 -> 3, bab 3+ -> 4.
	var max_evo := mini(4, 1 + int(stage_idx / 3))
	var changed := true
	while changed:
		changed = false
		for cid in allowed.keys():
			var t: CardData = templates[cid]
			var next_id: String = t.evolves_to_id
			if next_id == "" or allowed.has(next_id) or not templates.has(next_id):
				continue
			var nt: CardData = templates[next_id]
			if nt.evolution_stage > max_evo:
				continue
			allowed[next_id] = true
			changed = true
	return allowed

func _dbg(msg: String) -> void:
	if verbose:
		print(msg)

func _print_deck_faction(deck: Array[CardInstance], enemy_faction: int) -> void:
	if not verbose:
		return
	var dom := BattleEngine.get_dominant_faction(deck)
	print("      faksi dominan deck %d vs musuh %d -> pendarab %.2f" % [
		int(dom), enemy_faction, BattleEngine.get_faction_multiplier(dom, enemy_faction)
	])

func _print_pool(pool: Array[CardInstance], deck: Array[CardInstance], cap: int) -> void:
	# Diagnostik (--verbose): kolam kad dan pilihan deck semasa, disusun ikut ATK menurun.
	if not verbose:
		return
	var sorted := pool.duplicate()
	sorted.sort_custom(func(a: CardInstance, b: CardInstance) -> bool:
		return a.get_current_atk() > b.get_current_atk()
	)
	var picked := {}
	for c in deck:
		picked[c.uid] = true
	print("      kolam (had %d MP, maks %d kad):" % [cap, MAX_DECK])
	for c in sorted:
		var t: CardData = c.get_template()
		print("        %s ATK %5d | kos %2d | faksi %d | %s" % [
			"*" if picked.has(c.uid) else " ", c.get_current_atk(), t.cost, int(t.faction), t.card_name
		])

func _fill_deck(ordered: Array[CardInstance], cap: int) -> Array[CardInstance]:
	# Isi deck secara tamak ikut susunan diberi, selagi muat had MP dan 5 kad.
	var deck: Array[CardInstance] = []
	var spent := 0
	for c in ordered:
		if deck.size() >= MAX_DECK:
			break
		var cost: int = c.get_template().cost
		if spent + cost <= cap:
			deck.append(c)
			spent += cost
	return deck

func _faction_heavy_deck(pool: Array[CardInstance], cap: int, faction: int) -> Array[CardInstance]:
	# Kad faksi sasaran didahulukan supaya faksi itu dominan, kemudian kad lain;
	# dalam setiap kumpulan ATK tertinggi didahulukan.
	var ordered := pool.duplicate()
	ordered.sort_custom(func(a: CardInstance, b: CardInstance) -> bool:
		var a_own := int(a.get_template().faction) == faction
		var b_own := int(b.get_template().faction) == faction
		if a_own != b_own:
			return a_own
		return a.get_current_atk() > b.get_current_atk()
	)
	return _fill_deck(ordered, cap)

func _pick_deck_subopt(pool: Array[CardInstance], cap: int, enemy_faction: int) -> Array[CardInstance]:
	# Pemain yang membaca padanan faksi tetapi tidak melakukan carian DP: satu
	# isian tamak ATK/MP bebas faksi + satu deck berat faksi per faksi, kemudian
	# dipilih mengikut _subopt_score. enemy_faction < 0 (--faction-blind) mematikan
	# bahagian faksi: had bawah.
	var candidates: Array = [_atk_greedy(pool, cap)]
	if enemy_faction >= 0:
		for faction in [CardData.Faction.EARTH, CardData.Faction.HEAVEN, CardData.Faction.HELL]:
			candidates.append(_faction_heavy_deck(pool, cap, int(faction)))
	var best: Array[CardInstance] = []
	var best_score := -1.0
	for deck in candidates:
		var score := _subopt_score(deck, enemy_faction)
		_dbg("      calon skor %6.0f | ATK %5d | %s" % [score, _deck_power(deck), _deck_names(deck)])
		if score > best_score + 0.001:
			best_score = score
			best = deck
	return best

func _atk_greedy(pool: Array[CardInstance], cap: int) -> Array[CardInstance]:
	# Isian tamak ikut ATK per MP (tanpa menilai faksi atau kemahiran).
	var ordered := pool.duplicate()
	ordered.sort_custom(func(a: CardInstance, b: CardInstance) -> bool:
		var ratio_a := float(a.get_current_atk()) / float(maxi(1, a.get_template().cost))
		var ratio_b := float(b.get_current_atk()) / float(maxi(1, b.get_template().cost))
		if not is_equal_approx(ratio_a, ratio_b):
			return ratio_a > ratio_b
		return a.get_current_atk() > b.get_current_atk()
	)
	return _fill_deck(ordered, cap)

func _subopt_score(deck: Array[CardInstance], enemy_faction: int) -> float:
	# Skor deck SUBOPTIMUM: ATK + sinergi 3/5 kad + EV kemahiran separa (ramalan
	# penuh terlalu murah hati pada kad peringkat rendah), didarab pendarab faksi
	# sebenar lawan musuh stage ini.
	if deck.is_empty():
		return -1.0
	var counts := {0: 0, 1: 0, 2: 0}
	for c in deck:
		var f: int = int(c.get_template().faction)
		if counts.has(f):
			counts[f] += 1
	var dom := 0
	var max_c := -1
	for f in counts.keys():
		if int(counts[f]) > max_c:
			max_c = int(counts[f])
			dom = int(f)
	var synergy := 0.0
	if max_c >= 5:
		synergy = 0.20
	elif max_c >= 3:
		synergy = 0.10
	var base := float(_deck_power(deck)) * (1.0 + synergy)
	var skill_ev := 0.0
	for c in deck:
		var t := c.get_template()
		var pwr := c.get_effective_skill_power()
		var proc := float(t.skill_proc_rate)
		match int(t.skill_type):
			CardData.SkillType.BOOST_ALL_ATK, CardData.SkillType.DIRECT_STRIKE:
				skill_ev += float(c.get_current_atk()) * pwr * proc
			CardData.SkillType.BOOST_FACTION_ATK:
				if int(t.faction) == dom:
					skill_ev += base * pwr * proc
	var mult := 1.0
	if enemy_faction >= 0:
		mult = BattleEngine.get_faction_multiplier(BattleEngine.get_dominant_faction(deck), enemy_faction)
	return (base + skill_ev * SKILL_EV_WEIGHT) * mult

func _pick_deck(pool: Array[CardInstance], cap: int, enemy_faction: int) -> Array[CardInstance]:
	# Calon: deck skor-maksimum bebas faksi + deck mono-faksi, kemudian dipilih
	# mengikut anggaran kuasa efektif (kuasa + sinergi + EV kemahiran) yang turut
	# didarab pendarab faksi sebenar lawan musuh stage ini (x0.90 / x1.00 / x1.15).
	var candidates: Array = []
	for faction in [-1, CardData.Faction.EARTH, CardData.Faction.HEAVEN, CardData.Faction.HELL]:
		candidates.append(_max_score_deck(pool, cap, faction))
		# Pendarab faksi dikenakan pada jumlah kuasa, jadi deck campuran yang memihak
		# kepada faksi berkelebihan (x1.15) boleh mengalahkan deck kuasa lebih tinggi
		# yang neutral atau rugi. Dilangkau apabila --faction-blind.
		if faction_aware and faction >= 0 and BattleEngine.get_faction_multiplier(faction, enemy_faction) > 1.0:
			candidates.append(_faction_heavy_deck(pool, cap, faction))

	var best: Array[CardInstance] = []
	var best_score := -1.0
	for candidate in candidates:
		var mult := 1.0
		if faction_aware:
			mult = BattleEngine.get_faction_multiplier(BattleEngine.get_dominant_faction(candidate), enemy_faction)
		var score := _deck_expected_power(candidate) * mult
		_dbg("      calon x%.2f skor %6.0f | ATK %5d | %s" % [
			mult, score, _deck_power(candidate), _deck_names(candidate)
		])
		if score > best_score + 0.001:
			best_score = score
			best = candidate
	return best

func _card_value(c: CardInstance, team_faction: int) -> float:
	# Nilai kasar satu kad untuk pemilihan deck: ATK + EV kemahiran menyerang.
	# Anggaran sengaja mudah: keuntungan boost dikira sebagai peratusan ATK kad.
	var t := c.get_template()
	var atk := float(c.get_current_atk())
	var pwr := c.get_effective_skill_power()
	var proc := float(t.skill_proc_rate)
	var v := atk
	match int(t.skill_type):
		CardData.SkillType.BOOST_ALL_ATK, CardData.SkillType.DIRECT_STRIKE:
			v += atk * pwr * proc
		CardData.SkillType.BOOST_FACTION_ATK:
			if team_faction < 0 or int(t.faction) == team_faction:
				v += atk * pwr * proc
	return v

func _max_score_deck(pool: Array[CardInstance], cap: int, only_faction: int) -> Array[CardInstance]:
	var items: Array[CardInstance] = []
	for c in pool:
		var t := c.get_template()
		if t == null:
			continue
		if only_faction >= 0 and int(t.faction) != only_faction:
			continue
		if t.cost > cap:
			continue
		items.append(c)

	# dp[k][c] = {score, deck}: skor terbaik guna tepat k kad dengan kos c.
	var dp: Array = []
	for k in range(MAX_DECK + 1):
		var row: Array = []
		for c in range(cap + 1):
			row.append(null)
		dp.append(row)
	dp[0][0] = {"score": 0.0, "deck": []}

	for item in items:
		var t := item.get_template()
		var cost: int = t.cost
		var value := _card_value(item, only_faction)
		for k in range(MAX_DECK, 0, -1):
			for c in range(cap, cost - 1, -1):
				var prev = dp[k - 1][c - cost]
				if prev == null:
					continue
				var cand_score: float = float(prev["score"]) + value
				if dp[k][c] == null or cand_score > float(dp[k][c]["score"]):
					var next_deck: Array = prev["deck"].duplicate()
					next_deck.append(item)
					dp[k][c] = {"score": cand_score, "deck": next_deck}

	var best: Array = []
	var best_score := -1.0
	for k in range(1, MAX_DECK + 1):
		for c in range(cap + 1):
			if dp[k][c] == null:
				continue
			if float(dp[k][c]["score"]) > best_score:
				best_score = float(dp[k][c]["score"])
				best = dp[k][c]["deck"]

	var out: Array[CardInstance] = []
	for c in best:
		out.append(c)
	return out

func _deck_expected_power(deck: Array[CardInstance]) -> float:
	# Cermin formula BattleEngine untuk serangan: kuasa asas + sinergi + EV skill.
	var base := 0
	var counts := {0: 0, 1: 0, 2: 0}
	for c in deck:
		base += c.get_current_atk()
		var f: int = int(c.get_template().faction)
		if counts.has(f):
			counts[f] += 1
	var dom := 0
	var max_c := -1
	for f in counts.keys():
		if int(counts[f]) > max_c:
			max_c = int(counts[f])
			dom = int(f)
	var synergy := 0.0
	if max_c >= 5:
		synergy = 0.20
	elif max_c >= 3:
		synergy = 0.10
	var expected := float(base) * (1.0 + synergy)
	for c in deck:
		var t := c.get_template()
		var gain := 0.0
		var pwr := c.get_effective_skill_power()
		var proc := float(t.skill_proc_rate)
		match int(t.skill_type):
			CardData.SkillType.BOOST_ALL_ATK, CardData.SkillType.DIRECT_STRIKE:
				gain = float(c.get_current_atk()) * pwr * proc
			CardData.SkillType.BOOST_FACTION_ATK:
				if int(t.faction) == dom:
					gain = float(base) * pwr * proc
		expected += gain
	return expected

func _deck_power(deck: Array[CardInstance]) -> int:
	var total := 0
	for c in deck:
		total += c.get_current_atk()
	return total

func _deck_def_power(deck: Array[CardInstance]) -> int:
	var total := 0
	for c in deck:
		total += c.get_current_def()
	return total

func _deck_cost(deck: Array[CardInstance]) -> int:
	var total := 0
	for c in deck:
		total += c.get_template().cost
	return total

func _deck_names(deck: Array[CardInstance]) -> String:
	var parts: Array[String] = []
	for c in deck:
		var t := c.get_template()
		parts.append("%s Lv%d" % [t.card_name, c.level])
	return ", ".join(parts)

# ------------------------------------------------------------------- battles

func _temp_cards(ids: Array, lv: int, prefix: String) -> Array[CardInstance]:
	var out: Array[CardInstance] = []
	var idx := 0
	for card_id in ids:
		var t: CardData = templates.get(str(card_id), null)
		if t == null:
			continue
		out.append(CardInstance.new("%s_%d" % [prefix, idx], str(card_id), clampi(lv, 1, t.max_level), 0, 1, false))
		idx += 1
	return out

func _pick_deck_def(pool: Array[CardInstance], cap: int, enemy_faction: int) -> Array[CardInstance]:
	# Deck DEF mudah: isian tamak DEF menurun bagi setiap faksi, dipilih dengan
	# pendarab faksi lawan musuh. Bukan pengoptimum penuh seperti _pick_deck.
	var best: Array[CardInstance] = []
	var best_score := -1.0
	for faction in [-1, CardData.Faction.EARTH, CardData.Faction.HEAVEN, CardData.Faction.HELL]:
		var cards: Array[CardInstance] = []
		for c in pool:
			var t := c.get_template()
			if t == null or (faction >= 0 and int(t.faction) != faction):
				continue
			cards.append(c)
		cards.sort_custom(func(a: CardInstance, b: CardInstance) -> bool:
			if a.get_current_def() != b.get_current_def():
				return a.get_current_def() > b.get_current_def()
			return a.uid < b.uid
		)
		var deck := _fill_deck(cards, cap)
		var score := float(_deck_def_power(deck))
		if faction_aware:
			# Mod bertahan tidak memberi pendarab faksi kepada pemain; sebaliknya
			# kuasa musuh didarab terhadap faksi dominan deck. Jadi nilai deck ikut
			# kuasa berkesan: DEF / pendarab musuh (lebih tinggi lebih baik).
			score /= BattleEngine.get_faction_multiplier(enemy_faction, BattleEngine.get_dominant_faction(deck))
		if score > best_score:
			best_score = score
			best = deck
	return best

func _run_scenario(q: Dictionary, event_key: String, deck: Array[CardInstance], runs: int, scenario: String, player_attacks: bool = true) -> Dictionary:
	var is_boss := event_key == "boss"
	var enemy_name: String = q["boss_name"] if is_boss else q["enemy_name"]
	var enemy_faction: int = q["boss_faction"] if is_boss else q["enemy_faction"]
	var enemy_atk: int = int(q["boss_atk"]) if is_boss else int(q["enemy_atk"])
	var enemy_def: int = int(q["boss_def"]) if is_boss else int(q["enemy_def"])
	var def_override := boss_def_override if is_boss else enemy_def_override
	if def_override.has(str(q["id"])):
		enemy_def = int(def_override[str(q["id"])])

	var enemy_ids: Array = q.get("boss_card_ids", []) if is_boss else q.get("enemy_card_ids", [])
	var enemy_level: int = int(q.get("boss_card_level", 1)) if is_boss else int(q.get("enemy_card_level", 1))
	var enemy_cards := _temp_cards(enemy_ids, enemy_level, "foe")

	var base_seed := _scenario_seed(scenario)
	var wins := 0
	var ratio_sum := 0.0
	for i in range(runs):
		var res := BattleEngine.simulate_battle(
			deck, player_attacks, enemy_name, enemy_faction, enemy_atk, enemy_def, enemy_cards,
			null, base_seed + i
		)
		_battle_count += 1
		if bool(res["victory"]):
			wins += 1
		var enemy_final: int = maxi(1, int(res["enemy_final"]))
		ratio_sum += float(res["player_final"]) / float(enemy_final)

	return {
		"win_rate": float(wins) / float(runs),
		"ratio": ratio_sum / float(runs),
		# Kuasa pemain mesti sepadan dengan stat yang diuji: ATK semasa menyerang,
		# DEF semasa bertahan. Kuasa musuh pula sebaliknya.
		"player_power": _deck_power(deck) if player_attacks else _deck_def_power(deck),
		"enemy_power": enemy_def if player_attacks else enemy_atk,
	}

func _scenario_seed(scenario: String) -> int:
	# Seed stabil supaya laporan boleh diulang tepat.
	return (BASE_SEED + absi(scenario.hash())) % 2000000000 + 1

# -------------------------------------------------------------------- report

func _verdict(rate: float) -> String:
	if rate < 0.05:
		return "MUSTAHIL"
	if rate < 0.25:
		return "SANGAT SUKAR"
	if rate < 0.45:
		return "SUKAR"
	if rate <= 0.60:
		return "SEIMBANG"
	if rate <= 0.85:
		return "MUDAH"
	return "REMEH"

func _find_row(rows: Array[Dictionary], quest_id: String, event_key: String, profile: String) -> Dictionary:
	for r in rows:
		if r["quest"] == quest_id and r["event"] == event_key and r["profile"] == profile:
			return r
	return {}

func _rate(rows: Array[Dictionary], quest_id: String, event_key: String, profile: String) -> float:
	var row := _find_row(rows, quest_id, event_key, profile)
	if row.is_empty():
		return -1.0
	return float(row["win_rate"])

func _report_arena(quests: Array[Dictionary], runs: int) -> bool:
	# Duel Arena: pemain boleh menyerang (ATK) atau bertahan (DEF). Model
	# padanan tahap: pemain diandaikan pada level kad rival, dengan MP dan
	# kad realistik setakat stage yang card level-nya sudah dilalui. Ini menguji
	# duel yang benar-benar dihadapi pemain, bukan pemain akhir permainan lwn
	# rival awal.
	var rivals := RivalDatabase.get_rivals()
	print("=== ARENA (pemain dipadankan pada level kad rival) ===")
	var failures := 0
	var near := 0
	for r in rivals:
		var level: int = int(r["card_level"])
		var faction: int = int(r["faction"])
		var cleared := 0
		for q in quests:
			if int(q.get("enemy_card_level", 1)) <= level:
				cleared += 1
		var free_mp := 3 + mp_per_level * (level - 1) + mp_first_clear * cleared
		var atk_cap := 20 + int(round(free_mp * MP_ATK_SHARE_TYPICAL))
		var def_cap := 20 + (free_mp - int(round(free_mp * MP_ATK_SHARE_TYPICAL)))
		var foe := _temp_cards(r["card_ids"], level, "rival")
		var card_atk := 0
		var card_def := 0
		for c in foe:
			card_atk += c.get_current_atk()
			card_def += c.get_current_def()
		# Sama seperti GameManager.fight_rival: rival boleh menetapkan ATK/DEF sendiri.
		var e_atk: int = int(r.get("enemy_atk", card_atk))
		var e_def: int = int(r.get("enemy_def", card_def))
		var pseudo := {
			"id": r["id"],
			"enemy_name": r["name"],
			"enemy_faction": faction,
			"enemy_atk": e_atk,
			"enemy_def": e_def,
			"enemy_card_ids": r["card_ids"],
			"enemy_card_level": level,
		}
		var pool := _make_pool("tipikal", quests.size() - 1, level, quests)
		var atk_deck := _pick_deck(pool, atk_cap, faction)
		var def_deck := _pick_deck_def(pool, def_cap, faction)
		var atk_res := _run_scenario(pseudo, "enemy", atk_deck, runs, "arena|%s|atk" % r["id"], true)
		var def_res := _run_scenario(pseudo, "enemy", def_deck, runs, "arena|%s|def" % r["id"], false)
		print("  %-8s Lv.%2d %s | MP bebas %d (ATK %d / DEF %d)" % [
			r["id"], level, r["name"], free_mp, atk_cap, def_cap
		])
		var atk_pct := float(atk_res["win_rate"]) * 100.0
		var atk_state := _band_state(atk_pct, BAND_ARENA_SERANG_MIN, BAND_ARENA_SERANG_MAX)
		var def_pct := float(def_res["win_rate"]) * 100.0
		var def_state := _band_state(def_pct, BAND_ARENA_DEF_MIN, BAND_ARENA_DEF_MAX)
		for state in [atk_state, def_state]:
			if state == "LUAR":
				failures += 1
			elif state == "HAMPIR":
				near += 1
		print("    SERANG   ATK %6d lwn DEF %6d | menang %5.1f%% | jalur %.0f-%.0f %s | %s" % [
			atk_res["player_power"], atk_res["enemy_power"], atk_pct,
			BAND_ARENA_SERANG_MIN, BAND_ARENA_SERANG_MAX, atk_state, _verdict(atk_res["win_rate"])
		])
		print("    BERTAHAN DEF %6d lwn ATK %6d | menang %5.1f%% | jalur %.0f-%.0f %s | %s" % [
			def_res["player_power"], def_res["enemy_power"], def_pct,
			BAND_ARENA_DEF_MIN, BAND_ARENA_DEF_MAX, def_state, _verdict(def_res["win_rate"])
		])
	print("  Arena: SERANG %.0f-%.0f%% | BERTAHAN %.0f-%.0f%% | luar jalur: %d | HAMPIR: %d" % [
		BAND_ARENA_SERANG_MIN, BAND_ARENA_SERANG_MAX,
		BAND_ARENA_DEF_MIN, BAND_ARENA_DEF_MAX, failures, near
	])
	print("  Keputusan Arena: %s" % ("LULUS" if failures == 0 else "GAGAL"))
	print("")
	return failures == 0

func _print_summary(quests: Array[Dictionary], rows: Array[Dictionary]) -> void:
	print("=== RINGKASAN ===")
	var impossible: Array[String] = []
	var impossible_even_optimal: Array[String] = []
	var trivial: Array[String] = []
	var stage_impossible: Array[String] = []
	var stage_trivial: Array[String] = []

	for q in quests:
		var q_id: String = q["id"]
		var stage_bad := true
		var stage_easy := true
		for event_key in ["enemy", "boss"]:
			var label := "%s %s" % [q_id, event_key]
			var typ := _rate(rows, q_id, event_key, "tipikal")
			var opt := _rate(rows, q_id, event_key, "optimum")
			if typ >= 0.05:
				stage_bad = false
			if typ < 0.05:
				impossible.append("%s (tipikal %.1f%%, optimum %.1f%%)" % [label, typ * 100.0, opt * 100.0])
				if opt < 0.05:
					impossible_even_optimal.append("%s (optimum %.1f%%)" % [label, opt * 100.0])
			if typ <= 0.95:
				stage_easy = false
			if typ > 0.95:
				trivial.append("%s (%.1f%%)" % [label, typ * 100.0])
		if stage_bad:
			stage_impossible.append("%s %s" % [q_id, q["title"]])
		if stage_easy:
			stage_trivial.append("%s %s" % [q_id, q["title"]])

	print("MUSTAHIL pada deck tipikal (menang <5%%): %d senario" % impossible.size())
	for s in impossible:
		print("  - " + s)
	print("MUSTAHIL walaupun deck optimum terbaik (<5%%): %d senario" % impossible_even_optimal.size())
	for s in impossible_even_optimal:
		print("  - " + s)
	print("REMEH pada deck tipikal (menang >95%%): %d senario" % trivial.size())
	for s in trivial:
		print("  - " + s)
	print("")
	print("Stage MUSTAHIL sepenuhnya (biasa & boss): %d" % stage_impossible.size())
	for s in stage_impossible:
		print("  - " + s)
	print("Stage REMEH sepenuhnya (biasa & boss): %d" % stage_trivial.size())
	for s in stage_trivial:
		print("  - " + s)

	var sub_trivial: Array[String] = []
	var sub_impossible: Array[String] = []
	for q in quests:
		for event_key in ["enemy", "boss"]:
			var sub_rate := _rate(rows, q["id"], event_key, "suboptimum")
			if sub_rate > 0.95:
				sub_trivial.append("%s %s (%.1f%%)" % [q["id"], event_key, sub_rate * 100.0])
			elif sub_rate < 0.05:
				sub_impossible.append("%s %s (%.1f%%)" % [q["id"], event_key, sub_rate * 100.0])
	print("Deck SUBOPTIMUM (tamak ATK/MP) >95%% (remeh walaupun tanpa optimum): %d senario" % sub_trivial.size())
	for s in sub_trivial:
		print("  - " + s)
	print("Deck SUBOPTIMUM (tamak ATK/MP) <5%% (mustahil walaupun tanpa optimum): %d senario" % sub_impossible.size())
	for s in sub_impossible:
		print("  - " + s)

	print("")
	print("JADUAL STAGE (win rate %): T = tipikal, S = suboptimum (tamak ATK/MP), O = optimum")
	for q in quests:
		var q_id: String = q["id"]
		var boss_row := _find_row(rows, q_id, "boss", "optimum")
		print("  %-6s Lv%-2d MP%-3d | biasa T%5.1f S%5.1f O%5.1f | boss T%5.1f S%5.1f O%5.1f | ratio ATK/BOSS %.2f" % [
			q_id,
			int(boss_row.get("level", 0)),
			int(boss_row.get("cap", 0)),
			_rate(rows, q_id, "enemy", "tipikal") * 100.0,
			_rate(rows, q_id, "enemy", "suboptimum") * 100.0,
			_rate(rows, q_id, "enemy", "optimum") * 100.0,
			_rate(rows, q_id, "boss", "tipikal") * 100.0,
			_rate(rows, q_id, "boss", "suboptimum") * 100.0,
			_rate(rows, q_id, "boss", "optimum") * 100.0,
			float(boss_row.get("deck_power", 0)) / float(maxi(1, int(boss_row.get("enemy_power", 1)))),
		])
	print("")

func _print_mp_requirement(quests: Array[Dictionary]) -> int:
	# Kembalikan bilangan stage dengan jurang MP positif (atau mustahil walaupun
	# pada had MP maksimum): progression yang tidak mampu dibiayai mesti gagal gate.
	print("=== KEPERLUAN MP (deck OPTIMUM kad level maksimum, 5 kad) ===")
	print("Carian binari pada had MP untuk mencapai 50% menang ke atas BOSS.")
	var shortfalls := 0
	var unlimited := _make_pool("optimum", quests.size() - 1, 1, quests)
	for stage_idx in range(quests.size()):
		var q: Dictionary = quests[stage_idx]
		var q_id: String = q["id"]
		var cap_low := 21
		var cap_high := MAX_CAP_PROBE
		var found := -1
		# Uji had maksimum dahulu: jika masih gagal, stage mustahil tanpa had masa.
		var max_deck := _pick_deck(unlimited, MAX_CAP_PROBE, int(q["enemy_faction"]))
		var probe := _run_scenario(q, "boss", max_deck, PROBE_RUNS, "%s|boss|mpmax" % q_id)
		if float(probe["win_rate"]) < 0.5:
			print("  %-6s MUSTAHIL walaupun %d MP (5 kad terbaik: ATK %d vs %d, menang %.1f%%)" % [
				q_id, MAX_CAP_PROBE, _deck_power(max_deck), int(probe["enemy_power"]),
				float(probe["win_rate"]) * 100.0
			])
			shortfalls += 1
			continue
		while cap_low < cap_high:
			var mid := (cap_low + cap_high) / 2
			var deck := _pick_deck(unlimited, mid, int(q["enemy_faction"]))
			var res := _run_scenario(q, "boss", deck, PROBE_RUNS, "%s|boss|mp%d" % [q_id, mid])
			if float(res["win_rate"]) >= 0.5:
				cap_high = mid
				found = mid
			else:
				cap_low = mid + 1
		if found < 0:
			found = cap_low
		# MP sebenar pemain apabila tiba di stage ini (satu clear setiap stage sebelum).
		var exp_total := 0
		for prev in quests:
			if prev["id"] == q_id:
				break
			exp_total += int(prev["exp_gain"])
		var lv_now := _player_level_after_exp(exp_total)
		var cap_now := 20 + 3 + mp_per_level * (lv_now - 1) + mp_first_clear * stage_idx
		var gap := cap_now - found
		if gap < 0:
			shortfalls += 1
		print("  %-6s perlu ~%3d MP (Lv.%2d) | tersedia %3d MP (Lv.%d pada stage ini) | jurang %+d MP%s" % [
			q_id, found, _level_for_cap(found), cap_now, lv_now, gap, "  [GAGAL]" if gap < 0 else ""
		])
	print("  Stage dengan jurang MP positif: %d" % shortfalls)
	if shortfalls > 0:
		print("  GAGAL  : progression mesti mampu membiayai setiap stage; naikkan MP_PER_LEVEL atau turunkan kos/deck.")
	print("")
	return shortfalls

func _check_baseline(rows: Array[Dictionary], runs: int) -> bool:
	# Bandingkan 24 win rate TIPIKAL dengan TIPIKAL_BASELINE (12 stage x biasa/boss)
	# DAN dengan jalur kesukaran (biasa 80-90%, bos 55-75%). Kembalikan true jika
	# semua dalam CHECK_TOLERANCE dan dalam jalur; stage baharu tanpa baseline
	# dikira gagal supaya baseline mesti dikemas kini secara sedar.
	print("")
	print("=== SEMAKAN BASELINE TIPIKAL ===")
	if runs != RUNS_DEFAULT:
		print("  AMARAN: baseline dikalibrasi pada %d larian; larian semasa %d - angka akan berbeza." % [RUNS_DEFAULT, runs])
	var seen := {}
	var checked := 0
	var failures := 0
	var band_failures := 0
	var band_warnings := 0
	for row in rows:
		if str(row["profile"]) != "tipikal":
			continue
		var qid: String = str(row["quest"])
		var event_key: String = str(row["event"])
		seen["%s|%s" % [qid, event_key]] = true
		var actual := float(row["win_rate"]) * 100.0
		var band_min := BAND_ENEMY_MIN if event_key == "enemy" else BAND_BOSS_MIN
		var band_max := BAND_ENEMY_MAX if event_key == "enemy" else BAND_BOSS_MAX
		var in_band := actual >= band_min and actual <= band_max
		if not in_band:
			band_failures += 1
		var band_state := _band_state(actual, band_min, band_max)
		if band_state == "HAMPIR":
			band_warnings += 1
		var band_text := "%.0f-%.0f %s" % [band_min, band_max, band_state]
		if not TIPIKAL_BASELINE.has(qid):
			print("  BARU   %-6s %-5s kini %5.1f%% | jalur %s | tiada baseline untuk stage ini" % [
				qid, event_key, actual, band_text
			])
			failures += 1
			continue
		var base := float(TIPIKAL_BASELINE[qid][event_key])
		var delta := actual - base
		var ok := absf(delta) <= CHECK_TOLERANCE
		checked += 1
		if not ok:
			failures += 1
		print("  %-6s %-6s %-5s asas %5.1f%% | kini %5.1f%% | delta %+5.1f | jalur %s" % [
			"LULUS" if ok else "SISIH", qid, event_key, base, actual, delta, band_text
		])
	var skipped: Array[String] = []
	for qid in TIPIKAL_BASELINE.keys():
		for event_key in TIPIKAL_BASELINE[qid].keys():
			if not seen.has("%s|%s" % [qid, event_key]):
				skipped.append("%s/%s" % [qid, event_key])
	var subopt_rows: Array[Dictionary] = []
	var subopt_failures := 0
	for row in rows:
		if str(row["profile"]) != "suboptimum":
			continue
		var s_actual := float(row["win_rate"]) * 100.0
		var s_state := _band_state(s_actual, BAND_SUBOPT_MIN, BAND_SUBOPT_MAX)
		if s_state == "LUAR":
			subopt_failures += 1
		if s_state == "HAMPIR":
			band_warnings += 1
		print("  %-6s %-6s %-5s kini %5.1f%% | jalur %.0f-%.0f %s" % [
			"SISIH" if s_state == "LUAR" else "LULUS", str(row["quest"]), str(row["event"]), s_actual,
			BAND_SUBOPT_MIN, BAND_SUBOPT_MAX, s_state
		])
		subopt_rows.append(row)
	var total := checked + skipped.size()
	if not skipped.is_empty():
		print("  LANGKAU: %d angka tidak dijalankan (%s)" % [skipped.size(), ", ".join(skipped)])
		print("  GAGAL  : --check menuntut kesemua %d angka baseline; jalankan tanpa --quests." % total)
	print("  Angka disemak: %d/%d | sisihan: %d | luar jalur: %d | langkau: %d | toleransi +/-%.1f mata" % [
		checked, total, failures, band_failures, skipped.size(), CHECK_TOLERANCE
	])
	print("  Jalur kesukaran: biasa %.0f-%.0f%%, bos %.0f-%.0f%% (TIPIKAL) | SUBOPT %.0f-%.0f%%" % [
		BAND_ENEMY_MIN, BAND_ENEMY_MAX, BAND_BOSS_MIN, BAND_BOSS_MAX, BAND_SUBOPT_MIN, BAND_SUBOPT_MAX
	])
	print("  SUBOPT disemak: %d | luar jalur: %d" % [subopt_rows.size(), subopt_failures])
	if band_warnings > 0:
		print("  HAMPIR: %d angka dalam %.0f mata dari tepi jalur (amaran, bukan kegagalan)." % [
			band_warnings, BAND_MARGIN
		])
	var passed := failures == 0 and band_failures == 0 and subopt_failures == 0 and skipped.is_empty()
	print("  Keputusan baseline: %s" % ("LULUS" if passed else "GAGAL"))
	return passed

func _band_state(value: float, band_min: float, band_max: float) -> String:
	# Satu tempat menentukan status jalur: LUAR (gagal), HAMPIR (amaran) atau ok.
	if value < band_min or value > band_max:
		return "LUAR"
	if value - band_min <= BAND_MARGIN or band_max - value <= BAND_MARGIN:
		return "HAMPIR"
	return "ok"

func _print_baseline_block(rows: Array[Dictionary], runs: int) -> void:
	# Cetak blok sedia tampal daripada larian semasa supaya baseline tidak perlu
	# disalin dengan tangan selepas penyelarasan DEF.
	var values := {}
	var order: Array[String] = []
	for row in rows:
		if str(row["profile"]) != "tipikal":
			continue
		var qid := str(row["quest"])
		if not values.has(qid):
			values[qid] = {}
			order.append(qid)
		values[qid][str(row["event"])] = float(row["win_rate"]) * 100.0
	print("")
	print("=== TIPIKAL_BASELINE SIAP TAMPAL (%d larian) ===" % runs)
	if runs != RUNS_DEFAULT:
		print("# AMARAN: gate dikalibrasi pada %d larian; nilai ini bukan baseline gate." % RUNS_DEFAULT)
	print("const TIPIKAL_BASELINE := {")
	for qid in order:
		print("\t\"%s\": {\"enemy\": %.1f, \"boss\": %.1f}," % [
			qid, float(values[qid].get("enemy", 0.0)), float(values[qid].get("boss", 0.0))
		])
	print("}")

func _print_determinism_check(quests: Array[Dictionary], runs: int) -> bool:
	# Ulang beberapa senario (stage pertama, tengah, akhir) dua kali: kiraan
	# kemenangan mesti sama, termasuk pemilih deck SUBOPTIMUM yang berasingan.
	var n := mini(runs, 200)
	var indices: Array[int] = [0]
	if quests.size() > 2:
		indices.append(quests.size() / 2)
		indices.append(quests.size() - 1)
	var checked := 0
	var failures := 0
	for idx in indices:
		var q: Dictionary = quests[idx]
		var pool := _make_pool("tipikal", idx, int(q.get("enemy_card_level", 1)), quests)
		var deck := _pick_deck(pool, 22, int(q["enemy_faction"]))
		for event_key in ["enemy", "boss"]:
			var key := "determinism|%s|%s" % [q["id"], event_key]
			var a := _run_scenario(q, event_key, deck, n, key)
			var b := _run_scenario(q, event_key, deck, n, key)
			checked += 1
			if not is_equal_approx(float(a["win_rate"]), float(b["win_rate"])):
				failures += 1
				print("  SISIH  %s/%s: %.1f%% vs %.1f%%" % [
					q["id"], event_key, float(a["win_rate"]) * 100.0, float(b["win_rate"]) * 100.0
				])
	var mid_idx: int = quests.size() / 2
	var mq: Dictionary = quests[mid_idx]
	var sub_pool := _make_pool("suboptimum", mid_idx, int(mq.get("enemy_card_level", 1)), quests)
	var sub_deck := _pick_deck_subopt(sub_pool, 30, int(mq["enemy_faction"]))
	var sub_key := "determinism|%s|boss|subopt" % mq["id"]
	var sa := _run_scenario(mq, "boss", sub_deck, n, sub_key)
	var sb := _run_scenario(mq, "boss", sub_deck, n, sub_key)
	checked += 1
	if not is_equal_approx(float(sa["win_rate"]), float(sb["win_rate"])):
		failures += 1
		print("  SISIH  %s/boss SUBOPT: %.1f%% vs %.1f%%" % [
			mq["id"], float(sa["win_rate"]) * 100.0, float(sb["win_rate"]) * 100.0
		])
	print("Semakan determinisme (%d senario diulang): %s" % [
		checked, "LULUS" if failures == 0 else "GAGAL"
	])
	return failures == 0
