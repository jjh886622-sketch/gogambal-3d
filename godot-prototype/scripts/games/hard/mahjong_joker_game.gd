extends RefCounted

const MahjongDeck = preload("res://scripts/games/hard/mahjong_deck.gd")
const MahjongScoring = preload("res://scripts/games/hard/mahjong_scoring.gd")

const BASE_PLAYS := 3
const BASE_DISCARDS := 5
const PREP_COSTS := { "discard": 100, "play": 150, "dora": 200 }

var battle := {}
var dojo_level := 1


static func target_score(game_type: String, total_building_level: int) -> int:
	if game_type == "boss":
		return 760
	return 300 + max(0, total_building_level - 3) * 10


static func estimate_score(choice: Dictionary, dojo_level: int, used_card := false) -> int:
	var card_boost := 1.4 if used_card else 1.0
	return roundi(choice.chips * choice.mult * (1.0 + (dojo_level - 1) * 0.14) * card_boost)


static func success_chance(choice: Dictionary, game_type: String, used_card := false) -> float:
	return min(0.98, choice.risk + (0.18 if used_card and game_type != "boss" else 0.0))


func start_round(game_type: String, target: int, current_dojo_level: int, used_card := false) -> void:
	dojo_level = current_dojo_level
	var honor_elements := {}
	battle = {
		"type": game_type,
		"title": "最终Boss牌局" if game_type == "boss" else "麻将快战",
		"target": target,
		"score": 0.0,
		"plays": BASE_PLAYS,
		"discards": BASE_DISCARDS + (1 if used_card else 0),
		"hand": [],
		"deck": MahjongDeck.build_deck(honor_elements),
		"discard_pile": [],
		"melds": [],
		"selected": {},
		"honor_elements": honor_elements,
		"round_wind": MahjongDeck.pick(MahjongDeck.WINDS),
		"seat_wind": MahjongDeck.pick(MahjongDeck.WINDS),
		"dora_key": MahjongDeck.random_tile_key(),
		"prep": { "dora_boost": used_card }
	}
	MahjongDeck.refill_hand(battle.hand, battle.deck)


func has_round() -> bool:
	return not battle.is_empty()


func toggle_select(uid: String) -> void:
	if not has_round():
		return
	if battle.selected.has(uid):
		battle.selected.erase(uid)
	else:
		battle.selected[uid] = true


func clear_selection() -> void:
	if has_round():
		battle.selected.clear()


func selected_tiles() -> Array:
	if not has_round():
		return []
	var tiles := []
	for tile in battle.hand:
		if battle.selected.has(tile.uid):
			tiles.append(tile)
	return tiles


func preview() -> Dictionary:
	var tiles := selected_tiles()
	if tiles.is_empty():
		return { "label": "", "score": 0.0, "formula": "选择2-4张打出牌型，或弃掉1-5张找更好的组合。", "tiles": [] }
	if tiles.size() < 2:
		return { "label": "", "score": 0.0, "formula": "已选1张。打出需要选2-4张，弃牌可选1-5张。", "tiles": tiles }
	if tiles.size() > 4:
		return { "label": "", "score": 0.0, "formula": "已选%d张。打出最多4张，可以弃掉1-5张。" % tiles.size(), "tiles": tiles }
	return MahjongScoring.classify(tiles, battle, dojo_level)


func can_play() -> bool:
	var count := selected_tiles().size()
	return count >= 2 and count <= 4 and battle.plays > 0


func can_discard() -> bool:
	var count := selected_tiles().size()
	return count >= 1 and count <= 5 and battle.discards > 0


func play_selected() -> Dictionary:
	if not can_play():
		return {}
	var tiles := selected_tiles()
	var meld := MahjongScoring.classify(tiles, battle, dojo_level)
	battle.plays -= 1
	battle.score += float(meld.score)
	battle.melds.append(meld)
	remove_from_hand(tiles)
	clear_selection()
	MahjongDeck.refill_hand(battle.hand, battle.deck)
	return meld


func discard_selected() -> Array:
	if not can_discard():
		return []
	var tiles := selected_tiles()
	battle.discards -= 1
	battle.discard_pile.append_array(tiles)
	remove_from_hand(tiles)
	clear_selection()
	MahjongDeck.refill_hand(battle.hand, battle.deck)
	return tiles


func sort_hand() -> void:
	if has_round():
		MahjongDeck.sort_tiles(battle.hand)


func prep_cost(kind: String) -> int:
	return int(PREP_COSTS.get(kind, 0))


func can_buy_prep(kind: String, gold: int) -> bool:
	if not has_round() or battle.melds.size() > 0:
		return false
	if kind == "dora" and battle.prep.dora_boost:
		return false
	return gold >= prep_cost(kind)


func buy_prep(kind: String) -> void:
	if kind == "discard":
		battle.discards += 2
	elif kind == "play":
		battle.plays += 1
	elif kind == "dora":
		battle.prep.dora_boost = true


func reward_multiplier() -> float:
	if not has_round():
		return 1.0
	return MahjongScoring.reward_multiplier(float(battle.score), int(battle.target))


func finish_round() -> Dictionary:
	var result := battle.duplicate(true)
	result["reward_multiplier"] = reward_multiplier()
	battle = {}
	return result


func remove_from_hand(tiles: Array) -> void:
	var ids := {}
	for tile in tiles:
		ids[tile.uid] = true
	battle.hand = battle.hand.filter(func(tile: Dictionary) -> bool:
		return not ids.has(tile.uid)
	)
