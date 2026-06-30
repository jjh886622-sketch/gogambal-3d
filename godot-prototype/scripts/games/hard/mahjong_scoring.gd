class_name MahjongScoring
extends RefCounted

const MahjongDeck = preload("res://scripts/games/hard/mahjong_deck.gd")


static func classify(tiles: Array, battle: Dictionary, dojo_level: int) -> Dictionary:
	var sorted := tiles.duplicate()
	MahjongDeck.sort_tiles(sorted)
	var chips := 0
	for tile in sorted:
		chips += int(tile.chips)
	var same_face := sorted.size() > 0
	var same_element := sorted.size() > 0
	for tile in sorted:
		same_face = same_face and MahjongDeck.tile_face_key(tile) == MahjongDeck.tile_face_key(sorted[0])
		same_element = same_element and tile.actual_element == sorted[0].actual_element
	var all_number := sorted.all(func(tile: Dictionary) -> bool:
		return tile.element != "honor"
	)
	var is_sequence := false
	if sorted.size() == 3 and all_number and same_element:
		is_sequence = int(sorted[1].rank) == int(sorted[0].rank) + 1 and int(sorted[2].rank) == int(sorted[1].rank) + 1

	var label := "废牌"
	var add := 0
	var mult := 0.25
	if sorted.size() == 2 and same_face:
		label = "对子"
		mult = 1.0
	elif is_sequence:
		label = "顺子"
		add = 10
		mult = 1.5
	elif sorted.size() == 3 and same_face:
		label = "番子刻" if sorted[0].element == "honor" else "刻子"
		add = 15
		mult = 2.0
	elif sorted.size() == 4 and same_face:
		label = "四同"
		add = 30
		mult = 3.0

	var special := special_bonus(sorted, battle)
	add += int(special.chips)
	mult += float(special.mult)
	var element_bonus := 1.25 if same_element else 1.0
	var dojo_bonus := 1.0 + float(dojo_level - 1) * 0.12
	var score: float = max(0.0, float(chips + add) * mult * element_bonus * dojo_bonus)
	return {
		"label": label,
		"tiles": sorted,
		"score": score,
		"formula": "(%d+%d) ×%.1f ×元素%.2f ×建筑%.2f%s" % [
			chips,
			add,
			mult,
			element_bonus,
			dojo_bonus,
			" · %s" % special.label if special.label != "" else ""
		]
	}


static func special_bonus(tiles: Array, battle: Dictionary) -> Dictionary:
	var chips := 0
	var mult := 0.0
	var labels := []
	var dora := 0
	for tile in tiles:
		if tile.key == battle.dora_key:
			dora += 1
	if dora > 0:
		var boost := 2 if battle.prep.dora_boost else 1
		chips += dora * 12 * boost
		mult += dora * 0.25 * boost
		labels.append("宝牌×%d%s" % [dora, "强化" if boost > 1 else ""])

	var all_same_honor := tiles.size() >= 2
	for tile in tiles:
		all_same_honor = all_same_honor and tile.element == "honor" and tile.key == tiles[0].key
	if all_same_honor:
		var honor = tiles[0].rank
		var yaku := 0
		if honor in ["中", "发", "白"]:
			yaku += 1
		if honor == battle.round_wind:
			yaku += 1
		if honor == battle.seat_wind:
			yaku += 1
		if yaku > 0:
			chips += yaku * 18
			mult += yaku * 0.45
			labels.append("%s役牌" % honor)

	return { "chips": chips, "mult": mult, "label": "、".join(labels) }


static func reward_multiplier(score: float, target: int) -> float:
	if score >= target * 1.6:
		return 3.0
	if score >= target:
		return 2.0
	if score >= target * 0.55:
		return 1.4
	return 1.0
