class_name BattleEngine
extends RefCounted

static func get_faction_multiplier(attacker: CardData.Faction, defender: CardData.Faction) -> float:
	if attacker == CardData.Faction.EARTH and defender == CardData.Faction.HEAVEN:
		return 1.15
	if attacker == CardData.Faction.HEAVEN and defender == CardData.Faction.HELL:
		return 1.15
	if attacker == CardData.Faction.HELL and defender == CardData.Faction.EARTH:
		return 1.15
	if defender == CardData.Faction.EARTH and attacker == CardData.Faction.HEAVEN:
		return 0.90
	if defender == CardData.Faction.HEAVEN and attacker == CardData.Faction.HELL:
		return 0.90
	if defender == CardData.Faction.HELL and attacker == CardData.Faction.EARTH:
		return 0.90
	return 1.0

static func get_dominant_faction(cards: Array[CardInstance]) -> CardData.Faction:
	var counts := {
		CardData.Faction.EARTH: 0,
		CardData.Faction.HEAVEN: 0,
		CardData.Faction.HELL: 0
	}
	for c in cards:
		var t := c.get_template()
		if t and counts.has(t.faction):
			counts[t.faction] += 1
	var best := CardData.Faction.EARTH
	var max_c := -1
	for f in counts.keys():
		if counts[f] > max_c:
			max_c = counts[f]
			best = f
	return best

static func simulate_battle(
		player_cards: Array[CardInstance],
		is_player_attacking: bool,
		enemy_name: String,
		enemy_faction: CardData.Faction,
		enemy_atk: int,
		enemy_def: int,
		enemy_cards: Array[CardInstance] = [],
		rng: RandomNumberGenerator = null,
		seed: int = 0
	) -> Dictionary:
	# RNG boleh disuntik: hantar RandomNumberGenerator yang sudah di-seed untuk
	# keputusan deterministik, atau beri `seed` untuk enjin mencipta RNG sendiri.
	var battle_rng := rng
	var battle_seed := 0
	if battle_rng != null:
		battle_seed = int(battle_rng.seed)
	else:
		battle_rng = RandomNumberGenerator.new()
		if seed != 0:
			battle_rng.seed = seed
			battle_seed = seed
		else:
			battle_rng.randomize()
			battle_seed = int(battle_rng.seed)

	var logs: Array[String] = []
	var mode_label := "OFFENSIVE BATTLE (ATK DECK)" if is_player_attacking else "DEFENSIVE CLASH (DEF DECK)"
	logs.append("[b]=== %s vs %s ===[/b]" % [mode_label, enemy_name])

	if player_cards.is_empty():
		logs.append("[color=red]Tiada kad dalam Deck! Anda tewas serta-merta.[/color]")
		return {
			"victory": false,
			"is_player_attacking": is_player_attacking,
			"enemy_name": enemy_name,
			"player_cards": player_cards,
			"enemy_cards": enemy_cards,
			"player_triggered_uids": [],
			"enemy_triggered_indices": [],
			"player_final": 0,
			"enemy_final": enemy_def if is_player_attacking else enemy_atk,
			"logs": logs,
			"triggered_skills": [],
			"seed": battle_seed
		}

	var base_player_power := 0
	for c in player_cards:
		base_player_power += c.get_current_atk() if is_player_attacking else c.get_current_def()

	var base_enemy_power := enemy_def if is_player_attacking else enemy_atk
	logs.append("Kuasa Asas Anda: [b]%d[/b]  |  Kuasa Asas %s: [b]%d[/b]" % [
		base_player_power, enemy_name, base_enemy_power
	])

	var dom_faction := get_dominant_faction(player_cards)
	var same_count := 0
	for c in player_cards:
		if c.get_template() and c.get_template().faction == dom_faction:
			same_count += 1
	var synergy_bonus := 0
	if same_count >= 5:
		synergy_bonus = int(round(base_player_power * 0.20))
		logs.append("[color=cyan]FACTION RESONANCE (5x %s): +%d Kuasa (+20%%)![/color]" % [_fac_name(dom_faction), synergy_bonus])
	elif same_count >= 3:
		synergy_bonus = int(round(base_player_power * 0.10))
		logs.append("[color=cyan]FACTION SYNERGY (%dx %s): +%d Kuasa (+10%%)![/color]" % [same_count, _fac_name(dom_faction), synergy_bonus])

	var skill_bonus_player := 0
	var enemy_debuff := 0
	var triggered_skills: Array[String] = []
	var player_triggered_uids: Array[String] = []

	for c in player_cards:
		var t := c.get_template()
		if not t or t.skill_name == "":
			continue
		var pwr := c.get_effective_skill_power()
		var gain := 0
		var reduction := 0
		var applies := false
		match t.skill_type:
			CardData.SkillType.BOOST_FACTION_ATK:
				applies = is_player_attacking and t.faction == dom_faction
				if applies:
					gain = int(round(base_player_power * pwr))
			CardData.SkillType.BOOST_FACTION_DEF:
				applies = not is_player_attacking and t.faction == dom_faction
				if applies:
					gain = int(round(base_player_power * pwr))
			CardData.SkillType.BOOST_ALL_ATK:
				applies = is_player_attacking
				if applies:
					gain = int(round(base_player_power * pwr))
			CardData.SkillType.DIRECT_STRIKE:
				applies = is_player_attacking
				if applies:
					gain = int(round(c.get_current_atk() * pwr))
			CardData.SkillType.DEBUFF_FOE_DEF:
				applies = is_player_attacking
				if applies:
					reduction = int(round(base_enemy_power * pwr))

		if not applies or battle_rng.randf() > t.skill_proc_rate:
			continue

		player_triggered_uids.append(c.uid)
		if reduction > 0:
			enemy_debuff += reduction
			triggered_skills.append("%s -> %s (-%d Enemy)" % [t.card_name, t.skill_name, reduction])
			logs.append("[color=gold]SKILL ACTIVATE! [%s] melancarkan '%s': %s (-%d kuasa musuh)![/color]" % [
				t.card_name, t.skill_name, t.skill_desc, reduction
			])
		elif gain > 0:
			skill_bonus_player += gain
			triggered_skills.append("%s -> %s (+%d)" % [t.card_name, t.skill_name, gain])
			logs.append("[color=gold]SKILL ACTIVATE! [%s] melancarkan '%s': %s (+%d)![/color]" % [
				t.card_name, t.skill_name, t.skill_desc, gain
			])

	var enemy_skill_bonus := 0
	var player_debuff := 0
	var enemy_triggered_indices: Array[int] = []
	var enemy_dom_faction := get_dominant_faction(enemy_cards)
	for idx in range(enemy_cards.size()):
		var ec := enemy_cards[idx]
		var et := ec.get_template()
		if not et or et.skill_name == "":
			continue

		var enemy_power := ec.get_effective_skill_power() * 0.75
		var enemy_gain := 0
		var player_reduction := 0
		var enemy_applies := false
		match et.skill_type:
			CardData.SkillType.BOOST_FACTION_ATK:
				enemy_applies = not is_player_attacking and et.faction == enemy_dom_faction
				if enemy_applies:
					enemy_gain = int(round(base_enemy_power * enemy_power))
			CardData.SkillType.BOOST_FACTION_DEF:
				enemy_applies = is_player_attacking and et.faction == enemy_dom_faction
				if enemy_applies:
					enemy_gain = int(round(base_enemy_power * enemy_power))
			CardData.SkillType.BOOST_ALL_ATK:
				enemy_applies = not is_player_attacking
				if enemy_applies:
					enemy_gain = int(round(base_enemy_power * enemy_power))
			CardData.SkillType.DIRECT_STRIKE:
				enemy_applies = not is_player_attacking
				if enemy_applies:
					enemy_gain = int(round(ec.get_current_atk() * enemy_power))
			CardData.SkillType.DEBUFF_FOE_DEF:
				enemy_applies = not is_player_attacking
				if enemy_applies:
					player_reduction = int(round(base_player_power * enemy_power))

		if not enemy_applies or battle_rng.randf() > et.skill_proc_rate * 0.85:
			continue

		enemy_triggered_indices.append(idx)
		if player_reduction > 0:
			player_debuff += player_reduction
			logs.append("[color=orange]MUSUH SKILL! [%s] mengaktifkan '%s' (-%d kuasa anda)![/color]" % [
				et.card_name, et.skill_name, player_reduction
			])
		elif enemy_gain > 0:
			enemy_skill_bonus += enemy_gain
			logs.append("[color=orange]MUSUH SKILL! [%s] mengaktifkan '%s' (+%d)![/color]" % [
				et.card_name, et.skill_name, enemy_gain
			])

	var player_mult := 1.0
	var enemy_mult := 1.0
	if is_player_attacking:
		player_mult = get_faction_multiplier(dom_faction, enemy_faction)
		if player_mult > 1.0:
			logs.append("[color=lime]ADVANTAGE! (%s > %s) Kuasa anda didarab x%.2f![/color]" % [
				_fac_name(dom_faction), _fac_name(enemy_faction), player_mult
			])
		elif player_mult < 1.0:
			logs.append("[color=salmon]DISADVANTAGE! (%s vs %s) Kuasa anda didarab x%.2f.[/color]" % [
				_fac_name(dom_faction), _fac_name(enemy_faction), player_mult
			])
	else:
		enemy_mult = get_faction_multiplier(enemy_faction, dom_faction)
		if enemy_mult > 1.0:
			logs.append("[color=salmon]MUSUH UNTUNG! (%s > %s) Kuasa musuh didarab x%.2f![/color]" % [
				_fac_name(enemy_faction), _fac_name(dom_faction), enemy_mult
			])
		elif enemy_mult < 1.0:
			logs.append("[color=lime]MUSUH RUGI! (%s vs %s) Kuasa musuh didarab x%.2f.[/color]" % [
				_fac_name(enemy_faction), _fac_name(dom_faction), enemy_mult
			])

	var player_final := int(round((base_player_power + synergy_bonus + skill_bonus_player) * player_mult))
	var enemy_final := maxi(100, int(round((base_enemy_power + enemy_skill_bonus - enemy_debuff) * enemy_mult)))
	player_final = maxi(100, player_final - player_debuff)

	player_final = int(round(player_final * battle_rng.randf_range(0.96, 1.04)))
	enemy_final = int(round(enemy_final * battle_rng.randf_range(0.96, 1.04)))

	var victory := player_final >= enemy_final
	logs.append("[b]KEPUTUSAN AKHIR: Anda %d  vs  %s %d[/b]" % [player_final, enemy_name, enemy_final])
	if victory:
		logs.append("[color=lime][b]>>> VICTORY! <<<[/b][/color]")
	else:
		logs.append("[color=red][b]>>> DEFEAT! Tingkatkan level kad atau ubah susunan Deck. <<<[/b][/color]")
	logs.append("[i]Seed pertempuran: %d[/i]" % battle_seed)

	return {
		"victory": victory,
		"is_player_attacking": is_player_attacking,
		"enemy_name": enemy_name,
		"player_cards": player_cards,
		"enemy_cards": enemy_cards,
		"player_triggered_uids": player_triggered_uids,
		"enemy_triggered_indices": enemy_triggered_indices,
		"player_final": player_final,
		"enemy_final": enemy_final,
		"logs": logs,
		"triggered_skills": triggered_skills,
		"seed": battle_seed
	}

static func _fac_name(f: CardData.Faction) -> String:
	match f:
		CardData.Faction.EARTH: return "Earth"
		CardData.Faction.HEAVEN: return "Heaven"
		CardData.Faction.HELL: return "Hell"
	return "Neutral"
