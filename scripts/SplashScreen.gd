extends Control

@onready var lbl_status: Label = %LblStatus
@onready var bar_boot: ProgressBar = %BarBoot
@onready var btn_enter: Button = %BtnEnter
@onready var title_box: VBoxContainer = %TitleBox

var _elapsed: float = 0.0
var _duration: float = 2.6
var _transitioning: bool = false

func _ready() -> void:
	theme = UIThemeHelper.build_game_theme()
	UIThemeHelper.style_heading(%LblGameTitle, UIThemeHelper.GOLD_RELIC)
	AudioManager.play_music("hall")
	UIThemeHelper.style_progress_fill(bar_boot, UIThemeHelper.CYAN_NEON)
	UIThemeHelper.style_primary_cta(btn_enter, Color(0.10, 0.24, 0.38), UIThemeHelper.GOLD_RELIC)

	title_box.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(title_box, "modulate:a", 1.0, 0.65).set_trans(Tween.TRANS_CUBIC)

	btn_enter.pressed.connect(func():
		AudioManager.play_click()
		_go_to_main_game()
	)

func _process(delta: float) -> void:
	if _transitioning:
		return
	_elapsed += delta
	var pct := clampf((_elapsed / _duration) * 100.0, 0.0, 100.0)
	bar_boot.value = pct

	if pct < 35.0:
		lbl_status.text = "Loading relic archive…"
	elif pct < 75.0:
		lbl_status.text = "Preparing faction decks…"
	else:
		lbl_status.text = "Ready"

	if _elapsed >= _duration:
		_go_to_main_game()

func _go_to_main_game() -> void:
	if _transitioning:
		return
	_transitioning = true
	get_tree().change_scene_to_file("res://scenes/MainGame.tscn")
