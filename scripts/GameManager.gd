extends Node

signal state_changed(scope: int)
signal level_up_triggered(new_level: int, bonus_mp: int)
signal battle_finished(result: Dictionary)

const SAVE_PATH := "user://deity_wars_save_cyber_v3.json"
const SAVE_BACKUP_PATH := "user://deity_wars_save_cyber_v3.json.bak"
const SAVE_TEMP_PATH := "user://deity_wars_save_cyber_v3.json.tmp"
const SAVE_ROLLBACK_PATH := "user://deity_wars_save_cyber_v3.json.rollback"
const SAVE_VERSION := 1
const GIFT_BOX_MAX := 200
const GACHA_MAX_PULLS := 10

# Ekonomi MP: had deck berasaskan MP, jadi MP mesti tumbuh seiring dengan kos
# kad pada setiap bab. Level up memberi 6 MP bebas (sumber utama) dan clear
# pertama setiap stage memberi bonus kecil 2 MP. Dikalibrasi dengan
# tools/balance_sim.tscn: semua stage boleh dimenangi deck tipikal (minimum
# 13.8%) tanpa menjadikan boss bab 1-3 remeh (~57-76%).
const MP_PER_LEVEL := 6
const MP_FIRST_CLEAR_BONUS := 2

# Regenerasi sumber: +1 AP setiap 3 minit, +1 BP setiap 5 minit.
const AP_REGEN_SECONDS := 180.0
const BP_REGEN_SECONDS := 300.0

# Skop muat semula UI (bitmask) supaya MainGame hanya membina semula bahagian yang berubah.
const UI_HEADER := 1
const UI_QUEST := 2
const UI_ARENA := 4
const UI_DECK := 8
const UI_FUSION := 16
const UI_GACHA := 32
const UI_GIFT := 64
const UI_ALL := 127

var templates: Dictionary = {}
var quests: Array[Dictionary] = []
var rivals: Array[Dictionary] = []
var music_muted: bool = false
var sfx_muted: bool = false

var player_level: int = 1
var player_exp: int = 0
var ap: int = 20
var max_ap: int = 20
var bp: int = 5
var max_bp: int = 5
var gil: int = 15000
var friend_pts: int = 1000
var rare_tickets: int = 3
var atk_mp: int = 20
var def_mp: int = 20
var unallocated_mp: int = 3

var battle_wins: int = 0
var battle_losses: int = 0

var atk_deck: Array[String] = []
var def_deck: Array[String] = []

var current_quest_index: int = 0
var quest_progress: Dictionary = {}
var quest_cleared: Dictionary = {}
var quest_replay_counts: Dictionary = {}
var relics_found: Dictionary = {}

var gift_box: Array[Dictionary] = []
var _gift_counter: int = 1
var _loaded_from_backup: bool = false
var ap_regen_anchor: int = 0
var bp_regen_anchor: int = 0
var _regen_check_elapsed: float = 0.0

var inventory: Array[CardInstance] = []
var archive_discovered: Dictionary = {}
var archive_max_lv: Dictionary = {}
var _uid_counter: int = 1000

func _ready() -> void:
	templates = CardDatabase.build_templates()
	quests = QuestDatabase.get_quests()
	rivals = RivalDatabase.get_rivals()
	if not load_game():
		reset_starter_data()
	else:
		_regen_tick(_now_unix())

func _process(delta: float) -> void:
	_regen_check_elapsed += delta
	if _regen_check_elapsed < 1.0:
		return
	_regen_check_elapsed -= 1.0
	if _regen_tick(_now_unix()):
		save_game()
		state_changed.emit(UI_HEADER | UI_QUEST | UI_ARENA)

func _now_unix() -> int:
	return int(Time.get_unix_time_from_system())

func _regen_tick(now: int) -> bool:
	var gained := false

	if ap < max_ap:
		if ap_regen_anchor <= 0 or ap_regen_anchor > now:
			ap_regen_anchor = now
		var ap_steps := int((now - ap_regen_anchor) / AP_REGEN_SECONDS)
		if ap_steps > 0:
			ap = mini(max_ap, ap + ap_steps)
			ap_regen_anchor += int(ap_steps * AP_REGEN_SECONDS)
			gained = true
		if ap >= max_ap:
			ap_regen_anchor = now
	else:
		ap_regen_anchor = now

	if bp < max_bp:
		if bp_regen_anchor <= 0 or bp_regen_anchor > now:
			bp_regen_anchor = now
		var bp_steps := int((now - bp_regen_anchor) / BP_REGEN_SECONDS)
		if bp_steps > 0:
			bp = mini(max_bp, bp + bp_steps)
			bp_regen_anchor += int(bp_steps * BP_REGEN_SECONDS)
			gained = true
		if bp >= max_bp:
			bp_regen_anchor = now
	else:
		bp_regen_anchor = now

	return gained

func get_card_template(card_id: String) -> CardData:
	return templates.get(card_id, null)

func get_exp_to_next_player_level() -> int:
	return 40 + (player_level - 1) * 25

func generate_uid() -> String:
	_uid_counter += 1
	return "card_%d" % _uid_counter

func add_card(card_id: String, level: int = 1) -> CardInstance:
	var template := get_card_template(card_id)
	if not template:
		push_error("add_card: card_id tidak dikenali: %s" % card_id)
		return null
	var inst := CardInstance.new(
		generate_uid(), card_id, clampi(level, 1, template.max_level), 0, 1, false
	)
	inventory.append(inst)
	_record_archive(inst)
	return inst

func _record_archive(inst: CardInstance) -> void:
	archive_discovered[inst.card_id] = true
	if inst.level >= inst.get_max_level():
		archive_max_lv[inst.card_id] = true

func send_to_gift_box(item_type: String, value, source: String) -> void:
	_gift_counter += 1
	gift_box.push_front({
		"id": "gift_%d" % _gift_counter,
		"type": item_type,
		"value": value,
		"source": source
	})
	while gift_box.size() > GIFT_BOX_MAX:
		gift_box.pop_back()

func claim_gift(gift_id: String) -> Dictionary:
	for i in range(gift_box.size()):
		var g: Dictionary = gift_box[i]
		if g.get("id", "") == gift_id:
			var msg := _apply_gift_reward(g)
			gift_box.remove_at(i)
			save_game()
			state_changed.emit(UI_HEADER | UI_DECK | UI_FUSION | UI_GACHA | UI_GIFT)
			return {"ok": true, "msg": msg}
	return {"ok": false, "msg": "Hadiah tidak dijumpai."}

func claim_all_gifts() -> Dictionary:
	if gift_box.is_empty():
		return {"ok": false, "msg": "Gift Box kosong."}
	var count := gift_box.size()
	for g in gift_box:
		_apply_gift_reward(g)
	gift_box.clear()
	save_game()
	state_changed.emit(UI_HEADER | UI_DECK | UI_FUSION | UI_GACHA | UI_GIFT)
	return {"ok": true, "msg": "Berjaya menuntut kesemua %d hadiah dari Gift Box!" % count}

func _apply_gift_reward(g: Dictionary) -> String:
	var gtype: String = str(g.get("type", ""))
	var val = g.get("value", "")
	match gtype:
		"CARD":
			var c := add_card(str(val), 1)
			if not c:
				return "Hadiah kad tidak sah diabaikan (%s)." % str(val)
			return "Menerima Kad: [%s]" % c.get_template().card_name
		"GIL":
			var amt := int(val)
			gil += amt
			return "Menerima +%d Gil" % amt
		"TICKET":
			var amt := int(val)
			rare_tickets += amt
			return "Menerima +%d Rare Summon Ticket" % amt
		"FRIEND_PTS":
			var amt := int(val)
			friend_pts += amt
			return "Menerima +%d Friendship Points" % amt
	return "Hadiah dituntut."

func perform_gacha(banner: String, count: int) -> Dictionary:
	if count < 1 or count > GACHA_MAX_PULLS:
		return {"ok": false, "msg": "Jumlah cabutan tidak sah (1-%d)." % GACHA_MAX_PULLS}
	var pulled_ids: Array[String] = []
	if banner == "NORMAL":
		var cost_fp := 200 * count
		if friend_pts < cost_fp:
			return {"ok": false, "msg": "Friendship Points tidak cukup! Perlukan %d FP." % cost_fp}
		friend_pts -= cost_fp
		for _i in range(count):
			var cid := GachaController.roll_normal_single()
			send_to_gift_box("CARD", cid, "Normal Summon")
			pulled_ids.append(cid)
	elif banner == "RARE_TICKET":
		if rare_tickets < count:
			return {"ok": false, "msg": "Rare Summon Ticket tidak cukup! Perlukan %d Tiket." % count}
		rare_tickets -= count
		for i in range(count):
			var guar := (count >= 5 and i == count - 1)
			var cid := GachaController.roll_rare_single(guar)
			send_to_gift_box("CARD", cid, "Rare Ticket Summon")
			pulled_ids.append(cid)
	elif banner == "RARE_GIL":
		var cost_gil := 2500 * count
		if gil < cost_gil:
			return {"ok": false, "msg": "Gil tidak cukup! Perlukan %d Gil." % cost_gil}
		gil -= cost_gil
		for i in range(count):
			var guar := (count >= 5 and i == count - 1)
			var cid := GachaController.roll_rare_single(guar)
			send_to_gift_box("CARD", cid, "Legend Gil Summon")
			pulled_ids.append(cid)
	else:
		return {"ok": false, "msg": "Banner tidak sah."}

	save_game()
	state_changed.emit(UI_HEADER | UI_GACHA | UI_GIFT)
	return {
		"ok": true,
		"pulled_ids": pulled_ids,
		"msg": "Summon berjaya! %d kad dihantar ke Gift Box." % pulled_ids.size()
	}

func _grant_player_exp(exp_gained: int) -> Dictionary:
	var leveled_up := false
	var mp_awarded := 0
	player_exp += exp_gained
	while player_exp >= get_exp_to_next_player_level():
		player_exp -= get_exp_to_next_player_level()
		player_level += 1
		max_ap += 2
		ap = max_ap
		bp = max_bp
		ap_regen_anchor = _now_unix()
		bp_regen_anchor = ap_regen_anchor
		unallocated_mp += MP_PER_LEVEL
		mp_awarded += MP_PER_LEVEL
		leveled_up = true
		send_to_gift_box("TICKET", 1, "Level Up Lv.%d Bonus" % player_level)
	if leveled_up:
		level_up_triggered.emit(player_level, mp_awarded)
	return {"leveled_up": leveled_up, "mp_awarded": mp_awarded}

func get_deck_cards(is_atk: bool) -> Array[CardInstance]:
	var deck := atk_deck if is_atk else def_deck
	var list: Array[CardInstance] = []
	for uid in deck:
		var c := find_card(uid)
		if c:
			list.append(c)
	return list

func get_deck_total_cost(is_atk: bool) -> int:
	var total := 0
	for c in get_deck_cards(is_atk):
		if c.get_template():
			total += c.get_template().cost
	return total

func get_deck_total_power(is_atk: bool) -> int:
	var total := 0
	for c in get_deck_cards(is_atk):
		total += c.get_current_atk() if is_atk else c.get_current_def()
	return total

func allocate_mp(to_atk: bool, amount: int = 1) -> bool:
	if unallocated_mp < amount or amount <= 0:
		return false
	unallocated_mp -= amount
	if to_atk:
		atk_mp += amount
	else:
		def_mp += amount
	save_game()
	state_changed.emit(UI_HEADER | UI_DECK)
	return true

func toggle_card_in_deck(uid: String, is_atk: bool) -> Dictionary:
	var card := find_card(uid)
	if not card:
		return {"ok": false, "msg": "Kad tidak dijumpai."}
	var tpl := card.get_template()
	if tpl.is_material:
		return {"ok": false, "msg": "Kad Material tidak boleh masuk dalam Deck."}

	var deck := atk_deck if is_atk else def_deck
	var cap := atk_mp if is_atk else def_mp
	var deck_name := "ATK Deck" if is_atk else "DEF Deck"

	if deck.has(uid):
		deck.erase(uid)
		save_game()
		state_changed.emit(UI_HEADER | UI_QUEST | UI_DECK | UI_FUSION)
		return {"ok": true, "msg": "%s dikeluarkan dari %s." % [tpl.card_name, deck_name]}

	var other_deck := def_deck if is_atk else atk_deck
	if other_deck.has(uid):
		var other_name := "DEF Deck" if is_atk else "ATK Deck"
		return {"ok": false, "msg": "%s sudah berada dalam %s. Keluarkan dahulu untuk menggunakannya di %s." % [tpl.card_name, other_name, deck_name]}

	if deck.size() >= 5:
		return {"ok": false, "msg": "%s sudah penuh (maksimum 5 kad)." % deck_name}

	var cur_cost := get_deck_total_cost(is_atk)
	if cur_cost + tpl.cost > cap:
		return {"ok": false, "msg": "MP tidak cukup! Perlukan %d MP (Baki: %d MP)." % [cur_cost + tpl.cost, cap]}

	deck.append(uid)
	save_game()
	state_changed.emit(UI_HEADER | UI_QUEST | UI_DECK | UI_FUSION)
	return {"ok": true, "msg": "%s dimasukkan ke %s!" % [tpl.card_name, deck_name]}

func auto_build_best_deck(is_atk: bool) -> Dictionary:
	var deck := atk_deck if is_atk else def_deck
	var cap := atk_mp if is_atk else def_mp
	var deck_name := "ATK Deck" if is_atk else "DEF Deck"
	var other_name := "DEF Deck" if is_atk else "ATK Deck"
	deck.clear()

	var other_deck := def_deck if is_atk else atk_deck
	var candidates: Array[CardInstance] = []
	var blocked_count := 0
	for c in inventory:
		var t := c.get_template()
		if not t or t.is_material:
			continue
		if other_deck.has(c.uid):
			blocked_count += 1
		else:
			candidates.append(c)

	if not candidates.is_empty() and cap > 0:
		candidates.sort_custom(func(a: CardInstance, b: CardInstance) -> bool:
			var pa := _auto_deck_power(a, is_atk)
			var pb := _auto_deck_power(b, is_atk)
			if pa != pb:
				return pa > pb
			var ca: int = a.get_template().cost
			var cb: int = b.get_template().cost
			if ca != cb:
				return ca < cb
			return a.uid < b.uid
		)

		# Berbilang titik mula: tamak kuasa + satu deck fokus setiap faksi,
		# kemudian diperbaiki dengan carian setempat (tambah / tukar ganti).
		var seeds: Array = [
			_auto_deck_greedy(candidates, cap, is_atk, -1),
			_auto_deck_greedy(candidates, cap, is_atk, CardData.Faction.EARTH),
			_auto_deck_greedy(candidates, cap, is_atk, CardData.Faction.HEAVEN),
			_auto_deck_greedy(candidates, cap, is_atk, CardData.Faction.HELL)
		]
		var best: Array = []
		var best_score := -1.0
		for seed in seeds:
			var improved := _auto_deck_improve(seed, candidates, cap, is_atk)
			var score := _auto_deck_score(improved, is_atk)
			if score > best_score + 0.001:
				best_score = score
				best = improved
		for c in best:
			deck.append(c.uid)

	var used_cost := get_deck_total_cost(is_atk)
	var msg := ""
	if deck.is_empty():
		if blocked_count > 0 and candidates.is_empty():
			msg = "Auto Deck kosong: %d kad sedang digunakan dalam %s. Keluarkan kad itu dahulu atau tambah MP." % [blocked_count, other_name]
		elif blocked_count > 0:
			msg = "Auto Deck kosong: tiada kad yang muat dalam %d MP; %d kad juga sedang digunakan dalam %s." % [cap, blocked_count, other_name]
		else:
			msg = "Auto Deck kosong: tiada kad yang muat dalam %d MP." % cap
	elif blocked_count > 0:
		msg = "Auto Deck %s: %d kad dipilih (%d/%d MP). %d kad dikecualikan kerana sudah berada dalam %s." % [
			deck_name, deck.size(), used_cost, cap, blocked_count, other_name
		]
	else:
		msg = "Auto Deck %s: %d kad dipilih (%d/%d MP)." % [deck_name, deck.size(), used_cost, cap]

	save_game()
	state_changed.emit(UI_HEADER | UI_QUEST | UI_DECK | UI_FUSION)
	return {
		"ok": not deck.is_empty(),
		"msg": msg,
		"count": deck.size(),
		"blocked": blocked_count,
		"cost": used_cost
	}

func _auto_deck_power(card: CardInstance, is_atk: bool) -> int:
	return card.get_current_atk() if is_atk else card.get_current_def()

func _auto_deck_cost(cards: Array) -> int:
	var total := 0
	for c in cards:
		var t: CardData = c.get_template()
		if t:
			total += t.cost
	return total

func _auto_deck_greedy(candidates: Array, cap: int, is_atk: bool, only_faction: int) -> Array:
	var out: Array = []
	var used := 0
	for c in candidates:
		if out.size() >= 5:
			break
		var t: CardData = c.get_template()
		if only_faction != -1 and int(t.faction) != only_faction:
			continue
		if used + t.cost <= cap:
			out.append(c)
			used += t.cost
	return out

func _auto_deck_improve(start: Array, candidates: Array, cap: int, is_atk: bool) -> Array:
	var current := start.duplicate()
	var current_score := _auto_deck_score(current, is_atk)
	var current_cost := _auto_deck_cost(current)
	var guard := 0
	while guard < 64:
		guard += 1
		var best_score := current_score
		var add_card = null
		var swap_out = null
		var swap_in = null
		var pair_out = null
		var pair_a = null
		var pair_b = null
		if current.size() < 5:
			for c in candidates:
				if current.has(c):
					continue
				var cost: int = c.get_template().cost
				if current_cost + cost > cap:
					continue
				var trial := current.duplicate()
				trial.append(c)
				var score := _auto_deck_score(trial, is_atk)
				if score > best_score + 0.001:
					best_score = score
					add_card = c
		for out_card in current:
			var cost_out: int = out_card.get_template().cost
			var without := current.duplicate()
			without.erase(out_card)
			for c in candidates:
				if current.has(c):
					continue
				if current_cost - cost_out + c.get_template().cost > cap:
					continue
				var trial := without.duplicate()
				trial.append(c)
				var score := _auto_deck_score(trial, is_atk)
				if score > best_score + 0.001:
					best_score = score
					swap_out = out_card
					swap_in = c
					add_card = null
		# Tukar ganti 1->2: kad mahal ditanggalkan untuk dua kad lebih murah
		# (perlu untuk deck 3 kad yang optimum sebenarnya 4 kad).
		if add_card == null and swap_in == null and current.size() <= 4:
			for out_card in current:
				var cost_out: int = out_card.get_template().cost
				var without := current.duplicate()
				without.erase(out_card)
				var budget := cap - (current_cost - cost_out)
				var pool: Array = []
				for c in candidates:
					if not current.has(c) and c.get_template().cost <= budget:
						pool.append(c)
						if pool.size() >= 24:
							break
				for i in range(pool.size()):
					var a = pool[i]
					var cost_a: int = a.get_template().cost
					for j in range(i + 1, pool.size()):
						var b = pool[j]
						if cost_a + b.get_template().cost > budget:
							continue
						var trial := without.duplicate()
						trial.append(a)
						trial.append(b)
						var score := _auto_deck_score(trial, is_atk)
						if score > best_score + 0.001:
							best_score = score
							pair_out = out_card
							pair_a = a
							pair_b = b
		if add_card == null and swap_in == null and pair_a == null:
			break
		if pair_a != null:
			current.erase(pair_out)
			current_cost -= pair_out.get_template().cost
			current.append(pair_a)
			current_cost += pair_a.get_template().cost
			current.append(pair_b)
			current_cost += pair_b.get_template().cost
		elif add_card != null:
			current.append(add_card)
			current_cost += add_card.get_template().cost
		else:
			current.erase(swap_out)
			current_cost -= swap_out.get_template().cost
			current.append(swap_in)
			current_cost += swap_in.get_template().cost
		current_score = best_score
	return current

# Anggaran kuasa berkesan deck: kuasa asas + resonansi faksi (10% pada 3 kad,
# 20% pada 5 kad, sama seperti BattleEngine) + nilai jangkaan skill yang
# benar-benar aktif dalam mod ATK/DEF terhadap faksi dominan.
func _auto_deck_score(cards: Array, is_atk: bool) -> float:
	var base_power := 0
	for c in cards:
		base_power += _auto_deck_power(c, is_atk)
	if base_power <= 0:
		return 0.0

	var counts := {
		CardData.Faction.EARTH: 0,
		CardData.Faction.HEAVEN: 0,
		CardData.Faction.HELL: 0
	}
	for c in cards:
		var t: CardData = c.get_template()
		if t and counts.has(t.faction):
			counts[t.faction] += 1

	var dominant: int = CardData.Faction.EARTH
	var dominant_count := -1
	for faction in [CardData.Faction.EARTH, CardData.Faction.HEAVEN, CardData.Faction.HELL]:
		if int(counts[faction]) > dominant_count:
			dominant_count = int(counts[faction])
			dominant = int(faction)

	var synergy := 0.0
	if dominant_count >= 5:
		synergy = float(base_power) * 0.20
	elif dominant_count >= 3:
		synergy = float(base_power) * 0.10

	var skill_value := 0.0
	for c in cards:
		var t: CardData = c.get_template()
		if not t or t.skill_name == "":
			continue
		var power: float = c.get_effective_skill_power()
		var gain := 0.0
		match t.skill_type:
			CardData.SkillType.BOOST_FACTION_ATK:
				if is_atk and int(t.faction) == dominant:
					gain = float(base_power) * power
			CardData.SkillType.BOOST_FACTION_DEF:
				if not is_atk and int(t.faction) == dominant:
					gain = float(base_power) * power
			CardData.SkillType.BOOST_ALL_ATK:
				if is_atk:
					gain = float(base_power) * power
			CardData.SkillType.DIRECT_STRIKE:
				if is_atk:
					gain = float(_auto_deck_power(c, is_atk)) * power
			CardData.SkillType.DEBUFF_FOE_DEF:
				if is_atk:
					gain = float(base_power) * power
		skill_value += gain * t.skill_proc_rate

	return float(base_power) + synergy + skill_value

func _build_temp_cards(card_ids: Array, lv: int) -> Array[CardInstance]:
	var out: Array[CardInstance] = []
	var idx := 0
	for card_id in card_ids:
		var template := get_card_template(str(card_id))
		if not template:
			push_error("Kad musuh tidak dikenali: %s" % str(card_id))
			continue
		var clamped_lv: int = clampi(lv, 1, template.max_level)
		out.append(CardInstance.new("foe_%d" % idx, str(card_id), clamped_lv, 0, 1, false))
		idx += 1
	return out

func refill_ap_bp() -> void:
	ap = max_ap
	bp = max_bp
	ap_regen_anchor = _now_unix()
	bp_regen_anchor = ap_regen_anchor
	save_game()
	state_changed.emit(UI_HEADER | UI_QUEST | UI_ARENA)

func is_quest_unlocked(quest_idx: int) -> bool:
	if quest_idx < 0 or quest_idx >= quests.size():
		return false
	for previous_idx in range(quest_idx):
		var previous_q_id: String = quests[previous_idx]["id"]
		if not quest_cleared.get(previous_q_id, false):
			return false
	return true

func get_latest_unlocked_quest_index() -> int:
	var latest_unlocked := 0
	for quest_idx in range(1, quests.size()):
		if not is_quest_unlocked(quest_idx):
			break
		latest_unlocked = quest_idx
	return latest_unlocked

func _close_current_quest_run() -> Dictionary:
	var q: Dictionary = quests[current_quest_index]
	var q_id: String = q["id"]
	if int(quest_progress.get(q_id, 0)) <= 0:
		return {"ok": false, "msg": "Tiada Adventure aktif untuk ditutup."}
	quest_progress[q_id] = 0
	quest_replay_counts[q_id] = int(quest_replay_counts.get(q_id, 0)) + 1
	return {"ok": true, "quest_title": q["title"]}

func abandon_current_quest() -> Dictionary:
	var result := _close_current_quest_run()
	if not result.get("ok", false):
		return result
	save_game()
	state_changed.emit(UI_QUEST)
	return result

func select_quest(quest_idx: int, confirm_close: bool = false) -> Dictionary:
	if quest_idx < 0 or quest_idx >= quests.size():
		return {"ok": false, "msg": "Quest tidak sah."}
	if not is_quest_unlocked(quest_idx):
		return {"ok": false, "msg": "Quest ini terkunci. Selesaikan stage sebelumnya dahulu."}
	if quest_idx == current_quest_index:
		return {"ok": true}

	var current_q_id: String = quests[current_quest_index]["id"]
	if int(quest_progress.get(current_q_id, 0)) > 0:
		if not confirm_close:
			return {
				"ok": false,
				"requires_confirmation": true,
				"msg": "Adventure belum selesai. Tutup dan buang progresnya?"
			}
		_close_current_quest_run()

	current_quest_index = quest_idx
	save_game()
	state_changed.emit(UI_QUEST)
	return {"ok": true, "msg": "Adventure ditukar."}

func proceed_quest(quest_idx: int) -> Dictionary:
	if quest_idx < 0 or quest_idx >= quests.size():
		return {"ok": false, "msg": "Quest tidak sah."}
	if not is_quest_unlocked(quest_idx):
		return {"ok": false, "msg": "Quest ini terkunci. Selesaikan stage sebelumnya dahulu."}

	var q: Dictionary = quests[quest_idx]
	var q_id: String = q["id"]
	var ap_cost: int = q["ap_cost"]

	if ap < ap_cost:
		return {"ok": false, "msg": "AP tidak mencukupi! Perlukan %d AP." % ap_cost}

	var reward_multiplier := 0.5 if int(quest_replay_counts.get(q_id, 0)) > 0 else 1.0
	ap -= ap_cost
	var old_prgs: int = int(quest_progress.get(q_id, 0))
	var step: int = int(q["progress_step"])
	var new_prgs: int = mini(100, old_prgs + step)
	quest_progress[q_id] = new_prgs

	var exp_gained := int(round(int(q["exp_gain"]) * reward_multiplier))
	var gil_gained := int(round(randi_range(int(q["gil_min"]), int(q["gil_max"])) * reward_multiplier))
	var fp_gained := int(round(int(q.get("friend_pts_gain", 15)) * reward_multiplier))
	gil += gil_gained
	friend_pts += fp_gained

	var event_type := "MARCH"
	var event_detail := "Mara ke hadapan dalam %s... (+%d FP)" % [q["title"], fp_gained]
	var battle_res: Dictionary = {}

	# Setiap kali progres mencecah 100% boss mesti dicetuskan — termasuk save
	# yang sudah 100% tetapi belum clear (dahulu AP terbakar tanpa jalan untuk
	# menamatkan stage). Selepas tewas progres diundur ke 85%, jadi ini tidak
	# berulang tanpa had.
	if new_prgs >= 100:
		event_type = "BOSS_BATTLE"
		var first_clear := not bool(quest_cleared.get(q_id, false))
		var b_cards := _build_temp_cards(q.get("boss_card_ids", []), int(q.get("boss_card_level", 10)))
		battle_res = BattleEngine.simulate_battle(
			get_deck_cards(true),
			true,
			q["boss_name"],
			q["boss_faction"],
			int(q["boss_atk"]),
			int(q["boss_def"]),
			b_cards
		)
		if battle_res["victory"]:
			var bonus_gil := int(round(600 * (quest_idx + 1) * reward_multiplier))
			gil += bonus_gil
			quest_cleared[q_id] = true
			var reward_details: Array[String] = ["Bonus +%d Gil" % bonus_gil]
			if first_clear:
				unallocated_mp += MP_FIRST_CLEAR_BONUS
				reward_details.append("+%d MP" % MP_FIRST_CLEAR_BONUS)
			if randf() < reward_multiplier:
				var pool: Array = q["drop_pool"]
				var reward_id: String = pool[randi() % pool.size()]
				var tpl := get_card_template(reward_id)
				send_to_gift_box("CARD", reward_id, "Boss Clear: %s" % q["boss_name"])
				reward_details.append("[%s]" % tpl.card_name)
			if randf() < reward_multiplier:
				send_to_gift_box("TICKET", 1, "Stage Clear: %s" % q["title"])
				reward_details.append("1 Rare Ticket")
			quest_progress[q_id] = 0
			quest_replay_counts[q_id] = int(quest_replay_counts.get(q_id, 0)) + 1
			event_detail = "BOSS DEFEATED! Menewaskan %s (%d vs %d)! %s dihantar/ditambah." % [
				q["boss_name"], battle_res["player_final"], battle_res["enemy_final"],
				", ".join(reward_details)
			]
		else:
			quest_progress[q_id] = 85
			event_detail = "BOSS DEFEAT! Tewas kepada %s (%d vs %d). PRGS undur ke 85%%!" % [
				q["boss_name"], battle_res["player_final"], battle_res["enemy_final"]
			]
		battle_finished.emit(battle_res)
	else:
		var roll := randf()
		if roll < 0.34:
			event_type = "ENEMY_BATTLE"
			var e_cards := _build_temp_cards(q.get("enemy_card_ids", []), int(q.get("enemy_card_level", 5)))
			battle_res = BattleEngine.simulate_battle(
				get_deck_cards(true),
				true,
				q["enemy_name"],
				q["enemy_faction"],
				int(q["enemy_atk"]),
				int(q["enemy_def"]),
				e_cards
			)
			if battle_res["victory"]:
				var extra_gil := int(round(gil_gained * 0.75))
				gil += extra_gil
				event_detail = "ENEMY SLAIN! Menumpaskan %s (%d vs %d)! Bonus +%d Gil." % [
					q["enemy_name"], battle_res["player_final"], battle_res["enemy_final"], extra_gil
				]
			else:
				event_detail = "AMBUSHED! Gagal menumpaskan %s (%d vs %d)." % [
					q["enemy_name"], battle_res["player_final"], battle_res["enemy_final"]
				]
			battle_finished.emit(battle_res)
		elif roll < 0.34 + 0.30 * reward_multiplier:
			event_type = "TREASURE_CARD"
			var pool: Array = q["drop_pool"]
			var cid: String = pool[randi() % pool.size()]
			var tpl := get_card_template(cid)
			send_to_gift_box("CARD", cid, "Quest Chest (%s)" % q["title"])
			event_detail = "TREASURE CHEST! Kad [%s] dihantar ke Gift Box!" % tpl.card_name
		elif roll < 0.34 + 0.30 * reward_multiplier + 0.14 * reward_multiplier:
			event_type = "RELIC"
			var relic: String = q["relic_name"]
			relics_found[relic] = int(relics_found.get(relic, 0)) + 1
			event_detail = "HIDDEN TREASURE! Menemui relik: %s (Jumlah: %d)" % [relic, relics_found[relic]]
			if relics_found[relic] == 3 and randf() < reward_multiplier:
				send_to_gift_box("CARD", "mat_kujata", "Relic Set x3: %s" % relic)
				event_detail += " -> Bonus Set x3 [King Kujata] dihantar ke Gift Box!"

	var lv_info := _grant_player_exp(exp_gained)
	save_game()
	state_changed.emit(UI_HEADER | UI_QUEST | UI_ARENA | UI_DECK | UI_GACHA | UI_GIFT)

	return {
		"ok": true,
		"event_type": event_type,
		"detail": event_detail,
		"exp_gained": exp_gained,
		"gil_gained": gil_gained,
		"reward_multiplier": reward_multiplier,
		"battle_res": battle_res,
		"leveled_up": lv_info["leveled_up"]
	}

func rival_duel_power(r: Dictionary) -> Dictionary:
	# Kuasa yang benar-benar digunakan dalam duel: ATK/DEF efektif rival jika
	# ditetapkan, jika tidak jumlah kadnya. Panel Arena dan fight_rival guna
	# sumber yang sama supaya angka yang dipaparkan tidak bercanggah.
	var cards := _build_temp_cards(r["card_ids"], int(r["card_level"]))
	var card_atk := 0
	var card_def := 0
	for inst in cards:
		card_atk += inst.get_current_atk()
		card_def += inst.get_current_def()
	return {
		"cards": cards,
		"atk": int(r.get("enemy_atk", card_atk)),
		"def": int(r.get("enemy_def", card_def)),
	}

func fight_rival(rival_idx: int, player_attacks: bool) -> Dictionary:
	if rival_idx < 0 or rival_idx >= rivals.size():
		return {"ok": false, "msg": "Rival tidak sah."}

	var r: Dictionary = rivals[rival_idx]
	var bp_cost: int = int(r["bp_cost"])
	if bp < bp_cost:
		return {"ok": false, "msg": "BP tidak mencukupi! Perlukan %d BP." % bp_cost}

	bp -= bp_cost

	var duel := rival_duel_power(r)
	var enemy_cards: Array[CardInstance] = duel["cards"]
	var e_atk: int = int(duel["atk"])
	var e_def: int = int(duel["def"])

	var my_cards := get_deck_cards(player_attacks)
	var res := BattleEngine.simulate_battle(
		my_cards,
		player_attacks,
		r["name"],
		r["faction"],
		e_atk,
		e_def,
		enemy_cards
	)

	var summary := ""
	if res["victory"]:
		battle_wins += 1
		var rgil: int = int(r["reward_gil"])
		var rexp: int = int(r["reward_exp"])
		var rtic: int = int(r.get("reward_tickets", 0))
		gil += rgil
		friend_pts += 50
		if rtic > 0:
			send_to_gift_box("TICKET", rtic, "Arena Victory: %s" % r["name"])
		_grant_player_exp(rexp)
		summary = "MENANG DUEL vs %s! (+%d Gil, +%d EXP, +50 FP)" % [r["name"], rgil, rexp]
	else:
		battle_losses += 1
		summary = "KALAH DUEL vs %s." % r["name"]

	save_game()
	state_changed.emit(UI_HEADER | UI_ARENA | UI_DECK | UI_GACHA | UI_GIFT)
	battle_finished.emit(res)
	return {"ok": true, "summary": summary, "battle_res": res}

func execute_enhance(base_uid: String, material_uids: Array[String]) -> Dictionary:
	var base_card := find_card(base_uid)
	if not base_card:
		return {"ok": false, "msg": "Base card tidak dijumpai."}

	var mats: Array[CardInstance] = []
	for m_uid in material_uids:
		if m_uid == base_uid:
			continue
		var c := find_card(m_uid)
		if c and not c.locked and not atk_deck.has(m_uid) and not def_deck.has(m_uid):
			mats.append(c)

	var prev := CardFusionController.preview_enhance(base_card, mats)
	if not prev.get("valid", false):
		return {"ok": false, "msg": prev.get("reason", "Gagal Enhance.")}

	var cost: int = prev["gil_cost"]
	if gil < cost:
		return {"ok": false, "msg": "Gil tidak mencukupi! Perlukan %d Gil." % cost}

	gil -= cost
	base_card.level = prev["new_level"]
	base_card.exp = prev["new_exp"]
	_record_archive(base_card)

	for m in mats:
		inventory.erase(m)

	save_game()
	state_changed.emit(UI_HEADER | UI_QUEST | UI_DECK | UI_FUSION | UI_GACHA | UI_GIFT)
	return {
		"ok": true,
		"msg": "ENHANCE BERJAYA! %s naik ke Lv.%d/%d (+%d EXP)" % [
			base_card.get_template().card_name,
			base_card.level,
			base_card.get_max_level(),
			prev["total_exp"]
		]
	}

func execute_evolve(base_uid: String, partner_uid: String) -> Dictionary:
	var base_card := find_card(base_uid)
	var partner_card := find_card(partner_uid)
	if not base_card or not partner_card:
		return {"ok": false, "msg": "Pilih 2 kad untuk Evolve."}
	if base_card.locked:
		return {"ok": false, "msg": "Kad base sedang dikunci."}
	if partner_card.locked or atk_deck.has(partner_uid) or def_deck.has(partner_uid):
		return {"ok": false, "msg": "Kad pasangan sedang dikunci atau berada dalam Deck."}

	var prev := CardFusionController.preview_evolve(base_card, partner_card)
	if not prev.get("valid", false):
		return {"ok": false, "msg": prev.get("reason", "Gagal Evolve.")}

	var cost: int = prev["gil_cost"]
	if gil < cost:
		return {"ok": false, "msg": "Gil tidak mencukupi! Perlukan %d Gil." % cost}

	var next_tpl: CardData = prev["next_template"]
	gil -= cost

	var was_in_atk := atk_deck.has(base_uid)
	var was_in_def := def_deck.has(base_uid)
	atk_deck.erase(base_uid)
	def_deck.erase(base_uid)
	inventory.erase(base_card)
	inventory.erase(partner_card)

	var evolved := add_card(next_tpl.card_id, 1)
	evolved.bonus_atk = int(prev["inherit_bonus_atk"])
	evolved.bonus_def = int(prev["inherit_bonus_def"])
	if was_in_atk and get_deck_total_cost(true) + next_tpl.cost <= atk_mp:
		atk_deck.append(evolved.uid)
	if was_in_def and get_deck_total_cost(false) + next_tpl.cost <= def_mp:
		def_deck.append(evolved.uid)

	save_game()
	state_changed.emit(UI_HEADER | UI_QUEST | UI_DECK | UI_FUSION | UI_GACHA | UI_GIFT)
	return {
		"ok": true,
		"msg": "CARD EVOLVED! Terhasil %s (ATK %d / DEF %d)" % [
			next_tpl.card_name,
			evolved.get_current_atk(),
			evolved.get_current_def()
		],
		"evolved_uid": evolved.uid
	}

func find_card(uid: String) -> CardInstance:
	for c in inventory:
		if c.uid == uid:
			return c
	return null

func is_in_any_deck(uid: String) -> bool:
	return atk_deck.has(uid) or def_deck.has(uid)

func toggle_lock(uid: String) -> void:
	var c := find_card(uid)
	if c:
		c.locked = not c.locked
		save_game()
		state_changed.emit(UI_DECK | UI_FUSION)

func set_music_muted(muted: bool) -> void:
	if music_muted == muted:
		return
	music_muted = muted
	if is_instance_valid(AudioManager):
		AudioManager.apply_mute_settings()
	save_game()

func set_sfx_muted(muted: bool) -> void:
	if sfx_muted == muted:
		return
	sfx_muted = muted
	if is_instance_valid(AudioManager):
		AudioManager.apply_mute_settings()
	save_game()

func reset_starter_data() -> void:
	_loaded_from_backup = false
	player_level = 1
	player_exp = 0
	ap = 20
	max_ap = 20
	bp = 5
	max_bp = 5
	gil = 15000
	friend_pts = 1000
	rare_tickets = 3
	atk_mp = 20
	def_mp = 20
	unallocated_mp = 3
	battle_wins = 0
	battle_losses = 0

	var now := _now_unix()
	ap_regen_anchor = now
	bp_regen_anchor = now

	atk_deck.clear()
	def_deck.clear()
	current_quest_index = 0
	quest_progress.clear()
	quest_cleared.clear()
	quest_replay_counts.clear()
	relics_found.clear()
	gift_box.clear()
	_gift_counter = 1

	inventory.clear()
	archive_discovered.clear()
	archive_max_lv.clear()
	_uid_counter = 1000

	var c1 := add_card("arth_1", 1)
	add_card("arth_1", 1)
	var c2 := add_card("jackal_1", 1)
	add_card("jackal_1", 1)
	var c3 := add_card("seraph_1", 1)
	add_card("mat_slime", 1)
	add_card("mat_slime", 1)
	add_card("mat_kujata", 1)

	atk_deck.append(c1.uid)
	atk_deck.append(c2.uid)
	def_deck.append(c3.uid)

	send_to_gift_box("TICKET", 2, "Welcome Knight Login Bonus")
	send_to_gift_box("CARD", "mat_kujata", "Starter Enhancement Gift")
	send_to_gift_box("GIL", 3000, "Starter Treasury Grant")

	save_game()
	state_changed.emit(UI_ALL)

func save_game() -> void:
	var inv_arr := []
	for c in inventory:
		inv_arr.append(c.to_dict())
	var payload := {
		"save_version": SAVE_VERSION,
		"player_level": player_level,
		"player_exp": player_exp,
		"ap": ap,
		"max_ap": max_ap,
		"bp": bp,
		"max_bp": max_bp,
		"ap_regen_anchor": ap_regen_anchor,
		"bp_regen_anchor": bp_regen_anchor,
		"gil": gil,
		"friend_pts": friend_pts,
		"rare_tickets": rare_tickets,
		"atk_mp": atk_mp,
		"def_mp": def_mp,
		"unallocated_mp": unallocated_mp,
		"battle_wins": battle_wins,
		"battle_losses": battle_losses,
		"music_muted": music_muted,
		"sfx_muted": sfx_muted,
		"atk_deck": atk_deck,
		"def_deck": def_deck,
		"current_quest_index": current_quest_index,
		"quest_progress": quest_progress,
		"quest_cleared": quest_cleared,
		"quest_replay_counts": quest_replay_counts,
		"relics_found": relics_found,
		"gift_box": gift_box,
		"gift_counter": _gift_counter,
		"uid_counter": _uid_counter,
		"inventory": inv_arr,
		"archive_discovered": archive_discovered,
		"archive_max_lv": archive_max_lv
	}
	var f := FileAccess.open(SAVE_TEMP_PATH, FileAccess.WRITE)
	if f == null:
		push_error("Gagal membuka fail sementara save: %s (%s)" % [
			SAVE_TEMP_PATH, error_string(FileAccess.get_open_error())
		])
		return
	f.store_string(JSON.stringify(payload, "\t"))
	f.flush()
	var save_error := f.get_error()
	f.close()
	if save_error != OK:
		push_error("Gagal menulis fail sementara save: %s (%s)" % [
			SAVE_TEMP_PATH, error_string(save_error)
		])
		return

	var save_absolute := ProjectSettings.globalize_path(SAVE_PATH)
	var temp_absolute := ProjectSettings.globalize_path(SAVE_TEMP_PATH)
	var backup_absolute := ProjectSettings.globalize_path(SAVE_BACKUP_PATH)
	var rollback_absolute := ProjectSettings.globalize_path(SAVE_ROLLBACK_PATH)
	var previous_save_path := SAVE_BACKUP_PATH if not _loaded_from_backup else SAVE_ROLLBACK_PATH
	var previous_save_absolute := backup_absolute if not _loaded_from_backup else rollback_absolute
	var had_previous_save := FileAccess.file_exists(SAVE_PATH)

	if had_previous_save:
		if FileAccess.file_exists(previous_save_path):
			var remove_error := DirAccess.remove_absolute(previous_save_absolute)
			if remove_error != OK:
				push_error("Gagal menyediakan sandaran save: %s (%s)" % [
					previous_save_path, error_string(remove_error)
				])
				return
		var move_error := DirAccess.rename_absolute(save_absolute, previous_save_absolute)
		if move_error != OK:
			push_error("Gagal mengalihkan save lama ke sandaran: %s (%s)" % [
				previous_save_path, error_string(move_error)
			])
			return

	var install_error := DirAccess.rename_absolute(temp_absolute, save_absolute)
	if install_error != OK:
		push_error("Gagal memasang save baharu: %s (%s)" % [
			SAVE_PATH, error_string(install_error)
		])
		if had_previous_save:
			var restore_error := DirAccess.rename_absolute(previous_save_absolute, save_absolute)
			if restore_error != OK:
				push_error("Gagal memulihkan save lama daripada sandaran: %s (%s)" % [
					previous_save_path, error_string(restore_error)
				])
		return

	if _loaded_from_backup and had_previous_save and FileAccess.file_exists(SAVE_ROLLBACK_PATH):
		var cleanup_error := DirAccess.remove_absolute(rollback_absolute)
		if cleanup_error != OK:
			push_warning("Fail rollback lama tidak dapat dibuang: %s (%s)" % [
				SAVE_ROLLBACK_PATH, error_string(cleanup_error)
			])
	_loaded_from_backup = false

func _sanitize_int(value: Variant, minimum: int, maximum: int, default_value: int) -> int:
	var number := default_value
	match typeof(value):
		TYPE_INT:
			number = int(value)
		TYPE_FLOAT:
			if is_finite(value):
				number = int(floor(float(value)))
		TYPE_STRING:
			var text: String = value
			if text.is_valid_int():
				number = text.to_int()
	return clampi(number, minimum, maximum)

func _sanitize_int_field(data: Dictionary, key: String, minimum: int, maximum: int, default_value: int) -> bool:
	var had_key := data.has(key)
	var raw: Variant = data.get(key, default_value)
	var cleaned := _sanitize_int(raw, minimum, maximum, default_value)
	data[key] = cleaned
	if not had_key:
		return true
	if typeof(raw) == TYPE_INT:
		return int(raw) != cleaned
	if typeof(raw) == TYPE_FLOAT:
		return not is_finite(raw) or floor(raw) != raw or int(raw) != cleaned
	return true

func _sanitize_bool(value: Variant, default_value: bool = false) -> bool:
	if typeof(value) == TYPE_BOOL:
		return value
	return default_value

func _sanitize_bool_field(data: Dictionary, key: String, default_value: bool) -> bool:
	var had_key := data.has(key)
	var raw: Variant = data.get(key, default_value)
	var cleaned := _sanitize_bool(raw, default_value)
	data[key] = cleaned
	if not had_key:
		return true
	return typeof(raw) != TYPE_BOOL or raw != cleaned

func _sanitize_int_map(raw: Variant, allowed_keys: Dictionary, minimum: int, maximum: int) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var source: Dictionary = raw
	for key in source:
		var key_text := str(key)
		if not allowed_keys.is_empty() and not allowed_keys.has(key_text):
			continue
		out[key_text] = _sanitize_int(source[key], minimum, maximum, 0)
	return out

func _sanitize_bool_map(raw: Variant, allowed_keys: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var source: Dictionary = raw
	for key in source:
		var key_text := str(key)
		if not allowed_keys.is_empty() and not allowed_keys.has(key_text):
			continue
		out[key_text] = _sanitize_bool(source[key])
	return out

func _sanitize_map_changed(before: Variant, after: Dictionary) -> bool:
	return typeof(before) != TYPE_DICTIONARY or before != after

func _sanitize_deck(deck_data: Variant, known_cards: Dictionary, mp_capacity: int) -> Array[String]:
	var out: Array[String] = []
	if typeof(deck_data) != TYPE_ARRAY:
		return out
	var total_cost := 0
	for uid_value in deck_data:
		if out.size() >= 5:
			break
		var uid := str(uid_value)
		if uid.is_empty() or out.has(uid) or not known_cards.has(uid):
			continue
		var template: CardData = known_cards[uid]
		if template.is_material:
			continue
		if total_cost + template.cost > mp_capacity:
			continue
		out.append(uid)
		total_cost += template.cost
	return out

func _sanitize_deck_changed(before: Variant, after: Array[String]) -> bool:
	if typeof(before) != TYPE_ARRAY:
		return true
	var before_array: Array = before
	if before_array.size() != after.size():
		return true
	for i in range(after.size()):
		if str(before_array[i]) != after[i]:
			return true
	return false

func _sanitize_save_payload(data: Dictionary) -> Dictionary:
	var warnings: Array[String] = []
	var repaired := false
	var source_version := int(data.get("save_version", 0))

	var scalar_defaults := {
		"player_level": Vector3i(1, 1000000, 1),
		"player_exp": Vector3i(0, 2147483647, 0),
		"ap": Vector3i(0, 2147483647, 20),
		"max_ap": Vector3i(1, 2147483647, 20),
		"bp": Vector3i(0, 2147483647, 5),
		"max_bp": Vector3i(1, 2147483647, 5),
		"gil": Vector3i(0, 2147483647, 15000),
		"friend_pts": Vector3i(0, 2147483647, 1000),
		"rare_tickets": Vector3i(0, 2147483647, 3),
		"atk_mp": Vector3i(0, 2147483647, 20),
		"def_mp": Vector3i(0, 2147483647, 20),
		"unallocated_mp": Vector3i(0, 2147483647, 3),
		"battle_wins": Vector3i(0, 2147483647, 0),
		"battle_losses": Vector3i(0, 2147483647, 0),
		"gift_counter": Vector3i(0, 2147483647, 1),
		"uid_counter": Vector3i(0, 2147483647, 1000),
		"ap_regen_anchor": Vector3i(0, 2147483647, 0),
		"bp_regen_anchor": Vector3i(0, 2147483647, 0)
	}
	for key in scalar_defaults:
		var spec: Vector3i = scalar_defaults[key]
		if _sanitize_int_field(data, str(key), spec.x, spec.y, spec.z):
			repaired = true

	if int(data["ap"]) > int(data["max_ap"]):
		data["ap"] = int(data["max_ap"])
		repaired = true
	if int(data["bp"]) > int(data["max_bp"]):
		data["bp"] = int(data["max_bp"])
		repaired = true

	if _sanitize_bool_field(data, "music_muted", false):
		repaired = true
	if _sanitize_bool_field(data, "sfx_muted", false):
		repaired = true

	var quest_keys: Dictionary = {}
	for q in quests:
		quest_keys[str(q["id"])] = true
	var card_keys: Dictionary = {}
	for card_id in templates:
		card_keys[str(card_id)] = true

	var known_cards: Dictionary = {}
	var inventory_out: Array = []
	var inventory_raw: Variant = data.get("inventory", [])
	if typeof(inventory_raw) != TYPE_ARRAY:
		repaired = true
		warnings.append("inventory bukan senarai; koleksi kad dikosongkan.")
	else:
		for item in inventory_raw:
			if typeof(item) != TYPE_DICTIONARY:
				repaired = true
				continue
			var item_dict: Dictionary = item
			var uid := str(item_dict.get("uid", ""))
			var card_id := str(item_dict.get("card_id", ""))
			var template := get_card_template(card_id)
			if uid.is_empty() or not template or known_cards.has(uid):
				repaired = true
				continue
			var locked := _sanitize_bool(item_dict.get("locked", false))
			if item_dict.has("locked") and typeof(item_dict["locked"]) != TYPE_BOOL:
				repaired = true
			inventory_out.append({
				"uid": uid,
				"card_id": card_id,
				"level": _sanitize_int(item_dict.get("level", 1), 1, template.max_level, 1),
				"exp": _sanitize_int(item_dict.get("exp", 0), 0, 2147483647, 0),
				"skill_level": _sanitize_int(item_dict.get("skill_level", 1), 1, 2147483647, 1),
				"locked": locked,
				"bonus_atk": _sanitize_int(item_dict.get("bonus_atk", 0), 0, 2147483647, 0),
				"bonus_def": _sanitize_int(item_dict.get("bonus_def", 0), 0, 2147483647, 0)
			})
			known_cards[uid] = template
	data["inventory"] = inventory_out

	var gifts_out: Array = []
	var gifts_raw: Variant = data.get("gift_box", [])
	if typeof(gifts_raw) != TYPE_ARRAY:
		repaired = true
		warnings.append("gift_box bukan senarai; Gift Box dikosongkan.")
	else:
		var gift_index := 0
		for gift in gifts_raw:
			gift_index += 1
			if typeof(gift) != TYPE_DICTIONARY:
				repaired = true
				continue
			var gift_dict: Dictionary = gift
			var gtype := str(gift_dict.get("type", ""))
			var value: Variant = gift_dict.get("value", "")
			var value_ok := false
			match gtype:
				"CARD":
					value_ok = get_card_template(str(value)) != null
				"GIL", "TICKET", "FRIEND_PTS":
					value_ok = typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT
					if typeof(value) == TYPE_STRING and str(value).is_valid_int():
						value_ok = true
				_:
					value_ok = false
			if not value_ok:
				repaired = true
				continue
			var gift_id := str(gift_dict.get("id", ""))
			if gift_id.is_empty():
				gift_id = "gift_recovered_%d" % gift_index
				repaired = true
			gifts_out.append({
				"id": gift_id,
				"type": gtype,
				"value": str(value) if gtype == "CARD" else _sanitize_int(value, 0, 2147483647, 0),
				"source": str(gift_dict.get("source", "System"))
			})
	if gifts_out.size() > GIFT_BOX_MAX:
		gifts_out.resize(GIFT_BOX_MAX)
		repaired = true
		warnings.append("Gift Box melebihi %d hadiah; hadiah tertua digugurkan." % GIFT_BOX_MAX)
	data["gift_box"] = gifts_out

	var progress_before: Variant = data.get("quest_progress", {})
	var cleared_before: Variant = data.get("quest_cleared", {})
	var replay_before: Variant = data.get("quest_replay_counts", {})
	var relics_before: Variant = data.get("relics_found", {})
	var discovered_before: Variant = data.get("archive_discovered", {})
	var maxed_before: Variant = data.get("archive_max_lv", {})

	var progress := _sanitize_int_map(progress_before, quest_keys, 0, 100)
	var cleared := _sanitize_bool_map(cleared_before, quest_keys)
	var replay := _sanitize_int_map(replay_before, quest_keys, 0, 2147483647)
	var relics := _sanitize_int_map(relics_before, {}, 0, 2147483647)
	var discovered := _sanitize_bool_map(discovered_before, card_keys)
	var maxed := _sanitize_bool_map(maxed_before, card_keys)
	data["quest_progress"] = progress
	data["quest_cleared"] = cleared
	data["quest_replay_counts"] = replay
	data["relics_found"] = relics
	data["archive_discovered"] = discovered
	data["archive_max_lv"] = maxed

	if _sanitize_map_changed(progress_before, progress):
		repaired = true
	if _sanitize_map_changed(cleared_before, cleared):
		repaired = true
	if _sanitize_map_changed(replay_before, replay):
		repaired = true
	if _sanitize_map_changed(relics_before, relics):
		repaired = true
	if _sanitize_map_changed(discovered_before, discovered):
		repaired = true
	if _sanitize_map_changed(maxed_before, maxed):
		repaired = true

	for q in quests:
		var q_id: String = str(q["id"])
		var q_progress := int(progress.get(q_id, 0))
		if bool(cleared.get(q_id, false)):
			var bumped := maxi(1, int(replay.get(q_id, 0)))
			if int(replay.get(q_id, 0)) != bumped:
				replay[q_id] = bumped
				repaired = true
			if q_progress >= 100:
				progress[q_id] = 0
				repaired = true
		elif q_progress >= 100:
			progress[q_id] = 99
			repaired = true

	for card_id in maxed.keys():
		if not bool(discovered.get(card_id, false)):
			maxed.erase(card_id)
			repaired = true

	var atk_raw: Variant = data.get("atk_deck", [])
	var def_raw: Variant = data.get("def_deck", [])
	var atk_clean := _sanitize_deck(atk_raw, known_cards, int(data["atk_mp"]))
	var def_clean := _sanitize_deck(def_raw, known_cards, int(data["def_mp"]))
	var overlap_found := false
	for uid in def_clean.duplicate():
		if atk_clean.has(uid):
			def_clean.erase(uid)
			overlap_found = true
	if overlap_found:
		repaired = true
		warnings.append("Kad yang sama dalam ATK dan DEF Deck dibuang dari DEF Deck.")
	if _sanitize_deck_changed(atk_raw, atk_clean):
		repaired = true
	if _sanitize_deck_changed(def_raw, def_clean):
		repaired = true
	data["atk_deck"] = atk_clean
	data["def_deck"] = def_clean

	var quest_index := _sanitize_int(
		data.get("current_quest_index", 0), 0, maxi(0, quests.size() - 1), 0
	)
	var unlocked_index := 0
	for i in range(quests.size()):
		if i > 0 and not bool(cleared.get(str(quests[i - 1]["id"]), false)):
			break
		unlocked_index = i
	if quest_index > unlocked_index:
		quest_index = unlocked_index
		repaired = true
	data["current_quest_index"] = quest_index

	var highest_uid := 0
	for uid in known_cards:
		var suffix := str(uid).trim_prefix("card_")
		if suffix.is_valid_int():
			highest_uid = maxi(highest_uid, suffix.to_int())
	if highest_uid > int(data["uid_counter"]):
		data["uid_counter"] = highest_uid
		repaired = true

	var highest_gift := 0
	for gift in gifts_out:
		var gift_suffix := str(gift["id"]).trim_prefix("gift_")
		if gift_suffix.is_valid_int():
			highest_gift = maxi(highest_gift, gift_suffix.to_int())
	if highest_gift > int(data["gift_counter"]):
		data["gift_counter"] = highest_gift
		repaired = true

	if repaired:
		warnings.append("Save dibaiki secara automatik.")
	data["save_version"] = SAVE_VERSION
	return {"ok": true, "repaired": repaired, "warnings": warnings, "version": source_version}

func load_game() -> bool:
	_loaded_from_backup = false
	if FileAccess.file_exists(SAVE_PATH) and _load_game_from_path(SAVE_PATH):
		return true
	if FileAccess.file_exists(SAVE_BACKUP_PATH) and _load_game_from_path(SAVE_BACKUP_PATH):
		_loaded_from_backup = true
		push_warning("Save utama tidak dapat digunakan; state dipulihkan daripada sandaran.")
		return true
	return false

func _load_game_from_path(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if not f:
		push_error("Gagal membuka save untuk dibaca: %s (%s)" % [
			path, error_string(FileAccess.get_open_error())
		])
		return false
	var parser := JSON.new()
	var parse_error := parser.parse(f.get_as_text())
	f.close()
	if parse_error != OK:
		push_error("Save JSON tidak sah pada %s, baris %d: %s" % [
			path, parser.get_error_line(), parser.get_error_message()
		])
		return false
	var parsed_value: Variant = parser.data
	if typeof(parsed_value) != TYPE_DICTIONARY:
		push_error("Save tidak sah: data utama bukan Dictionary (%s)." % path)
		return false
	var parsed: Dictionary = parsed_value
	var sanitized := _sanitize_save_payload(parsed)
	if not sanitized.get("ok", false):
		push_error("Save tidak dapat dipulihkan: %s" % path)
		return false
	for warning in sanitized.get("warnings", []):
		push_warning("Save %s: %s" % [path, warning])
	var source_version := int(sanitized.get("version", 0))
	if source_version < SAVE_VERSION:
		push_warning("Save %s dimigrasi daripada versi %d ke %d." % [path, source_version, SAVE_VERSION])
	elif source_version > SAVE_VERSION:
		push_warning("Save %s daripada versi lebih baharu (%d); dimuatkan dengan selamat." % [path, source_version, SAVE_VERSION])

	player_level = int(parsed.get("player_level", 1))
	player_exp = int(parsed.get("player_exp", 0))
	ap = int(parsed.get("ap", 20))
	max_ap = int(parsed.get("max_ap", 20))
	bp = int(parsed.get("bp", 5))
	max_bp = int(parsed.get("max_bp", 5))
	ap_regen_anchor = int(parsed.get("ap_regen_anchor", 0))
	bp_regen_anchor = int(parsed.get("bp_regen_anchor", 0))
	gil = int(parsed.get("gil", 15000))
	friend_pts = int(parsed.get("friend_pts", 1000))
	rare_tickets = int(parsed.get("rare_tickets", 3))
	atk_mp = int(parsed.get("atk_mp", 20))
	def_mp = int(parsed.get("def_mp", 20))
	unallocated_mp = int(parsed.get("unallocated_mp", 3))
	battle_wins = int(parsed.get("battle_wins", 0))
	battle_losses = int(parsed.get("battle_losses", 0))
	music_muted = bool(parsed.get("music_muted", false))
	sfx_muted = bool(parsed.get("sfx_muted", false))
	current_quest_index = int(parsed.get("current_quest_index", 0))
	quest_progress = parsed.get("quest_progress", {})
	quest_cleared = parsed.get("quest_cleared", {})
	quest_replay_counts = parsed.get("quest_replay_counts", {})
	for q in quests:
		var q_id: String = q["id"]
		if quest_cleared.get(q_id, false):
			quest_replay_counts[q_id] = maxi(1, int(quest_replay_counts.get(q_id, 0)))
			if int(quest_progress.get(q_id, 0)) >= 100:
				quest_progress[q_id] = 0
	if not is_quest_unlocked(current_quest_index):
		current_quest_index = get_latest_unlocked_quest_index()
	relics_found = parsed.get("relics_found", {})
	_gift_counter = int(parsed.get("gift_counter", 1))
	_uid_counter = int(parsed.get("uid_counter", 1000))
	archive_discovered = parsed.get("archive_discovered", {})
	archive_max_lv = parsed.get("archive_max_lv", {})

	gift_box.clear()
	for g in parsed.get("gift_box", []):
		if typeof(g) == TYPE_DICTIONARY:
			gift_box.append(g)

	inventory.clear()
	for item in parsed.get("inventory", []):
		if typeof(item) == TYPE_DICTIONARY:
			var inst := CardInstance.from_dict(item)
			if get_card_template(inst.card_id) != null:
				inventory.append(inst)

	if is_instance_valid(AudioManager):
		AudioManager.apply_mute_settings()

	atk_deck.clear()
	for uid in parsed.get("atk_deck", []):
		if find_card(str(uid)) != null:
			atk_deck.append(str(uid))

	def_deck.clear()
	for uid in parsed.get("def_deck", []):
		if find_card(str(uid)) != null:
			def_deck.append(str(uid))

	return true
