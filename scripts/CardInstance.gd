class_name CardInstance
extends RefCounted

var uid: String
var card_id: String
var level: int = 1
var exp: int = 0
var skill_level: int = 1
var locked: bool = false

func _init(p_uid: String = "", p_card_id: String = "", p_level: int = 1, p_exp: int = 0, p_skill_level: int = 1, p_locked: bool = false) -> void:
	uid = p_uid
	card_id = p_card_id
	level = p_level
	exp = p_exp
	skill_level = p_skill_level
	locked = p_locked

func get_template() -> CardData:
	return GameManager.get_card_template(card_id)

func get_max_level() -> int:
	var t := get_template()
	return t.max_level if t else 20

func get_exp_to_next_level() -> int:
	return 50 + (level - 1) * 35

func get_current_atk() -> int:
	var t := get_template()
	if not t:
		return 0
	if t.max_level <= 1:
		return t.base_atk
	var ratio := float(level - 1) / float(t.max_level - 1)
	return int(round(lerpf(float(t.base_atk), float(t.max_atk), clampf(ratio, 0.0, 1.0))))

func get_current_def() -> int:
	var t := get_template()
	if not t:
		return 0
	if t.max_level <= 1:
		return t.base_def
	var ratio := float(level - 1) / float(t.max_level - 1)
	return int(round(lerpf(float(t.base_def), float(t.max_def), clampf(ratio, 0.0, 1.0))))

func get_effective_skill_power() -> float:
	var t := get_template()
	if not t:
		return 0.0
	return t.skill_power + (skill_level - 1) * 0.02

func to_dict() -> Dictionary:
	return {
		"uid": uid,
		"card_id": card_id,
		"level": level,
		"exp": exp,
		"skill_level": skill_level,
		"locked": locked
	}

static func from_dict(d: Dictionary) -> CardInstance:
	return CardInstance.new(
		str(d.get("uid", "")),
		str(d.get("card_id", "")),
		int(d.get("level", 1)),
		int(d.get("exp", 0)),
		int(d.get("skill_level", 1)),
		bool(d.get("locked", false))
	)
