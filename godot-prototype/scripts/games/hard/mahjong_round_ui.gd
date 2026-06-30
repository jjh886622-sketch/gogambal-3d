class_name MahjongRoundUI
extends CanvasLayer

const MahjongDeck = preload("res://scripts/games/hard/mahjong_deck.gd")
const PANEL_WIDTH := 520.0
const PANEL_MARGIN_TOP := 10.0

signal tile_toggled(uid: String)
signal play_requested
signal discard_requested
signal sort_requested
signal prep_requested(kind: String)
signal finish_requested

var panel: PanelContainer
var title_label: Label
var score_label: Label
var mult_label: Label
var plays_label: Label
var discards_label: Label
var round_wind_label: Label
var seat_wind_label: Label
var dora_label: Label
var hand_box: GridContainer
var preview_label: Label
var meld_count_label: Label
var melds_box: VBoxContainer
var play_button: Button
var discard_button: Button
var finish_button: Button
var settle_hint_label: Label
var hand_buttons: Array = []
var meld_labels: Array = []
var prep_buttons := {}
var tile_style_cache := {}
var rules_visible := false
var actions_locked := false


func _ready() -> void:
	layer = 20
	visible = false
	build_ui()
	center_panel()


func center_panel() -> void:
	if not panel:
		return
	var viewport_width: float = get_viewport().get_visible_rect().size.x
	var side: float = max(8.0, floor((viewport_width - PANEL_WIDTH) * 0.5))
	panel.offset_left = side
	panel.offset_right = -(viewport_width - side - PANEL_WIDTH)


func build_ui() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.58)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.offset_left = 100
	panel.offset_top = PANEL_MARGIN_TOP
	panel.offset_right = -100
	panel.offset_bottom = -10
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	apply_panel_style(panel, Color(0.03, 0.04, 0.05, 0.96), Color(0.08, 0.58, 0.46, 0.55), 8, 6)
	add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	panel.add_child(root)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	root.add_child(title_row)
	title_label = Label.new()
	title_label.add_theme_font_size_override("font_size", 17)
	title_label.custom_minimum_size = Vector2(0, 28)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title_label)
	finish_button = Button.new()
	finish_button.text = "快速结束"
	finish_button.custom_minimum_size = Vector2(92, 30)
	apply_action_style(finish_button, Color(0.34, 0.08, 0.08), Color(1.0, 0.36, 0.36))
	finish_button.pressed.connect(func() -> void:
		finish_requested.emit()
	)
	title_row.add_child(finish_button)

	var header := GridContainer.new()
	header.columns = 4
	header.add_theme_constant_override("h_separation", 4)
	root.add_child(header)
	score_label = stat_label(header, "当前分数")
	mult_label = stat_label(header, "奖励倍率")
	plays_label = stat_label(header, "剩余出牌")
	discards_label = stat_label(header, "剩余弃牌")

	var mini := GridContainer.new()
	mini.columns = 3
	mini.add_theme_constant_override("h_separation", 4)
	root.add_child(mini)
	round_wind_label = stat_label(mini, "场风")
	seat_wind_label = stat_label(mini, "门风")
	dora_label = stat_label(mini, "宝牌")

	var prep_panel := PanelContainer.new()
	root.add_child(prep_panel)
	var prep_root := VBoxContainer.new()
	prep_root.add_theme_constant_override("separation", 6)
	prep_panel.add_child(prep_root)
	var prep_title := Label.new()
	prep_title.text = "战前购买"
	prep_title.add_theme_font_size_override("font_size", 13)
	prep_root.add_child(prep_title)
	var prep_row := GridContainer.new()
	prep_row.columns = 3
	prep_row.add_theme_constant_override("h_separation", 4)
	prep_root.add_child(prep_row)
	for item in [
		{ "kind": "discard", "label": "+2弃牌 · 100金币" },
		{ "kind": "play", "label": "+1出牌 · 150金币" },
		{ "kind": "dora", "label": "宝牌强化 · 200金币" }
	]:
		var button := Button.new()
		button.text = item.label
		button.custom_minimum_size = Vector2(158, 34)
		button.add_theme_font_size_override("font_size", 11)
		apply_action_style(button, Color(0.16, 0.22, 0.3), Color(0.95, 0.72, 0.2))
		button.pressed.connect(func(kind: String = item.kind) -> void:
			prep_requested.emit(kind)
		)
		prep_row.add_child(button)
		prep_buttons[item.kind] = button

	var hand_title := Label.new()
	hand_title.text = "手牌 · 选2-4张出组，或弃1-5张"
	hand_title.add_theme_font_size_override("font_size", 13)
	root.add_child(hand_title)
	hand_box = GridContainer.new()
	hand_box.columns = 5
	hand_box.custom_minimum_size = Vector2(0, 150)
	hand_box.add_theme_constant_override("h_separation", 4)
	hand_box.add_theme_constant_override("v_separation", 4)
	root.add_child(hand_box)
	create_hand_buttons()

	var action_row := GridContainer.new()
	action_row.columns = 2
	action_row.add_theme_constant_override("h_separation", 4)
	action_row.add_theme_constant_override("v_separation", 4)
	root.add_child(action_row)
	play_button = Button.new()
	play_button.text = "打出选中组"
	play_button.custom_minimum_size = Vector2(246, 38)
	play_button.add_theme_font_size_override("font_size", 13)
	apply_action_style(play_button, Color(0.18, 0.42, 0.32), Color(0.35, 1.0, 0.72))
	play_button.pressed.connect(func() -> void:
		play_requested.emit()
	)
	action_row.add_child(play_button)
	discard_button = Button.new()
	discard_button.text = "弃掉选中牌"
	discard_button.custom_minimum_size = Vector2(246, 38)
	discard_button.add_theme_font_size_override("font_size", 13)
	apply_action_style(discard_button, Color(0.36, 0.18, 0.16), Color(0.94, 0.34, 0.22))
	discard_button.pressed.connect(func() -> void:
		discard_requested.emit()
	)
	action_row.add_child(discard_button)
	var sort_button := Button.new()
	sort_button.text = "整理"
	sort_button.custom_minimum_size = Vector2(246, 36)
	sort_button.add_theme_font_size_override("font_size", 13)
	apply_action_style(sort_button, Color(0.12, 0.18, 0.25), Color(0.28, 0.67, 1.0))
	sort_button.pressed.connect(func() -> void:
		sort_requested.emit()
	)
	action_row.add_child(sort_button)
	var rules_button := Button.new()
	rules_button.text = "牌型说明"
	rules_button.custom_minimum_size = Vector2(246, 36)
	rules_button.add_theme_font_size_override("font_size", 13)
	apply_action_style(rules_button, Color(0.12, 0.18, 0.25), Color(0.72, 0.42, 1.0))
	rules_button.pressed.connect(toggle_rules)
	action_row.add_child(rules_button)
	settle_hint_label = Label.new()
	settle_hint_label.text = "出牌次数用完后自动结算，也可快速结束"
	settle_hint_label.custom_minimum_size = Vector2(0, 22)
	settle_hint_label.add_theme_font_size_override("font_size", 12)
	settle_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(settle_hint_label)

	preview_label = Label.new()
	preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview_label.custom_minimum_size = Vector2(0, 48)
	preview_label.add_theme_font_size_override("font_size", 12)
	root.add_child(preview_label)

	var meld_head := HBoxContainer.new()
	root.add_child(meld_head)
	var meld_title := Label.new()
	meld_title.text = "本场出组"
	meld_title.custom_minimum_size = Vector2(540, 24)
	meld_head.add_child(meld_title)
	meld_count_label = Label.new()
	meld_head.add_child(meld_count_label)

	melds_box = VBoxContainer.new()
	melds_box.add_theme_constant_override("separation", 6)
	root.add_child(melds_box)
	create_meld_labels()


func stat_label(parent: Container, caption: String) -> Label:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(124, 34)
	var small := Label.new()
	small.text = caption
	small.add_theme_font_size_override("font_size", 9)
	var value := Label.new()
	value.text = "-"
	value.add_theme_font_size_override("font_size", 12)
	box.add_child(small)
	box.add_child(value)
	parent.add_child(box)
	return value


func show_round() -> void:
	center_panel()
	visible = true


func hide_round() -> void:
	visible = false


func set_actions_locked(locked: bool) -> void:
	actions_locked = locked
	for button in hand_buttons:
		button.disabled = locked
	if play_button:
		play_button.disabled = locked
	if discard_button:
		discard_button.disabled = locked
	for kind in prep_buttons.keys():
		prep_buttons[kind].disabled = locked


func render(game, gold: int) -> void:
	if not game.has_round():
		hide_round()
		return
	center_panel()
	show_round()
	var b: Dictionary = game.battle
	title_label.text = "%s · 目标 %d" % [b.title, b.target]
	score_label.text = str(floori(float(b.score)))
	mult_label.text = "×%.1f" % game.reward_multiplier()
	plays_label.text = str(b.plays)
	discards_label.text = str(b.discards)
	round_wind_label.text = b.round_wind
	seat_wind_label.text = b.seat_wind
	dora_label.text = MahjongDeck.tile_name_from_key(b.dora_key)
	render_hand(game)
	var preview: Dictionary = game.preview()
	preview_label.text = preview.formula if preview.label == "" else "%s：%s，预计 +%d 分。" % [preview.label, preview.formula, floori(float(preview.score))]
	meld_count_label.text = "%d / %d" % [b.melds.size(), game.BASE_PLAYS]
	render_melds(b.melds)
	play_button.disabled = actions_locked or not game.can_play()
	discard_button.disabled = actions_locked or not game.can_discard()
	update_action_labels(game)
	for kind in prep_buttons.keys():
		prep_buttons[kind].disabled = actions_locked or not game.can_buy_prep(kind, gold)


func render_hand(game) -> void:
	var b: Dictionary = game.battle
	for i in hand_buttons.size():
		var button: Button = hand_buttons[i]
		if i < b.hand.size():
			var tile: Dictionary = b.hand[i]
			update_tile_button(button, tile, b, false)
			button.visible = true
			button.disabled = actions_locked
		else:
			button.visible = false
			button.remove_meta("uid")


func render_melds(melds: Array) -> void:
	for i in meld_labels.size():
		var label: Label = meld_labels[i]
		if i < melds.size():
			var meld: Dictionary = melds[i]
			label.text = "%s +%d · %s" % [meld.label, floori(float(meld.score)), meld.formula]
			label.visible = true
		elif i == 0 and melds.is_empty():
			label.text = "本场出组会显示在这里。"
			label.visible = true
		else:
			label.visible = false


func create_hand_buttons() -> void:
	for i in range(MahjongDeck.HAND_LIMIT):
		var button := Button.new()
		button.custom_minimum_size = Vector2(94, 70)
		button.add_theme_font_size_override("font_size", 14)
		button.toggle_mode = false
		button.pressed.connect(func(index: int = i) -> void:
			if index < hand_buttons.size():
				var current_button: Button = hand_buttons[index]
				if current_button.visible and current_button.has_meta("uid"):
					tile_toggled.emit(str(current_button.get_meta("uid")))
		)
		hand_box.add_child(button)
		hand_buttons.append(button)


func create_meld_labels() -> void:
	for _i in range(6):
		var label := Label.new()
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.visible = false
		melds_box.add_child(label)
		meld_labels.append(label)


func update_tile_button(button: Button, tile: Dictionary, battle: Dictionary, small: bool) -> void:
	button.set_meta("uid", tile.uid)
	button.custom_minimum_size = Vector2(94, 70) if not small else Vector2(42, 58)
	var selected: bool = battle.selected.has(tile.uid)
	var badge: String = MahjongDeck.tile_badge(tile, battle)
	var element_label: String = "番" if tile.element == "honor" else MahjongDeck.ELEMENT_LABELS[tile.actual_element]
	var remain: int = MahjongDeck.remaining_same(tile, battle.deck)
	button.text = "%s%s\n%s\n剩%d" % [badge, "\n" if badge != "" else "", "%s %s" % [element_label, str(tile.rank)], remain]
	apply_tile_style(button, tile, selected)


func update_action_labels(game) -> void:
	var selected_count: int = game.selected_tiles().size()
	if selected_count < 2:
		play_button.text = "需选2-4张"
	elif selected_count > 4:
		play_button.text = "出牌最多4张"
	else:
		play_button.text = "打出%d张" % selected_count
	discard_button.text = "弃掉%d张" % selected_count if selected_count > 0 and selected_count <= 5 else "弃掉选中牌"


func toggle_rules() -> void:
	rules_visible = not rules_visible
	preview_label.text = "废牌：低分保底。对子：2张同牌。顺子：同元素连续3张。刻子：3张同牌。四同：4张同牌。役牌/宝牌会给额外筹码和倍率。" if rules_visible else preview_label.text


func apply_action_style(button: Button, base: Color, accent: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = base
	normal.border_color = accent
	normal.border_width_left = 2
	normal.border_width_top = 2
	normal.border_width_right = 2
	normal.border_width_bottom = 2
	normal.corner_radius_top_left = 6
	normal.corner_radius_top_right = 6
	normal.corner_radius_bottom_left = 6
	normal.corner_radius_bottom_right = 6
	var hover := normal.duplicate()
	hover.bg_color = base.lightened(0.12)
	var pressed := normal.duplicate()
	pressed.bg_color = accent.darkened(0.35)
	var disabled := normal.duplicate()
	disabled.bg_color = Color(0.08, 0.09, 0.11)
	disabled.border_color = Color(0.22, 0.24, 0.27)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)


func apply_panel_style(panel_node: PanelContainer, bg: Color, border: Color, radius := 8, margin := 8) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = margin
	style.content_margin_top = margin
	style.content_margin_right = margin
	style.content_margin_bottom = margin
	panel_node.add_theme_stylebox_override("panel", style)


func apply_tile_style(button: Button, tile: Dictionary, selected: bool) -> void:
	var element_colors := {
		"fire": Color(0.94, 0.34, 0.22),
		"earth": Color(0.38, 0.86, 0.55),
		"gold": Color(0.95, 0.72, 0.2),
		"honor": Color(0.72, 0.42, 1.0)
	}
	var element_key: String = tile.actual_element if tile.element != "honor" else "honor"
	var accent: Color = element_colors.get(element_key, Color(0.28, 0.67, 1.0))
	var state_key := "%s_%s" % [element_key, "selected" if selected else "normal"]
	if not tile_style_cache.has(state_key):
		tile_style_cache[state_key] = make_tile_style_set(accent, selected)
	var styles: Dictionary = tile_style_cache[state_key]
	button.add_theme_stylebox_override("normal", styles.normal)
	button.add_theme_stylebox_override("hover", styles.hover)
	button.add_theme_stylebox_override("pressed", styles.pressed)
	button.add_theme_stylebox_override("focus", styles.focus)


func make_tile_style_set(accent: Color, selected: bool) -> Dictionary:
	var normal := StyleBoxFlat.new()
	normal.bg_color = accent.darkened(0.28) if selected else Color(0.1, 0.13, 0.17)
	normal.border_color = accent
	normal.border_width_left = 4 if selected else 2
	normal.border_width_top = 7 if selected else 5
	normal.border_width_right = 4 if selected else 2
	normal.border_width_bottom = 4 if selected else 2
	normal.corner_radius_top_left = 7
	normal.corner_radius_top_right = 7
	normal.corner_radius_bottom_left = 7
	normal.corner_radius_bottom_right = 7
	var hover := normal.duplicate()
	hover.bg_color = Color(0.16, 0.2, 0.25)
	var pressed := normal.duplicate()
	pressed.bg_color = accent.darkened(0.42)
	return {
		"normal": normal,
		"hover": hover,
		"pressed": pressed,
		"focus": normal
	}
