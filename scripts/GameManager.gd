extends Node

signal state_changed
signal level_up_triggered(new_level: int, bonus_mp: int)
signal battle_finished(result: Dictionary)

const SAVE_PATH := "user://deity_wars_save_cyber_v3.json"

var templates: Dictionary = {}
var quests: Array[Dictionary] = []
var rivals: Array[Dictionary] = []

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
var relics_found: Dictionary = {}

var gift_box: Array[Dictionary] = []
var _gift_counter: int = 1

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

func get_card_template(card_id: String) -> CardData:
	return templates.get(card_id, null)

func get_exp_to_next_player_level() -> int:
	return 40 + (player_level - 1) * 25

func generate_uid() -> String:
	_uid_counter += 1
	return "card_%d" % _uid_counter

func add_card(card_id: String, level: int = 1) -> CardInstance:
	var inst := CardInstance.new(generate_uid(), card_id, level, 0, 1, false)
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

func claim_gift(gift_id: String) -> Dictionary:
	for i in range(gift_box.size()):
		var g: Dictionary = gift_box[i]
		if g.get("id", "") == gift_id:
			var msg := _apply_gift_reward(g)
			gift_box.remove_at(i)
			save_game()
			state_changed.emit()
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
	state_changed.emit()
	return {"ok": true, "msg": "Berjaya menuntut kesemua %d hadiah dari Gift Box!" % count}

func _apply_gift_reward(g: Dictionary) -> String:
	var gtype: String = str(g.get("type", ""))
	var val = g.get("value", "")
	match gtype:
		"CARD":
			var c := add_card(str(val), 1)
			var cname := c.get_template().card_name if c.get_template() else str(val)
			return "Menerima Kad: [%s]" % cname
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
			var guar := (count >= 10 and i == count - 1)
			var cid := GachaController.roll_rare_single(guar)
			send_to_gift_box("CARD", cid, "Rare Ticket Summon")
			pulled_ids.append(cid)
	elif banner == "RARE_GIL":
		var cost_gil := 2500 * count
		if gil < cost_gil:
			return {"ok": false, "msg": "Gil tidak cukup! Perlukan %d Gil." % cost_gil}
		gil -= cost_gil
		for i in range(count):
			var guar := (count >= 10 and i == count - 1)
			var cid := GachaController.roll_rare_single(guar)
			send_to_gift_box("CARD", cid, "Legend Gil Summon")
			pulled_ids.append(cid)
	else:
		return {"ok": false, "msg": "Banner tidak sah."}

	save_game()
	state_changed.emit()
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
		unallocated_mp += 3
		mp_awarded += 3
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
	state_changed.emit()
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
		state_changed.emit()
		return {"ok": true, "msg": "%s dikeluarkan dari %s." % [tpl.card_name, deck_name]}

	if deck.size() >= 5:
		return {"ok": false, "msg": "%s sudah penuh (maksimum 5 kad)." % deck_name}

	var cur_cost := get_deck_total_cost(is_atk)
	if cur_cost + tpl.cost > cap:
		return {"ok": false, "msg": "MP tidak cukup! Perlukan %d MP (Baki: %d MP)." % [cur_cost + tpl.cost, cap]}

	deck.append(uid)
	save_game()
	state_changed.emit()
	return {"ok": true, "msg": "%s dimasukkan ke %s!" % [tpl.card_name, deck_name]}

func auto_build_best_deck(is_atk: bool) -> void:
	var deck := atk_deck if is_atk else def_deck
	var cap := atk_mp if is_atk else def_mp
	deck.clear()

	var candidates: Array[CardInstance] = []
	for c in inventory:
		var t := c.get_template()
		if t and not t.is_material:
			candidates.append(c)

	candidates.sort_custom(func(a: CardInstance, b: CardInstance) -> bool:
		var sa := a.get_current_atk() if is_atk else a.get_current_def()
		var sb := b.get_current_atk() if is_atk else b.get_current_def()
		return sa > sb
	)

	var used_cost := 0
	for c in candidates:
		if deck.size() >= 5:
			break
		var cost := c.get_template().cost
		if used_cost + cost <= cap:
			deck.append(c.uid)
			used_cost += cost

	save_game()
	state_changed.emit()

func _build_temp_cards(card_ids: Array, lv: int) -> Array[CardInstance]:
	var out: Array[CardInstance] = []
	for i in range(card_ids.size()):
		out.append(CardInstance.new("foe_%d" % i, str(card_ids[i]), lv, 0, 1, false))
	return out

func refill_ap_bp() -> void:
	ap = max_ap
	bp = max_bp
	save_game()
	state_changed.emit()

func proceed_quest(quest_idx: int) -> Dictionary:
	if quest_idx < 0 or quest_idx >= quests.size():
		return {"ok": false, "msg": "Quest tidak sah."}

	var q: Dictionary = quests[quest_idx]
	var q_id: String = q["id"]
	var ap_cost: int = q["ap_cost"]

	if ap < ap_cost:
		return {"ok": false, "msg": "AP tidak mencukupi! Perlukan %d AP." % ap_cost}

	ap -= ap_cost
	var old_prgs: int = int(quest_progress.get(q_id, 0))
	var step: int = int(q["progress_step"])
	var new_prgs: int = mini(100, old_prgs + step)
	quest_progress[q_id] = new_prgs

	var exp_gained: int = int(q["exp_gain"])
	var gil_gained: int = randi_range(int(q["gil_min"]), int(q["gil_max"]))
	var fp_gained: int = int(q.get("friend_pts_gain", 15))
	gil += gil_gained
	friend_pts += fp_gained

	var event_type := "MARCH"
	var event_detail := "Mara ke hadapan dalam %s... (+%d FP)" % [q["title"], fp_gained]
	var battle_res: Dictionary = {}

	if new_prgs >= 100 and old_prgs < 100:
		event_type = "BOSS_BATTLE"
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
			var bonus_gil := 600 * (quest_idx + 1)
			gil += bonus_gil
			quest_cleared[q_id] = true
			var pool: Array = q["drop_pool"]
			var reward_id: String = pool[randi() % pool.size()]
			var tpl := get_card_template(reward_id)
			send_to_gift_box("CARD", reward_id, "Boss Clear: %s" % q["boss_name"])
			send_to_gift_box("TICKET", 1, "Stage Clear: %s" % q["title"])
			event_detail = "BOSS DEFEATED! Menewaskan %s (%d vs %d)! Bonus +%d Gil, 1 Rare Ticket & [%s] dihantar ke Gift Box!" % [
				q["boss_name"], battle_res["player_final"], battle_res["enemy_final"],
				bonus_gil, tpl.card_name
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
		elif roll < 0.64:
			event_type = "TREASURE_CARD"
			var pool: Array = q["drop_pool"]
			var cid: String = pool[randi() % pool.size()]
			var tpl := get_card_template(cid)
			send_to_gift_box("CARD", cid, "Quest Chest (%s)" % q["title"])
			event_detail = "TREASURE CHEST! Kad [%s] dihantar ke Gift Box!" % tpl.card_name
		elif roll < 0.78:
			event_type = "RELIC"
			var relic: String = q["relic_name"]
			relics_found[relic] = int(relics_found.get(relic, 0)) + 1
			event_detail = "HIDDEN TREASURE! Menemui relik: %s (Jumlah: %d)" % [relic, relics_found[relic]]
			if relics_found[relic] == 3:
				send_to_gift_box("CARD", "mat_kujata", "Relic Set x3: %s" % relic)
				event_detail += " -> Bonus Set x3 [King Kujata] dihantar ke Gift Box!"

	if old_prgs >= 100:
		quest_progress[q_id] = step

	var lv_info := _grant_player_exp(exp_gained)
	save_game()
	state_changed.emit()

	return {
		"ok": true,
		"event_type": event_type,
		"detail": event_detail,
		"exp_gained": exp_gained,
		"gil_gained": gil_gained,
		"battle_res": battle_res,
		"leveled_up": lv_info["leveled_up"]
	}

func fight_rival(rival_idx: int, player_attacks: bool) -> Dictionary:
	if rival_idx < 0 or rival_idx >= rivals.size():
		return {"ok": false, "msg": "Rival tidak sah."}

	var r: Dictionary = rivals[rival_idx]
	var bp_cost: int = int(r["bp_cost"])
	if bp < bp_cost:
		return {"ok": false, "msg": "BP tidak mencukupi! Perlukan %d BP." % bp_cost}

	bp -= bp_cost

	var e_lv: int = int(r["card_level"])
	var enemy_cards := _build_temp_cards(r["card_ids"], e_lv)
	var e_atk := 0
	var e_def := 0
	for inst in enemy_cards:
		e_atk += inst.get_current_atk()
		e_def += inst.get_current_def()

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
	state_changed.emit()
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
	state_changed.emit()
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
	if was_in_atk and get_deck_total_cost(true) + next_tpl.cost <= atk_mp:
		atk_deck.append(evolved.uid)
	if was_in_def and get_deck_total_cost(false) + next_tpl.cost <= def_mp:
		def_deck.append(evolved.uid)

	save_game()
	state_changed.emit()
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
		state_changed.emit()

func reset_starter_data() -> void:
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

	atk_deck.clear()
	def_deck.clear()
	current_quest_index = 0
	quest_progress.clear()
	quest_cleared.clear()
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
	state_changed.emit()

func save_game() -> void:
	var inv_arr := []
	for c in inventory:
		inv_arr.append(c.to_dict())
	var payload := {
		"player_level": player_level,
		"player_exp": player_exp,
		"ap": ap,
		"max_ap": max_ap,
		"bp": bp,
		"max_bp": max_bp,
		"gil": gil,
		"friend_pts": friend_pts,
		"rare_tickets": rare_tickets,
		"atk_mp": atk_mp,
		"def_mp": def_mp,
		"unallocated_mp": unallocated_mp,
		"battle_wins": battle_wins,
		"battle_losses": battle_losses,
		"atk_deck": atk_deck,
		"def_deck": def_deck,
		"current_quest_index": current_quest_index,
		"quest_progress": quest_progress,
		"quest_cleared": quest_cleared,
		"relics_found": relics_found,
		"gift_box": gift_box,
		"gift_counter": _gift_counter,
		"uid_counter": _uid_counter,
		"inventory": inv_arr,
		"archive_discovered": archive_discovered,
		"archive_max_lv": archive_max_lv
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(payload, "\t"))

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false

	player_level = int(parsed.get("player_level", 1))
	player_exp = int(parsed.get("player_exp", 0))
	ap = int(parsed.get("ap", 20))
	max_ap = int(parsed.get("max_ap", 20))
	bp = int(parsed.get("bp", 5))
	max_bp = int(parsed.get("max_bp", 5))
	gil = int(parsed.get("gil", 15000))
	friend_pts = int(parsed.get("friend_pts", 1000))
	rare_tickets = int(parsed.get("rare_tickets", 3))
	atk_mp = int(parsed.get("atk_mp", 20))
	def_mp = int(parsed.get("def_mp", 20))
	unallocated_mp = int(parsed.get("unallocated_mp", 3))
	battle_wins = int(parsed.get("battle_wins", 0))
	battle_losses = int(parsed.get("battle_losses", 0))
	current_quest_index = int(parsed.get("current_quest_index", 0))
	quest_progress = parsed.get("quest_progress", {})
	quest_cleared = parsed.get("quest_cleared", {})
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

	atk_deck.clear()
	for uid in parsed.get("atk_deck", []):
		if find_card(str(uid)) != null:
			atk_deck.append(str(uid))

	def_deck.clear()
	for uid in parsed.get("def_deck", []):
		if find_card(str(uid)) != null:
			def_deck.append(str(uid))

	return true
