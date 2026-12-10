extends Node
class_name DaySystem

signal day_changed(day: int, day_name: String)
signal game_won # Optional signal for modular listeners


const MINUTES_PER_DAY: float = 1.5
const QTE_CUTOFF_MINUTES: float = 15.0 / 60.0
const END_OF_CLASSES_SCENE: PackedScene = preload("res://scenes/dialogue/end_of_classes.tscn")
const FRIEND_HANGOUT_SELECTION_SCENE: PackedScene = preload("res://scenes/dialogue/friend_hangout_selection.tscn")
const FRIEND_HANGOUT_SCENE: PackedScene = preload("res://scenes/dialogue/friend_hangout.tscn")

var current_day: int = 1

@onready var day_label: Label = $Label

@onready var recruitment_system: Node = get_node("../RecruitmentSystem")
@onready var qte_queue_manager: QTEQueueManager = get_node("../QTEQueueManager")
@onready var bgm: AudioStreamPlayer2D = get_node("../../BGM")
@onready var day_intro_cutscene: DayIntroCutscene = get_node("../../DayIntroCutscene")


func _ready() -> void:
	current_day = get_day()
	update_day_label()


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
		if current_day == 10:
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
	bgm.play()

	if current_day < 10:
		var eligible_friends := _get_eligible_hangout_friends()
		var selected_friend := await _show_friend_selection(eligible_friends)

		if is_instance_valid(selected_friend):
			await _play_hangout(selected_friend)

		await day_intro_cutscene.play_day_intro(current_day)

	qte_queue_manager.set_qtes_blocked(false)
	Player.resume_time()


func _get_eligible_hangout_friends() -> Array[FriendData]:
	var eligible_friends: Array[FriendData] = []

	for friend in Player.recruited_friends:
		if not Player.completed_hangouts.has(friend):
			eligible_friends.append(friend)

	eligible_friends.shuffle()

	if eligible_friends.size() > 3:
		eligible_friends.resize(3)

	return eligible_friends


func _show_friend_selection(friends: Array[FriendData]) -> FriendData:
	var selection: CanvasLayer = FRIEND_HANGOUT_SELECTION_SCENE.instantiate()
	get_tree().current_scene.add_child(selection)
	selection.call("setup", friends)

	var selected_friend: FriendData = await Signal(selection, "selection_finished")
	selection.queue_free()

	return selected_friend


func _play_hangout(friend: FriendData) -> void:
	var main_scene: Node = get_tree().current_scene
	var hangout: CanvasLayer = FRIEND_HANGOUT_SCENE.instantiate()
	hangout.process_mode = Node.PROCESS_MODE_ALWAYS
	hangout.call("setup", friend)

	main_scene.hide()
	get_tree().paused = true
	get_tree().root.add_child(hangout)
	get_tree().current_scene = hangout

	await Signal(hangout, "hangout_finished")

	hangout.queue_free()
	get_tree().current_scene = main_scene
	main_scene.show()
	get_tree().paused = false

	friend.connection = mini(friend.connection + 50, 100)
	Player.completed_hangouts.append(friend)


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
