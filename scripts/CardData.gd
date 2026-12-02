class_name CardData
extends Resource

enum Faction { EARTH, HEAVEN, HELL, MATERIAL }
enum Rarity { N, R, R_PLUS, RR, SR, SSR, LR }
enum SkillType { BOOST_FACTION_ATK, BOOST_FACTION_DEF, BOOST_ALL_ATK, DEBUFF_FOE_DEF, DIRECT_STRIKE }

@export var card_id: String = ""
@export var card_name: String = ""
@export var faction: Faction = Faction.EARTH
@export var rarity: Rarity = Rarity.N
@export var max_level: int = 20
@export var base_atk: int = 500
@export var max_atk: int = 1200
@export var base_def: int = 500
@export var max_def: int = 1200
@export var cost: int = 5
@export var skill_name: String = ""
@export var skill_desc: String = ""
@export var skill_type: SkillType = SkillType.BOOST_FACTION_ATK
@export var skill_power: float = 0.15
@export var skill_proc_rate: float = 0.35
@export var is_material: bool = false
@export var base_exp_yield: int = 40
@export var evolves_to_id: String = ""
@export var evolution_stage: int = 1
@export var max_evolution_stage: int = 4

static func faction_name(f: Faction) -> String:
	match f:
		Faction.EARTH: return "Earth"
		Faction.HEAVEN: return "Heaven"
		Faction.HELL: return "Hell"
		Faction.MATERIAL: return "Material"
	return "Unknown"

static func rarity_name(r: Rarity) -> String:
	match r:
		Rarity.N: return "N"
		Rarity.R: return "R"
		Rarity.R_PLUS: return "R+"
		Rarity.RR: return "RR"
		Rarity.SR: return "SR"
		Rarity.SSR: return "SSR"
		Rarity.LR: return "LR"
	return "N"
