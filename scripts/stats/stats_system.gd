
extends Node

signal stats_changed


# Stats System
#
# Owns stat upgrades: levels, costs, caps, spending Energy and the Luck roll.
# The actual stat values are stored in Player.
# Energy is spent through EnergySystem.

# shortcut: placeholder caps and base costs, tune once balancing starts.
# Non-Luck levels come from Player; Luck shop progress is tracked as an integer to avoid float rounding.
const STATS := {
	"energy_per_tap": {
		"name": "Energy Per Tap",
		"start": 1,
		"max": 10,
		"base_cost": 10,
		"upgrade": "upgrade_energy_per_tap",
	},
	"luck": {
		"name": "Luck",
		"start": 0,
		"max": 10,
		"base_cost": 25,
		"upgrade": "upgrade_luck",
	},
	"max_hp": {
		"name": "Max HP",
		"start": 3,
		"max": 5,
		"base_cost": 50,
		"upgrade": "upgrade_max_hp",
	},
}

# Friend and shop Luck stack; the skip chance stops here so event QTEs keep appearing.
const MAX_SKIP_CHANCE := 0.5

# Shop Luck
const LUCK_UPGRADE_AMOUNT: float = 0.025

# Luck lives in two places, do not mix them up:
# - shop_luck_level: only the integer number of Luck upgrades bought in the shop (0 to 10).
# - Player.luck: total Luck, shop upgrades plus friend rewards. Skips and the UI read this one.
var shop_luck_level: int = 0
var energy_system


func setup(energy_system_ref) -> void:
	energy_system = energy_system_ref


func get_stat_ids() -> Array:
	return STATS.keys()


func get_stat_name(stat_id: String) -> String:
	return STATS[stat_id].name


# Returns the stat's current value; non-Luck values are stored in Player.
func get_value(stat_id: String) -> int:
	if stat_id == "luck":
		return shop_luck_level

	return Player.get(stat_id)


func get_level(stat_id: String) -> int:
	return get_value(stat_id) - STATS[stat_id].start


# shortcut: linear cost (base_cost * (level + 1)), swap for a curve if too cheap.
func get_cost(stat_id: String) -> int:
	return STATS[stat_id].base_cost * (get_level(stat_id) + 1)


func is_maxed(stat_id: String) -> bool:
	if stat_id == "luck":
		return shop_luck_level >= STATS[stat_id].max

	return get_value(stat_id) >= STATS[stat_id].max


func can_upgrade(stat_id: String) -> bool:
	if energy_system == null:
		return false

	return not is_maxed(stat_id) and energy_system.can_afford(get_cost(stat_id))


# Attempts to buy one upgrade.
# Returns true if the stat was upgraded.
func upgrade(stat_id: String) -> bool:
	if energy_system == null:
		return false

	if is_maxed(stat_id):
		return false

	if not energy_system.spend(get_cost(stat_id)):
		return false

	if stat_id == "luck":
		shop_luck_level += 1
		Player.upgrade_luck(LUCK_UPGRADE_AMOUNT)
	else:
		Player.call(STATS[stat_id].upgrade)

	stats_changed.emit()
	return true


# Luck check for the QTE system. Call before showing a QTE.
# Returns true if the QTE should be skipped (treat it as SUCCESS).
# The roll uses Player's current Luck and is capped by MAX_SKIP_CHANCE.
func roll_luck_skip() -> bool:
	return randf() < minf(Player.luck, MAX_SKIP_CHANCE)


# Resets shop upgrade tracking when starting a new game.
func restart() -> void:
	shop_luck_level = 0
	stats_changed.emit()
