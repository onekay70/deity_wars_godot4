class_name GachaController
extends RefCounted

static func roll_normal_single() -> String:
	var r := randf()
	if r < 0.12:
		return ["arth_1", "jackal_1", "seraph_1"].pick_random()
	elif r < 0.35:
		return ["mat_slime", "mat_slime", "mat_kujata"].pick_random()
	else:
		return ["goblin_1", "imp_1", "cherub_1", "arth_1"].pick_random()

static func roll_rare_single(guaranteed_sr_plus: bool = false) -> String:
	var r := randf()
	if guaranteed_sr_plus:
		if r < 0.22:
			return ["babylon_1", "gaia_1", "metatron_1"].pick_random()
		else:
			return ["jackal_3", "seraph_3", "valkyrie_prime", "ifrit_2", "lilith_2", "mat_kujata"].pick_random()
	if r < 0.06:
		return ["babylon_1", "gaia_1", "metatron_1"].pick_random()
	elif r < 0.24:
		return ["jackal_3", "seraph_3", "arth_4"].pick_random()
	elif r < 0.60:
		return ["arth_2", "jackal_2", "seraph_2"].pick_random()
	else:
		return ["jackal_1", "seraph_1", "cherub_2", "goblin_2", "golem_2", "imp_2", "fenrir_1"].pick_random()
