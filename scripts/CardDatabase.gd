class_name CardDatabase
extends RefCounted

static func build_templates() -> Dictionary:
	var db := {}
	
	# === EARTH FACTION ===
	db["arth_1"] = _make("arth_1", "Pyro Swordsman Arth", CardData.Faction.EARTH, CardData.Rarity.N,
		20, 620, 1480, 480, 1120, 6, "Flame Slash", "Boosts Earth ATK +15%.",
		CardData.SkillType.BOOST_FACTION_ATK, 0.15, 0.35, false, 45, "arth_2", 1, 4)
	db["arth_2"] = _make("arth_2", "Pyro Swordsman Arth [R]", CardData.Faction.EARTH, CardData.Rarity.R,
		30, 1650, 3200, 1250, 2400, 8, "Flame Slash+", "Boosts Earth ATK +20%.",
		CardData.SkillType.BOOST_FACTION_ATK, 0.20, 0.38, false, 70, "arth_3", 2, 4)
	db["arth_3"] = _make("arth_3", "Pyro Swordsman Arth [R+]", CardData.Faction.EARTH, CardData.Rarity.R_PLUS,
		40, 3550, 6100, 2650, 4550, 10, "Crimson Edge", "Boosts Earth ATK +26%.",
		CardData.SkillType.BOOST_FACTION_ATK, 0.26, 0.42, false, 100, "arth_4", 3, 4)
	db["arth_4"] = _make("arth_4", "Blazing Warlord Arth [RR]", CardData.Faction.EARTH, CardData.Rarity.RR,
		50, 6800, 10800, 5000, 8100, 13, "Inferno Dominion", "Boosts All ATK +30%.",
		CardData.SkillType.BOOST_ALL_ATK, 0.30, 0.45, false, 150, "", 4, 4)

	db["goblin_1"] = _make("goblin_1", "Ironclad Goblin", CardData.Faction.EARTH, CardData.Rarity.N,
		20, 420, 980, 390, 920, 4, "Club Bash", "Direct Strike +15% card ATK.",
		CardData.SkillType.DIRECT_STRIKE, 0.15, 0.35, false, 35, "goblin_2", 1, 2)
	db["goblin_2"] = _make("goblin_2", "Goblin Chieftain [R]", CardData.Faction.EARTH, CardData.Rarity.R,
		30, 1150, 2200, 1050, 2000, 6, "War Drum", "Boosts Earth ATK +18%.",
		CardData.SkillType.BOOST_FACTION_ATK, 0.18, 0.38, false, 60, "", 2, 2)

	db["fenrir_1"] = _make("fenrir_1", "Forest Wolf Fenrir", CardData.Faction.EARTH, CardData.Rarity.R,
		30, 1580, 3050, 1180, 2280, 7, "Emerald Fang", "Direct Strike +22% card ATK.",
		CardData.SkillType.DIRECT_STRIKE, 0.22, 0.38, false, 70, "fenrir_2", 1, 3)
	db["fenrir_2"] = _make("fenrir_2", "Dire Timber Fenrir [R+]", CardData.Faction.EARTH, CardData.Rarity.R_PLUS,
		40, 3380, 5850, 2480, 4300, 10, "Pack Howl", "Boosts Earth ATK +25%.",
		CardData.SkillType.BOOST_FACTION_ATK, 0.25, 0.42, false, 105, "fenrir_3", 2, 3)
	db["fenrir_3"] = _make("fenrir_3", "Cyber-Gaia Fenrir [SR]", CardData.Faction.EARTH, CardData.Rarity.SR,
		60, 6950, 11600, 5100, 8600, 14, "Verdant Overdrive", "Boosts Earth ATK +34%.",
		CardData.SkillType.BOOST_FACTION_ATK, 0.34, 0.46, false, 175, "", 3, 3)

	db["golem_1"] = _make("golem_1", "Moss Rune Golem", CardData.Faction.EARTH, CardData.Rarity.N,
		20, 440, 1020, 640, 1480, 5, "Stone Bulwark", "Boosts Earth DEF +16%.",
		CardData.SkillType.BOOST_FACTION_DEF, 0.16, 0.35, false, 40, "golem_2", 1, 3)
	db["golem_2"] = _make("golem_2", "Obsidian Colossus [R]", CardData.Faction.EARTH, CardData.Rarity.R,
		30, 1280, 2450, 1850, 3550, 8, "Tectonic Wall", "Boosts Earth DEF +22%.",
		CardData.SkillType.BOOST_FACTION_DEF, 0.22, 0.38, false, 75, "golem_3", 2, 3)
	db["golem_3"] = _make("golem_3", "Mecha-Titan Golem [RR]", CardData.Faction.EARTH, CardData.Rarity.RR,
		50, 5400, 8900, 7200, 11400, 13, "Aegis Reactor", "Boosts Earth DEF +30%.",
		CardData.SkillType.BOOST_FACTION_DEF, 0.30, 0.44, false, 145, "", 3, 3)

	db["gaia_1"] = _make("gaia_1", "Gaia Sovereign [SSR]", CardData.Faction.EARTH, CardData.Rarity.SSR,
		70, 9100, 15400, 8200, 13800, 18, "Terra Awakening", "Boosts Earth ATK +40%.",
		CardData.SkillType.BOOST_FACTION_ATK, 0.40, 0.50, false, 240, "", 1, 1)
	db["behemoth_1"] = _make("behemoth_1", "World-Eater Behemoth [LR]", CardData.Faction.EARTH, CardData.Rarity.LR,
		80, 14800, 23900, 13200, 21400, 22, "Continental Quake", "Boosts Earth ATK +48%.",
		CardData.SkillType.BOOST_FACTION_ATK, 0.48, 0.55, false, 350, "", 1, 1)

	# === HEAVEN FACTION ===
	db["cherub_1"] = _make("cherub_1", "Novice Cherub", CardData.Faction.HEAVEN, CardData.Rarity.N,
		20, 360, 850, 480, 1120, 4, "Light Ward", "Boosts Heaven DEF +14%.",
		CardData.SkillType.BOOST_FACTION_DEF, 0.14, 0.35, false, 35, "cherub_2", 1, 2)
	db["cherub_2"] = _make("cherub_2", "Radiant Seraph [R]", CardData.Faction.HEAVEN, CardData.Rarity.R,
		30, 980, 1900, 1340, 2550, 6, "Divine Shield", "Boosts Heaven DEF +20%.",
		CardData.SkillType.BOOST_FACTION_DEF, 0.20, 0.38, false, 60, "", 2, 2)

	db["seraph_1"] = _make("seraph_1", "Valkyrie Seraphina", CardData.Faction.HEAVEN, CardData.Rarity.R,
		30, 1300, 2500, 1750, 3400, 9, "Aegis Hymn", "Boosts Heaven DEF +22%.",
		CardData.SkillType.BOOST_FACTION_DEF, 0.22, 0.38, false, 75, "seraph_2", 1, 3)
	db["seraph_2"] = _make("seraph_2", "Valkyrie Seraphina [R+]", CardData.Faction.HEAVEN, CardData.Rarity.R_PLUS,
		40, 2800, 4900, 3750, 6500, 11, "Aegis Hymn+", "Boosts Heaven DEF +28%.",
		CardData.SkillType.BOOST_FACTION_DEF, 0.28, 0.42, false, 110, "seraph_3", 2, 3)
	db["seraph_3"] = _make("seraph_3", "Archangel Seraphina [SR]", CardData.Faction.HEAVEN, CardData.Rarity.SR,
		60, 5400, 9200, 7200, 12100, 15, "Sanctuary Halo", "Boosts Heaven DEF +36%.",
		CardData.SkillType.BOOST_FACTION_DEF, 0.36, 0.48, false, 180, "", 3, 3)

	db["griffin_1"] = _make("griffin_1", "Sky-Crest Griffin", CardData.Faction.HEAVEN, CardData.Rarity.N,
		20, 510, 1180, 450, 1040, 5, "Gale Talon", "Direct Strike +16% card ATK.",
		CardData.SkillType.DIRECT_STRIKE, 0.16, 0.35, false, 40, "griffin_2", 1, 3)
	db["griffin_2"] = _make("griffin_2", "Solar-Wing Griffin [R+]", CardData.Faction.HEAVEN, CardData.Rarity.R_PLUS,
		40, 3150, 5400, 2950, 5100, 10, "Photon Dive", "Boosts Heaven ATK +24%.",
		CardData.SkillType.BOOST_FACTION_ATK, 0.24, 0.42, false, 105, "griffin_3", 2, 3)
	db["griffin_3"] = _make("griffin_3", "Aether-Mech Griffin [RR]", CardData.Faction.HEAVEN, CardData.Rarity.RR,
		50, 6100, 9800, 5800, 9300, 13, "Celestial Beam", "Direct Strike +32% card ATK.",
		CardData.SkillType.DIRECT_STRIKE, 0.32, 0.45, false, 150, "", 3, 3)

	db["valkyrie_prime"] = _make("valkyrie_prime", "Neon Valkyrie Brynhild [SR]", CardData.Faction.HEAVEN, CardData.Rarity.SR,
		60, 6600, 11100, 6300, 10600, 15, "Valkyrie Lance", "Boosts All ATK +32%.",
		CardData.SkillType.BOOST_ALL_ATK, 0.32, 0.47, false, 180, "", 1, 1)
	db["metatron_1"] = _make("metatron_1", "Celestial Metatron [SSR]", CardData.Faction.HEAVEN, CardData.Rarity.SSR,
		70, 7800, 13200, 9800, 16500, 18, "Seraphic Fortress", "Boosts Heaven DEF +42%.",
		CardData.SkillType.BOOST_FACTION_DEF, 0.42, 0.50, false, 240, "", 1, 1)
	db["odin_1"] = _make("odin_1", "All-Father Odin [SSR]", CardData.Faction.HEAVEN, CardData.Rarity.SSR,
		70, 10200, 17100, 7600, 12800, 18, "Gungnir Protocol", "Boosts All ATK +39%.",
		CardData.SkillType.BOOST_ALL_ATK, 0.39, 0.50, false, 245, "odin_2", 1, 2)
	db["odin_2"] = _make("odin_2", "Cyber-Deity Odin [LR]", CardData.Faction.HEAVEN, CardData.Rarity.LR,
		80, 15900, 25400, 11800, 19200, 22, "Ragnarok Override", "Boosts All ATK +49%.",
		CardData.SkillType.BOOST_ALL_ATK, 0.49, 0.55, false, 360, "", 2, 2)

	# === HELL FACTION ===
	db["imp_1"] = _make("imp_1", "Shadow Imp", CardData.Faction.HELL, CardData.Rarity.N,
		20, 490, 1100, 310, 760, 4, "Dark Scratch", "Direct Strike +16% card ATK.",
		CardData.SkillType.DIRECT_STRIKE, 0.16, 0.35, false, 35, "imp_2", 1, 2)
	db["imp_2"] = _make("imp_2", "Nightmare Fiend [R]", CardData.Faction.HELL, CardData.Rarity.R,
		30, 1320, 2500, 880, 1720, 6, "Terror Gaze", "Lowers Foe DEF -16%.",
		CardData.SkillType.DEBUFF_FOE_DEF, 0.16, 0.38, false, 60, "", 2, 2)

	db["jackal_1"] = _make("jackal_1", "Bloody Jackal", CardData.Faction.HELL, CardData.Rarity.R,
		30, 1800, 3450, 1100, 2100, 9, "Blood Howl", "Boosts Hell ATK +22%.",
		CardData.SkillType.BOOST_FACTION_ATK, 0.22, 0.38, false, 75, "jackal_2", 1, 3)
	db["jackal_2"] = _make("jackal_2", "Bloody Jackal [R+]", CardData.Faction.HELL, CardData.Rarity.R_PLUS,
		40, 3850, 6600, 2350, 4050, 11, "Blood Howl+", "Lowers Foe DEF -20%.",
		CardData.SkillType.DEBUFF_FOE_DEF, 0.20, 0.42, false, 110, "jackal_3", 2, 3)
	db["jackal_3"] = _make("jackal_3", "Abyssal Fang Jackal [SR]", CardData.Faction.HELL, CardData.Rarity.SR,
		60, 7400, 12400, 4500, 7600, 15, "Cursed Eclipse", "Boosts Hell ATK +35%.",
		CardData.SkillType.BOOST_FACTION_ATK, 0.35, 0.48, false, 180, "", 3, 3)

	db["cerberus_1"] = _make("cerberus_1", "Hellhound Cerberus [R+]", CardData.Faction.HELL, CardData.Rarity.R_PLUS,
		40, 3650, 6250, 2200, 3800, 10, "Triple Bite", "Direct Strike +28% card ATK.",
		CardData.SkillType.DIRECT_STRIKE, 0.28, 0.42, false, 105, "cerberus_2", 1, 2)
	db["cerberus_2"] = _make("cerberus_2", "Inferno Cerberus [RR]", CardData.Faction.HELL, CardData.Rarity.RR,
		50, 6500, 10400, 4100, 6800, 13, "Hellgate Roar", "Boosts Hell ATK +31%.",
		CardData.SkillType.BOOST_FACTION_ATK, 0.31, 0.45, false, 150, "", 2, 2)

	db["lilith_1"] = _make("lilith_1", "Crimson Succubus Lilith [RR]", CardData.Faction.HELL, CardData.Rarity.RR,
		50, 6200, 9950, 4800, 7800, 13, "Neon Charm", "Lowers Foe DEF -24%.",
		CardData.SkillType.DEBUFF_FOE_DEF, 0.24, 0.45, false, 150, "lilith_2", 1, 2)
	db["lilith_2"] = _make("lilith_2", "Night Queen Lilith [SR]", CardData.Faction.HELL, CardData.Rarity.SR,
		60, 7650, 12800, 5600, 9200, 15, "Abyssal Seduction", "Lowers Foe DEF -30%.",
		CardData.SkillType.DEBUFF_FOE_DEF, 0.30, 0.48, false, 185, "", 2, 2)

	db["ifrit_1"] = _make("ifrit_1", "Magma Djinn Ifrit [RR]", CardData.Faction.HELL, CardData.Rarity.RR,
		50, 6700, 10700, 4300, 7000, 13, "Hellfire Surge", "Direct Strike +33% card ATK.",
		CardData.SkillType.DIRECT_STRIKE, 0.33, 0.45, false, 150, "ifrit_2", 1, 2)
	db["ifrit_2"] = _make("ifrit_2", "Overlord Ifrit [SR]", CardData.Faction.HELL, CardData.Rarity.SR,
		60, 8100, 13500, 5200, 8700, 15, "Core Meltdown", "Boosts Hell ATK +37%.",
		CardData.SkillType.BOOST_FACTION_ATK, 0.37, 0.48, false, 190, "", 2, 2)

	db["babylon_1"] = _make("babylon_1", "Mother Babylon [SSR]", CardData.Faction.HELL, CardData.Rarity.SSR,
		70, 9600, 16200, 6800, 11500, 18, "Abyssal Genesis", "Boosts All ATK +38%.",
		CardData.SkillType.BOOST_ALL_ATK, 0.38, 0.50, false, 240, "babylon_2", 1, 2)
	db["babylon_2"] = _make("babylon_2", "Empress Mother Babylon [LR]", CardData.Faction.HELL, CardData.Rarity.LR,
		80, 15400, 24800, 11200, 18500, 22, "Cataclysm Crown", "Boosts All ATK +48%.",
		CardData.SkillType.BOOST_ALL_ATK, 0.48, 0.55, false, 350, "", 2, 2)

	# === MATERIAL CARDS ===
	db["mat_slime"] = _make("mat_slime", "Silver Metal Fairy", CardData.Faction.MATERIAL, CardData.Rarity.N,
		1, 100, 100, 100, 100, 1, "EXP Material", "Grants bonus Enhance EXP.",
		CardData.SkillType.BOOST_ALL_ATK, 0.0, 0.0, true, 240, "", 1, 1)
	db["mat_kujata"] = _make("mat_kujata", "King Kujata", CardData.Faction.MATERIAL, CardData.Rarity.SR,
		1, 300, 300, 300, 300, 1, "Royal Feeder", "Grants huge Enhance EXP!",
		CardData.SkillType.BOOST_ALL_ATK, 0.0, 0.0, true, 850, "", 1, 1)
	db["mat_omnislime"] = _make("mat_omnislime", "Cyber Omni-Crystal [SSR]", CardData.Faction.MATERIAL, CardData.Rarity.SSR,
		1, 500, 500, 500, 500, 1, "Quantum Core", "Grants massive Enhance EXP!",
		CardData.SkillType.BOOST_ALL_ATK, 0.0, 0.0, true, 2200, "", 1, 1)

	return db

static func _make(id: String, cname: String, fac: CardData.Faction, rar: CardData.Rarity,
		max_lv: int, b_atk: int, m_atk: int, b_def: int, m_def: int, p_cost: int,
		s_name: String, s_desc: String, s_type: CardData.SkillType, s_pow: float, s_proc: float,
		is_mat: bool, exp_yield: int, evo_to: String, evo_stage: int, max_evo: int) -> CardData:
	var c := CardData.new()
	c.card_id = id
	c.card_name = cname
	c.faction = fac
	c.rarity = rar
	c.max_level = max_lv
	c.base_atk = b_atk
	c.max_atk = m_atk
	c.base_def = b_def
	c.max_def = m_def
	c.cost = p_cost
	c.skill_name = s_name
	c.skill_desc = s_desc
	c.skill_type = s_type
	c.skill_power = s_pow
	c.skill_proc_rate = s_proc
	c.is_material = is_mat
	c.base_exp_yield = exp_yield
	c.evolves_to_id = evo_to
	c.evolution_stage = evo_stage
	c.max_evolution_stage = max_evo
	return c
