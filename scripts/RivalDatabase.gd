class_name RivalDatabase
extends RefCounted

static func get_rivals() -> Array[Dictionary]:
	return [
		{
			"id": "rival_1",
			"name": "Squire Aldric (Earth Vanguard)",
			"rank": "Bronze Knight",
			"faction": CardData.Faction.EARTH,
			"bp_cost": 1,
			"reward_gil": 450,
			"reward_exp": 22,
			"reward_tickets": 0,
			"card_ids": ["arth_1", "fenrir_1", "goblin_1"],
			"card_level": 6,
			# DEF efektif dinaikkan daripada jumlah kad (2,547) supaya duel SERANG
			# tidak lagi percuma.
			"enemy_def": 37500,
			# ATK efektif untuk duel bertahan (jumlah kad hanya 3,246).
			"enemy_atk": 18200
		},
		{
			"id": "rival_2",
			"name": "Lady Isolde (Heaven Choir)",
			"rank": "Silver Templar",
			"faction": CardData.Faction.HEAVEN,
			"bp_cost": 1,
			"reward_gil": 950,
			"reward_exp": 38,
			"reward_tickets": 0,
			"card_ids": ["seraph_1", "griffin_1", "cherub_2", "cherub_1"],
			"card_level": 12,
			# DEF efektif dinaikkan daripada jumlah kad (5,818) supaya duel SERANG
			# tidak lagi percuma.
			"enemy_def": 48000,
			# ATK efektif untuk duel bertahan (jumlah kad hanya 4,626).
			"enemy_atk": 30000
		},
		{
			"id": "rival_3",
			"name": "Lord Malakor (Hell Legion)",
			"rank": "Crimson Duke",
			"faction": CardData.Faction.HELL,
			"bp_cost": 2,
			"reward_gil": 1850,
			"reward_exp": 65,
			"reward_tickets": 1,
			"card_ids": ["cerberus_1", "jackal_2", "imp_2", "imp_2", "arth_2"],
			"card_level": 18,
			# DEF efektif dinaikkan daripada jumlah kad (10,656) supaya duel SERANG
			# tidak lagi percuma.
			"enemy_def": 80000,
			# ATK efektif untuk duel bertahan (jumlah kad hanya 16,415).
			"enemy_atk": 32000
		},
		{
			"id": "rival_4",
			"name": "Grand Sovereign Valen",
			"rank": "Deity Champion",
			"faction": CardData.Faction.EARTH,
			"bp_cost": 2,
			"reward_gil": 3600,
			"reward_exp": 100,
			"reward_tickets": 1,
			"card_ids": ["fenrir_3", "golem_3", "arth_3", "seraph_2", "griffin_2"],
			"card_level": 28,
			# DEF efektif dinaikkan daripada jumlah kad (30,273) supaya duel SERANG
			# tidak lagi percuma.
			"enemy_def": 91000
		},
		{
			"id": "rival_5",
			"name": "Empress Nyx (Abyssal Throne)",
			"rank": "Neon Overlord",
			"faction": CardData.Faction.HELL,
			"bp_cost": 2,
			"reward_gil": 6500,
			"reward_exp": 150,
			"reward_tickets": 1,
			"card_ids": ["lilith_2", "ifrit_2", "jackal_3", "cerberus_2", "babylon_1"],
			"card_level": 40,
			# ATK efektif lebih rendah daripada jumlah kad (56,362) supaya duel
			# DEF pemain pada tahap padanan kekal boleh dimenangi.
			"enemy_atk": 39000,
			# DEF efektif dinaikkan daripada jumlah kad (37,749) supaya duel SERANG
			# tidak lagi percuma.
			"enemy_def": 100000
		},
		{
			"id": "rival_6",
			"name": "Pantheon Archon Prime",
			"rank": "Mythic Legend [LR]",
			"faction": CardData.Faction.HEAVEN,
			"bp_cost": 3,
			"reward_gil": 12000,
			"reward_exp": 240,
			"reward_tickets": 2,
			"card_ids": ["odin_2", "babylon_2", "behemoth_1", "metatron_1", "gaia_1"],
			"card_level": 60,
			# ATK efektif lebih rendah daripada jumlah kad (93,915) supaya duel
			# DEF pemain pada tahap padanan kekal boleh dimenangi.
			"enemy_atk": 36000,
			# DEF efektif dinaikkan daripada jumlah kad (81,820) supaya duel SERANG
			# tidak lagi percuma.
			"enemy_def": 105000
		}
	]
