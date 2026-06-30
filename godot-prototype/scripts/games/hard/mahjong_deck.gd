class_name MahjongDeck
extends RefCounted

const ELEMENTS := ["fire", "earth", "gold"]
const ELEMENT_LABELS := { "fire": "火", "earth": "土", "gold": "金", "honor": "番" }
const HONORS := ["东", "南", "西", "北", "中", "发", "白"]
const WINDS := ["东", "南", "西", "北"]
const HAND_LIMIT := 10


static func build_deck(honor_elements: Dictionary) -> Array:
	var deck := []
	for honor in HONORS:
		honor_elements[honor] = pick(ELEMENTS)
	for element in ELEMENTS:
		for rank in range(1, 10):
			for _copy in range(4):
				deck.append(create_tile(element, rank, honor_elements))
	for honor in HONORS:
		for _copy in range(4):
			deck.append(create_tile("honor", honor, honor_elements))
	shuffle(deck)
	return deck


static func create_tile(element: String, rank, honor_elements: Dictionary) -> Dictionary:
	var is_honor := element == "honor"
	var actual_element: String = honor_elements[rank] if is_honor else element
	return {
		"uid": "%s-%s-%d" % [element, str(rank), randi()],
		"key": "%s-%s" % [element, str(rank)],
		"element": element,
		"actual_element": actual_element,
		"rank": rank,
		"chips": 12 if is_honor and rank in ["中", "发", "白"] else (10 if is_honor else int(rank))
	}


static func refill_hand(hand: Array, deck: Array) -> void:
	while hand.size() < HAND_LIMIT and deck.size() > 0:
		hand.append(deck.pop_back())


static func random_tile_key() -> String:
	if randf() < 0.78:
		return "%s-%d" % [pick(ELEMENTS), randi_range(1, 9)]
	return "honor-%s" % pick(HONORS)


static func tile_name_from_key(key: String) -> String:
	var parts := key.split("-")
	if parts.size() < 2:
		return key
	return parts[1] if parts[0] == "honor" else "%s%s" % [ELEMENT_LABELS.get(parts[0], parts[0]), parts[1]]


static func tile_face_key(tile: Dictionary) -> String:
	return "honor-%s" % str(tile.rank) if tile.element == "honor" else "%s-%s" % [tile.actual_element, str(tile.rank)]


static func tile_badge(tile: Dictionary, battle: Dictionary) -> String:
	var badges := []
	if tile.key == battle.dora_key:
		badges.append("宝")
	if tile.element == "honor" and (tile.rank == battle.round_wind or tile.rank == battle.seat_wind or tile.rank in ["中", "发", "白"]):
		badges.append("役")
	return "".join(badges)


static func remaining_same(tile: Dictionary, deck: Array) -> int:
	var face_key := tile_face_key(tile)
	var count := 0
	for other in deck:
		if tile_face_key(other) == face_key:
			count += 1
	return count


static func sort_tiles(tiles: Array) -> void:
	tiles.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var order := { "fire": 0, "earth": 1, "gold": 2, "honor": 3 }
		if order[a.element] != order[b.element]:
			return order[a.element] < order[b.element]
		return str(a.rank).naturalnocasecmp_to(str(b.rank)) < 0
	)


static func pick(items: Array):
	return items[randi_range(0, items.size() - 1)]


static func shuffle(items: Array) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := randi_range(0, i)
		var temp = items[i]
		items[i] = items[j]
		items[j] = temp

