extends Node

const MENU_MUSIC: AudioStream = preload("res://assets/audio/Music/main_menu_bgm.ogg")

var _player: AudioStreamPlayer2D


func _ready() -> void:
	_player = AudioStreamPlayer2D.new()
	_player.stream = MENU_MUSIC
	_player.set("parameters/looping", true)
	add_child(_player)


func play_menu_music() -> void:
	if not _player.playing:
		_player.play()


func stop_menu_music() -> void:
	if _player.playing:
		_player.stop()
