class_name CardQueryHelper
extends RefCounted

static func filter_and_sort(
		source_cards: Array[CardInstance],
		faction_filter: int,
		rarity_filter: int,
		sort_mode: int,
		exclude_materials: bool = false
	) -> Array[CardInstance]:
	var result: Array[CardInstance] = []
	for c in source_cards:
		var t := c.get_template()
		if not t:
			continue
		if exclude_materials and t.is_material:
			continue
		if faction_filter != -1 and int(t.faction) != faction_filter:
			continue
		if rarity_filter != -1 and int(t.rarity) != rarity_filter:
			continue
		result.append(c)

	result.sort_custom(func(a: CardInstance, b: CardInstance) -> bool:
		var ta := a.get_template()
		var tb := b.get_template()
		match sort_mode:
			0:
				if a.get_current_atk() != b.get_current_atk():
					return a.get_current_atk() > b.get_current_atk()
				return int(ta.rarity) > int(tb.rarity)
			1:
				if a.get_current_def() != b.get_current_def():
					return a.get_current_def() > b.get_current_def()
				return int(ta.rarity) > int(tb.rarity)
			2:
				if int(ta.rarity) != int(tb.rarity):
					return int(ta.rarity) > int(tb.rarity)
				return a.get_current_atk() > b.get_current_atk()
			3:
				if a.level != b.level:
					return a.level > b.level
				return int(ta.rarity) > int(tb.rarity)
			4:
				if ta.cost != tb.cost:
					return ta.cost < tb.cost
				return a.get_current_atk() > b.get_current_atk()
			5:
				return ta.card_name.naturalnocasecmp_to(tb.card_name) < 0
		return false
	)
	return result
