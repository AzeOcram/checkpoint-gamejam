extends Node
class_name DaySystem

signal day_changed(day: int, day_name: String)
signal game_won # Optional signal for modular listeners


const MINUTES_PER_DAY: float = 1.5
const LAST_DAY: int = 10
const QTE_CUTOFF_MINUTES: float = 15.0 / 60.0
const END_OF_CLASSES_SCENE: PackedScene = preload("res://scenes/dialogue/end_of_classes.tscn")
const FRIEND_HANGOUT_SELECTION_SCENE: PackedScene = preload("res://scenes/dialogue/friend_hangout_selection.tscn")

var current_day: int = 1

@onready var day_label: Label = $Label

@onready var recruitment_system: Node = get_node("../RecruitmentSystem")
@onready var qte_queue_manager: QTEQueueManager = get_node("../QTEQueueManager")
@onready var bgm: AudioStreamPlayer2D = get_node("../../BGM")
@onready var day_intro_cutscene: DayIntroCutscene = get_node("../../DayIntroCutscene")


func _ready() -> void:
	current_day = get_day()
	update_day_label()

	if Player.resume_after_day_transition:
		qte_queue_manager.set_qtes_blocked(true)
		call_deferred("_resume_after_day_transition")


func _process(_delta: float) -> void:
	var remaining_day_time := (current_day * MINUTES_PER_DAY) - Player.play_time

	if remaining_day_time <= QTE_CUTOFF_MINUTES:
		qte_queue_manager.set_qtes_blocked(true)

	var new_day := get_day()

	if new_day != current_day:
		current_day = new_day
		
		update_day_label()
		
		print("DAY CHANGED!")
		print("Day ", current_day, " - ", get_day_name())
		
		day_changed.emit(current_day, get_day_name())

		await _show_end_of_classes()
		
		# Win Condition Check
		if current_day == LAST_DAY:
			_handle_victory()


func _show_end_of_classes() -> void:
	Player.pause_time()
	qte_queue_manager.set_qtes_blocked(true)

	while (
		is_instance_valid(qte_queue_manager.active_qte)
		or is_instance_valid(get_tree().root.find_child("QTEStartingScreen", true, false))
	):
		await get_tree().process_frame

	bgm.stop()

	var end_of_classes := END_OF_CLASSES_SCENE.instantiate()
	get_tree().current_scene.add_child(end_of_classes)

	await end_of_classes.animation_finished

	end_of_classes.queue_free()

	if current_day < LAST_DAY:
		Player.pending_hangout_friend = null
		Player.resume_after_day_transition = true
		get_tree().change_scene_to_packed(FRIEND_HANGOUT_SELECTION_SCENE)
		return

	bgm.play()
	qte_queue_manager.set_qtes_blocked(false)
	Player.resume_time()


func _resume_after_day_transition() -> void:
	await day_intro_cutscene.play_day_intro(current_day)
	qte_queue_manager.set_qtes_blocked(false)
	Player.resume_time()
	Player.resume_after_day_transition = false


func _handle_victory() -> void:
	print("VICTORY! Player survived until Day 10!")
	while is_instance_valid(qte_queue_manager.active_qte) or not qte_queue_manager.qte_queue.is_empty():
		await get_tree().process_frame
	
	var ending := determine_ending()
	print("PLAYER ENDING: ", ending)

	Player.ending_title = ending

	game_won.emit()
	get_tree().change_scene_to_file("res://scenes/main/victory.tscn")


func get_day() -> int:
	return int(Player.play_time / MINUTES_PER_DAY) + 1


func get_day_name() -> String:
	var days := [
		"Monday",
		"Tuesday",
		"Wednesday",
		"Thursday",
		"Friday"
	]

	var index := (current_day - 1) % days.size()

	return days[index]


func update_day_label() -> void:
	day_label.text = "Day " + str(current_day) + " - " + get_day_name()

func determine_ending() -> String:
	var friends: Array[FriendNode] = recruitment_system.friends
	var friend_count := friends.size()

	# Delinquent: Recruited at least one bully with positive connection.
	for friend in friends:
		if friend.data.desc in ["Bully Guy", "Bully Girl"]:
			if friend.data.connection > 0:
				return "Delinquent"

	# No Friends
	if friend_count == 0:
		return "No Friends"

	# Social Butterfly
	if friend_count > 25:
		return "Social Butterfly"

	# Few Friends (includes exactly 25)
	return "Few Friends"
