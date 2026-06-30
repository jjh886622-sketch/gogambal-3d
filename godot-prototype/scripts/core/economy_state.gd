class_name EconomyState
extends RefCounted

const GameConfig = preload("res://scripts/core/game_config.gd")

var position := 0
var turn := 0
var dice := 42
var gold := 900
var material := 130
var multiplier := 1
var moving := false
var in_panel := false
var game_over := false
var tickets := 0
var support_cards := 1
var upgrade_discount := 0.0
var buildings := { "mint": 1, "yard": 1, "dojo": 1 }


func reset() -> void:
	position = 0
	turn = 0
	dice = 42
	gold = 900
	material = 130
	multiplier = 1
	moving = false
	in_panel = false
	game_over = false
	tickets = 0
	support_cards = 1
	upgrade_discount = 0.0
	buildings = { "mint": 1, "yard": 1, "dojo": 1 }


func building_cost(id: String) -> Dictionary:
	var level: int = buildings[id]
	var base: Dictionary = GameConfig.BUILDINGS[id]
	var discount: float = 1.0 - upgrade_discount
	return {
		"gold": roundi(base.gold * level * 1.12 * discount),
		"material": roundi(base.material * level * 1.1 * discount)
	}


func total_building_level() -> int:
	return int(buildings.mint + buildings.yard + buildings.dojo)


func can_challenge_boss() -> bool:
	return total_building_level() >= GameConfig.GOAL_LEVEL and tickets >= GameConfig.TICKET_GOAL


func add_gold(amount: int) -> int:
	gold = max(0, gold + amount)
	return amount


func spend_gold(amount: int) -> int:
	var spent: int = min(gold, amount)
	gold -= spent
	return spent


func add_material(amount: int) -> int:
	material = max(0, material + amount)
	return amount


func add_dice(amount: int) -> int:
	dice = max(0, dice + amount)
	return amount


func add_support_cards(amount: int) -> int:
	support_cards = max(0, support_cards + amount)
	return amount
