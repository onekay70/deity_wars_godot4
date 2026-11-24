extends ColorRect

@onready var card: PanelContainer = %Card
@onready var level: Label = %Level
@onready var reward_mp: Label = %RewardMP
@onready var continue_button: Button = %Continue

var previous_focus: Control

func _ready() -> void:
	UIThemeHelper.style_accent_panel(card, UIThemeHelper.GOLD_RELIC, Color("#131b2b"))
	UIThemeHelper.style_heading(level, UIThemeHelper.GOLD_RELIC)
	UIThemeHelper.style_primary_cta(continue_button, Color("#144354"), UIThemeHelper.CYAN_NEON)
	continue_button.focus_previous = NodePath(".")
	continue_button.focus_next = NodePath(".")
	continue_button.pressed.connect(_dismiss)
	resized.connect(_resize_card)
	_resize_card()

func show_level(new_level: int, bonus_mp: int) -> void:
	level.text = "Lv. %d" % new_level
	reward_mp.text = "+%d Poin MP bebas" % bonus_mp
	_resize_card()
	previous_focus = get_viewport().gui_get_focus_owner()
	show()
	continue_button.grab_focus()

func _resize_card() -> void:
	card.custom_minimum_size.x = clampf(size.x - 36.0, 0.0, 424.0)

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_dismiss()

func _dismiss() -> void:
	hide()
	if is_instance_valid(previous_focus):
		previous_focus.grab_focus()
