extends Node

const MUSIC_TRACKS := {
	"hall": "res://assets/audio/bgm_relic_hall.ogg",
	"arena": "res://assets/audio/bgm_neon_arena.ogg",
	"workshop": "res://assets/audio/bgm_brass_workshop.ogg",
}

var active_track := ""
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

	play_music("hall")

	if ResourceLoader.exists("res://assets/audio/sfx_click.wav"):
		sfx_click = load("res://assets/audio/sfx_click.wav")
	if ResourceLoader.exists("res://assets/audio/sfx_summon.wav"):
		sfx_summon = load("res://assets/audio/sfx_summon.wav")
	if ResourceLoader.exists("res://assets/audio/sfx_clash.wav"):
		sfx_clash = load("res://assets/audio/sfx_clash.wav")

func play_music(track: String) -> void:
	if track == active_track or not MUSIC_TRACKS.has(track):
		return
	var stream := load(MUSIC_TRACKS[track]) as AudioStreamOggVorbis
	if stream == null:
		return
	stream.loop = true
	bgm_player.stream = stream
	bgm_player.play()
	bgm_player.stream_paused = bgm_muted
	active_track = track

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
