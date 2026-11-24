extends Node

var bgm_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer

var sfx_click: AudioStream
var sfx_summon: AudioStream
var sfx_clash: AudioStream
var bgm_muted: bool = false

func _ready() -> void:
	bgm_player = AudioStreamPlayer.new()
	bgm_player.bus = "Master"
	bgm_player.volume_db = -10.0
	add_child(bgm_player)

	sfx_player = AudioStreamPlayer.new()
	sfx_player.bus = "Master"
	sfx_player.volume_db = -5.0
	add_child(sfx_player)

	var bgm_path := "res://assets/audio/bgm_cyber_relic.wav"
	if ResourceLoader.exists(bgm_path):
		var stream := load(bgm_path) as AudioStreamWAV
		if stream:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			bgm_player.stream = stream
			bgm_player.play()

	if ResourceLoader.exists("res://assets/audio/sfx_click.wav"):
		sfx_click = load("res://assets/audio/sfx_click.wav")
	if ResourceLoader.exists("res://assets/audio/sfx_summon.wav"):
		sfx_summon = load("res://assets/audio/sfx_summon.wav")
	if ResourceLoader.exists("res://assets/audio/sfx_clash.wav"):
		sfx_clash = load("res://assets/audio/sfx_clash.wav")

func play_click() -> void:
	if bgm_muted or not sfx_click:
		return
	sfx_player.stream = sfx_click
	sfx_player.play()

func play_summon() -> void:
	if bgm_muted or not sfx_summon:
		return
	sfx_player.stream = sfx_summon
	sfx_player.play()

func play_clash() -> void:
	if bgm_muted or not sfx_clash:
		return
	sfx_player.stream = sfx_clash
	sfx_player.play()

func toggle_mute() -> bool:
	bgm_muted = not bgm_muted
	bgm_player.stream_paused = bgm_muted
	return bgm_muted
