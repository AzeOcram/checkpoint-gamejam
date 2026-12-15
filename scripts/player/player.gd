extends Node2D

# Attributes
signal hp_changed
signal game_over
signal luck_changed

const FRIEND_COLLECTION: FriendCollection = preload("res://resources/friends/collection.tres")

# Gender
enum Gender { MALE, FEMALE }
var gender: Gender = Gender.MALE

# Stats
var energy_per_tap: int = 1
var luck: float = 0.0
var hp: int = 3
var max_hp: int = 3

const MAX_LUCK: float = 0.9

# Consumables
var energy: int = 0
var social_battery: int = 0
var social_battery_per_second: int = 1

# Game Stats
var play_time: float = 0.0 # MINUTES
var progress_score: float = 0.0
var day_intro_played: bool = false
var is_time_paused: bool = false
var pending_hangout_friend: FriendData
var resume_after_day_transition: bool = false

# Friends
var recruited_friends: Array[FriendData] = []
var completed_hangouts: Array[FriendData] = []

var ending_title: String = ""

# Main Functions
func _process(delta: float) -> void:
	if not is_time_paused:
		play_time += delta / 60.0 # in minutes

func pause_time() -> void:
	is_time_paused = true


func resume_time() -> void:
	is_time_paused = false

# HP Functions
func take_damage(amount: int) -> void:
	hp = max(hp - amount, 0)
	hp_changed.emit()

	if hp == 0:
		game_over.emit()
		_handle_game_over()


func _handle_game_over() -> void:
	print("GAME OVER - Player ran out of HP!")
	get_tree().change_scene_to_file("res://scenes/main/game_over.tscn")


func heal(amount: int) -> void:
	hp = min(hp + amount, max_hp)
	hp_changed.emit()


# Stat Upgrade Functions
func upgrade_energy_per_tap(amount: int = 1) -> void:
	energy_per_tap += amount


func upgrade_luck(amount: float = 0.01) -> void:
	luck = minf(luck + amount, MAX_LUCK)
	luck_changed.emit()


func upgrade_max_hp(amount: int = 1) -> void:
	max_hp += amount
	hp = max_hp
	hp_changed.emit()


# Getters
func get_energy_per_tap() -> int:
	return energy_per_tap


func get_luck() -> float:
	return luck


func get_hp() -> int:
	return hp


func get_max_hp() -> int:
	return max_hp


func get_energy() -> int:
	return energy


func get_play_time() -> float:
	return play_time

# Restart Functions
func restart() -> void:
	FRIEND_COLLECTION.reset_friends()
	recruited_friends.clear()
	completed_hangouts.clear()
	pending_hangout_friend = null
	resume_after_day_transition = false
	ending_title = ""
	day_intro_played = false
	is_time_paused = false
	# Stats
	energy_per_tap = 1
	luck = 0.0
	hp = 3
	max_hp = 3

	# Consumables
	energy = 0
	social_battery = 0
	social_battery_per_second = 1

	# Game Stats
	play_time = 0.0
	progress_score = 0.0

	# Notify UI
	hp_changed.emit()
	luck_changed.emit()

	print("PLAYER STATS RESET!")
