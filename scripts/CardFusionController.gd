class_name CardFusionController
extends RefCounted

static func preview_enhance(base_card: CardInstance, materials: Array[CardInstance]) -> Dictionary:
	var base_tpl := base_card.get_template()
	if not base_tpl or materials.is_empty():
		return {"valid": false, "reason": "Pilih Base Card dan sekurang-kurangnya 1 bahan."}
	if base_tpl.is_material:
		return {"valid": false, "reason": "Kad Material tidak boleh dijadikan Base Card."}
	if base_card.level >= base_card.get_max_level():
		return {"valid": false, "reason": "Kad sudah mencapai LvMAX!"}

	var total_exp := 0
	var same_faction_count := 0
	for mat in materials:
		var mat_tpl := mat.get_template()
		if not mat_tpl:
			continue
		var gain := mat_tpl.base_exp_yield + (mat.level - 1) * 25
		if mat_tpl.faction == base_tpl.faction and not mat_tpl.is_material:
			gain = int(round(gain * 1.25))
			same_faction_count += 1
		total_exp += gain

	var gil_cost := (120 + base_card.level * 35) * materials.size()

	var sim_level := base_card.level
	var sim_exp := base_card.exp + total_exp
	var max_lv := base_card.get_max_level()
	while sim_level < max_lv:
		var needed := 50 + (sim_level - 1) * 35
		if sim_exp >= needed:
			sim_exp -= needed
			sim_level += 1
		else:
			break
	if sim_level >= max_lv:
		sim_exp = 0

	var ratio := 0.0
	if max_lv > 1:
		ratio = float(sim_level - 1) / float(max_lv - 1)
	var new_atk := int(round(lerpf(float(base_tpl.base_atk), float(base_tpl.max_atk), clampf(ratio, 0.0, 1.0))))
	var new_def := int(round(lerpf(float(base_tpl.base_def), float(base_tpl.max_def), clampf(ratio, 0.0, 1.0))))
	new_atk += base_card.bonus_atk
	new_def += base_card.bonus_def

	return {
		"valid": true,
		"total_exp": total_exp,
		"gil_cost": gil_cost,
		"same_faction_count": same_faction_count,
		"old_level": base_card.level,
		"new_level": sim_level,
		"new_exp": sim_exp,
		"old_atk": base_card.get_current_atk(),
		"new_atk": new_atk,
		"old_def": base_card.get_current_def(),
		"new_def": new_def
	}

static func preview_evolve(base_card: CardInstance, partner_card: CardInstance) -> Dictionary:
	var base_tpl := base_card.get_template()
	var partner_tpl := partner_card.get_template()
	if not base_tpl or not partner_tpl:
		return {"valid": false, "reason": "Kad tidak sah."}
	if base_card.uid == partner_card.uid:
		return {"valid": false, "reason": "Tidak boleh cantum kad dengan dirinya sendiri."}
	if base_tpl.evolves_to_id == "":
		return {"valid": false, "reason": "Kad ini sudah mencapai tahap Evolusi Maksimum."}
	if base_card.card_id != partner_card.card_id:
		return {"valid": false, "reason": "Evolve memerlukan 2 kad yang sama (" + base_tpl.card_name + ")."}

	var next_tpl := GameManager.get_card_template(base_tpl.evolves_to_id)
	if not next_tpl:
		return {"valid": false, "reason": "Data evolusi seterusnya tidak ditemui."}

	var gil_cost := 800 * base_tpl.evolution_stage
	var inherit_bonus_atk := int(round((base_card.get_current_atk() - base_tpl.base_atk) * 0.10 + (partner_card.get_current_atk() - partner_tpl.base_atk) * 0.05))
	var inherit_bonus_def := int(round((base_card.get_current_def() - base_tpl.base_def) * 0.10 + (partner_card.get_current_def() - partner_tpl.base_def) * 0.05))

	return {
		"valid": true,
		"gil_cost": gil_cost,
		"next_template": next_tpl,
		"result_atk": next_tpl.base_atk + inherit_bonus_atk,
		"result_def": next_tpl.base_def + inherit_bonus_def,
		"inherit_bonus_atk": inherit_bonus_atk,
		"inherit_bonus_def": inherit_bonus_def
	}
