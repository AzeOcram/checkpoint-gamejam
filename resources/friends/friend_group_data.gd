@tool
extends Resource
class_name FriendGroupData

# Friend group identity
@export var group_name: String = "Friend Group"

# Group recruitment
@export var members: Array[FriendData] = []
@export var group_recruitment_cost: int = 0
