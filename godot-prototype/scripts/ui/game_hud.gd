class_name GameHud
extends CanvasLayer

signal roll_requested
signal boss_requested
signal reset_camera_requested
signal multiplier_selected(multiplier: int)
signal building_upgrade_requested(building_id: String)
signal option_effect_requested(effect: String)
signal reset_game_requested

const FONT_TITLE := 15
const FONT_LABEL := 8
const FONT_VALUE := 12
const FONT_HISTORY := 10
const FONT_BUTTON := 12
const FONT_PRIMARY_BUTTON := 16

var hud_labels := {}
var modal_panel: PanelContainer
var option_box: VBoxContainer
var history_box: VBoxContainer
var history_labels: Array = []
var history_messages: Array = []
var toast_panel: PanelContainer
var toast_label: Label
var toast_tween: Tween
var roll_button: Button
var boss_button: Button
var multiplier_buttons: Array = []
var upgrade_buttons := {}
var roll_value_label: Label
var phase_label: Label
var modal_title: Label
var modal_text: Label

var buildings_config := {}


func setup(buildings: Dictionary) -> void:
	buildings_config = buildings
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 12
	top.offset_top = 8
	top.offset_right = -12
	top.offset_bottom = 70
	apply_panel_style(top, Color(0.02, 0.08, 0.08, 0.86), Color(0.06, 0.86, 0.64, 0.55), 8, 8)
	root.add_child(top)

	var stats_grid := GridContainer.new()
	stats_grid.columns = 7
	stats_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_grid.add_theme_constant_override("h_separation", 4)
	stats_grid.add_theme_constant_override("v_separation", 0)
	top.add_child(stats_grid)

	for key in ["位置", "基地", "门票", "辅助卡", "骰子", "金币", "建材"]:
		var box := VBoxContainer.new()
		box.custom_minimum_size = Vector2(80, 38)
		var caption := Label.new()
		caption.text = key
		caption.add_theme_font_size_override("font_size", FONT_LABEL)
		caption.add_theme_color_override("font_color", Color(0.55, 0.86, 0.78))
		var value := Label.new()
		value.text = "-"
		value.add_theme_font_size_override("font_size", FONT_VALUE)
		value.add_theme_color_override("font_color", Color(0.94, 1.0, 0.96))
		box.add_child(caption)
		box.add_child(value)
		stats_grid.add_child(box)
		hud_labels[key] = value

	var building_positions := {
		"mint": Rect2(334, 286, 122, 74),
		"yard": Rect2(334, 420, 122, 74),
		"dojo": Rect2(334, 554, 122, 74)
	}
	for id in ["mint", "yard", "dojo"]:
		var build_panel := PanelContainer.new()
		build_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
		var rect: Rect2 = building_positions[id]
		build_panel.offset_left = rect.position.x
		build_panel.offset_top = rect.position.y
		build_panel.offset_right = rect.position.x + rect.size.x
		build_panel.offset_bottom = rect.position.y + rect.size.y
		apply_panel_style(build_panel, Color(0.02, 0.07, 0.07, 0.7), Color(0.06, 0.86, 0.64, 0.42), 7, 5)
		root.add_child(build_panel)

		var building_box := VBoxContainer.new()
		building_box.add_theme_constant_override("separation", 4)
		build_panel.add_child(building_box)
		var label := Label.new()
		label.text = buildings_config[id]["name"]
		label.add_theme_font_size_override("font_size", FONT_VALUE)
		label.add_theme_color_override("font_color", Color(0.7, 0.95, 0.88))
		var value := Label.new()
		value.text = "Lv.1"
		value.add_theme_font_size_override("font_size", FONT_LABEL)
		value.add_theme_color_override("font_color", Color(0.94, 1.0, 0.96))
		var button := Button.new()
		button.text = "升级"
		button.custom_minimum_size = Vector2(0, 24)
		button.add_theme_font_size_override("font_size", FONT_BUTTON)
		apply_button_style(button, "upgrade")
		button.pressed.connect(func(building_id: String = id) -> void:
			building_upgrade_requested.emit(building_id)
		)
		building_box.add_child(label)
		building_box.add_child(value)
		building_box.add_child(button)
		hud_labels[id] = value
		upgrade_buttons[id] = button

	var history_panel := PanelContainer.new()
	history_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	history_panel.offset_left = 12
	history_panel.offset_top = -210
	history_panel.offset_right = 240
	history_panel.offset_bottom = -86
	apply_panel_style(history_panel, Color(0.01, 0.08, 0.08, 0.52), Color(0.06, 0.86, 0.64, 0.3), 8, 8)
	root.add_child(history_panel)
	history_box = VBoxContainer.new()
	history_box.add_theme_constant_override("separation", 4)
	history_panel.add_child(history_box)
	for _i in range(4):
		var history_label := Label.new()
		history_label.visible = false
		history_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		history_label.add_theme_font_size_override("font_size", FONT_HISTORY)
		history_label.add_theme_color_override("font_color", Color(0.84, 0.96, 0.92))
		history_box.add_child(history_label)
		history_labels.append(history_label)

	toast_panel = PanelContainer.new()
	toast_panel.visible = false
	toast_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast_panel.offset_left = 28
	toast_panel.offset_top = 78
	toast_panel.offset_right = -28
	toast_panel.offset_bottom = 126
	apply_panel_style(toast_panel, Color(0.02, 0.08, 0.08, 0.86), Color(0.06, 0.86, 0.64, 0.5), 8, 10)
	root.add_child(toast_panel)
	toast_label = Label.new()
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.add_theme_font_size_override("font_size", FONT_VALUE)
	toast_label.add_theme_color_override("font_color", Color(0.94, 1.0, 0.96))
	toast_panel.add_child(toast_label)

	modal_panel = PanelContainer.new()
	modal_panel.visible = false
	modal_panel.set_anchors_preset(Control.PRESET_CENTER)
	modal_panel.offset_left = -310
	modal_panel.offset_top = -230
	modal_panel.offset_right = 310
	modal_panel.offset_bottom = 230
	apply_panel_style(modal_panel, Color(0.02, 0.06, 0.06, 0.94), Color(0.9, 0.72, 0.28, 0.7), 12, 18)
	root.add_child(modal_panel)
	var event_box := VBoxContainer.new()
	event_box.add_theme_constant_override("separation", 8)
	modal_panel.add_child(event_box)
	modal_title = Label.new()
	modal_title.text = "阎罗牌馆入口"
	modal_title.add_theme_font_size_override("font_size", 20)
	event_box.add_child(modal_title)
	modal_text = Label.new()
	modal_text.text = "投骰走格，验证 Godot 3D 地图与玩法节奏。"
	modal_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	event_box.add_child(modal_text)
	option_box = VBoxContainer.new()
	option_box.add_theme_constant_override("separation", 6)
	event_box.add_child(option_box)

	var dock := PanelContainer.new()
	dock.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dock.offset_left = 12
	dock.offset_top = -76
	dock.offset_right = -12
	dock.offset_bottom = -10
	apply_panel_style(dock, Color(0.01, 0.06, 0.07, 0.88), Color(0.06, 0.86, 0.64, 0.55), 9, 8)
	root.add_child(dock)

	var dock_box := HBoxContainer.new()
	dock_box.add_theme_constant_override("separation", 6)
	dock_box.alignment = BoxContainer.ALIGNMENT_CENTER
	dock.add_child(dock_box)

	var dice_box := VBoxContainer.new()
	dice_box.custom_minimum_size = Vector2(72, 54)
	dock_box.add_child(dice_box)
	phase_label = Label.new()
	phase_label.text = "等待投骰"
	phase_label.add_theme_font_size_override("font_size", FONT_BUTTON)
	dice_box.add_child(phase_label)
	roll_value_label = Label.new()
	roll_value_label.text = ""
	roll_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	roll_value_label.add_theme_font_size_override("font_size", FONT_LABEL)
	dice_box.add_child(roll_value_label)

	var mult_row := HBoxContainer.new()
	mult_row.add_theme_constant_override("separation", 4)
	dock_box.add_child(mult_row)
	for mult in [1, 2, 3]:
		var button := Button.new()
		button.text = "×%d" % mult
		button.custom_minimum_size = Vector2(44, 48)
		button.add_theme_font_size_override("font_size", FONT_BUTTON)
		apply_button_style(button, "multiplier")
		button.pressed.connect(func() -> void:
			multiplier_selected.emit(mult)
		)
		mult_row.add_child(button)
		multiplier_buttons.append(button)

	roll_button = Button.new()
	roll_button.text = "投骰"
	roll_button.custom_minimum_size = Vector2(108, 52)
	roll_button.add_theme_font_size_override("font_size", FONT_PRIMARY_BUTTON)
	apply_button_style(roll_button, "primary")
	roll_button.pressed.connect(func() -> void:
		roll_requested.emit()
	)
	dock_box.add_child(roll_button)

	boss_button = Button.new()
	boss_button.text = "Boss"
	boss_button.custom_minimum_size = Vector2(82, 48)
	boss_button.add_theme_font_size_override("font_size", FONT_BUTTON)
	apply_button_style(boss_button, "danger")
	boss_button.pressed.connect(func() -> void:
		boss_requested.emit()
	)
	dock_box.add_child(boss_button)


func apply_panel_style(panel: PanelContainer, bg: Color, border: Color, radius := 8, margin := 10) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = margin
	style.content_margin_top = margin
	style.content_margin_right = margin
	style.content_margin_bottom = margin
	panel.add_theme_stylebox_override("panel", style)


func apply_button_style(button: Button, role := "secondary") -> void:
	button.focus_mode = Control.FOCUS_NONE
	var normal_bg := Color(0.03, 0.12, 0.12, 0.9)
	var normal_border := Color(0.18, 0.74, 0.58, 0.62)
	var hover_bg := Color(0.04, 0.18, 0.16, 0.95)
	var pressed_bg := Color(0.03, 0.32, 0.22, 1.0)
	if role == "primary":
		normal_bg = Color(0.02, 0.42, 0.22, 0.96)
		normal_border = Color(0.18, 1.0, 0.62, 0.85)
		hover_bg = Color(0.03, 0.52, 0.28, 1.0)
		pressed_bg = Color(0.02, 0.34, 0.2, 1.0)
	elif role == "danger":
		normal_bg = Color(0.34, 0.04, 0.06, 0.94)
		normal_border = Color(1.0, 0.24, 0.28, 0.78)
		hover_bg = Color(0.46, 0.05, 0.08, 1.0)
		pressed_bg = Color(0.28, 0.03, 0.05, 1.0)
	elif role == "multiplier":
		normal_bg = Color(0.02, 0.1, 0.1, 0.9)
		normal_border = Color(0.16, 0.72, 0.56, 0.62)
	elif role == "small":
		normal_bg = Color(0.02, 0.1, 0.1, 0.68)
		normal_border = Color(0.16, 0.72, 0.56, 0.45)
	elif role == "upgrade":
		normal_bg = Color(0.04, 0.46, 0.22, 0.96)
		normal_border = Color(0.24, 1.0, 0.56, 0.9)
		hover_bg = Color(0.05, 0.6, 0.28, 1.0)
		pressed_bg = Color(0.02, 0.34, 0.18, 1.0)
	button.add_theme_stylebox_override("normal", make_button_box(normal_bg, normal_border, 8))
	button.add_theme_stylebox_override("hover", make_button_box(hover_bg, normal_border.lightened(0.15), 8))
	button.add_theme_stylebox_override("pressed", make_button_box(pressed_bg, normal_border, 8))
	var disabled_bg := Color(0.05, 0.06, 0.06, 0.55)
	var disabled_border := Color(0.22, 0.28, 0.26, 0.45)
	if role == "upgrade":
		disabled_bg = Color(0.06, 0.07, 0.07, 0.72)
		disabled_border = Color(0.34, 0.38, 0.36, 0.55)
	button.add_theme_stylebox_override("disabled", make_button_box(disabled_bg, disabled_border, 8))
	button.add_theme_color_override("font_color", Color(0.94, 1.0, 0.96))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(0.78, 1.0, 0.9))
	button.add_theme_color_override("font_disabled_color", Color(0.48, 0.56, 0.54))


func make_button_box(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 8
	style.content_margin_top = 6
	style.content_margin_right = 8
	style.content_margin_bottom = 6
	return style


func set_roll_value(value: int) -> void:
	if roll_value_label:
		roll_value_label.text = ""


func set_phase(text: String) -> void:
	if phase_label:
		phase_label.text = text


func set_event_text(title: String, text: String) -> void:
	show_notice(title, text)


func show_choice(label: String, title: String, text: String, options: Array) -> void:
	modal_panel.visible = true
	modal_title.text = "%s · %s" % [label, title]
	modal_text.text = text
	clear_options()
	for option in options:
		var button := Button.new()
		button.text = "%s\n%s" % [option.label, option.desc]
		button.custom_minimum_size = Vector2(0, 48)
		button.disabled = option.has("enabled") and not option.enabled
		button.add_theme_font_size_override("font_size", FONT_BUTTON)
		apply_button_style(button, "secondary")
		button.pressed.connect(func(option_copy: Dictionary = option) -> void:
			clear_options()
			modal_panel.visible = false
			if option_copy.has("action"):
				option_copy.action.call()
			else:
				option_effect_requested.emit(option_copy.effect)
		)
		option_box.add_child(button)


func show_continue(label: String, title: String, text: String) -> void:
	show_notice("%s · %s" % [label, title], text)


func show_end(won: bool, text: String) -> void:
	modal_panel.visible = true
	modal_title.text = "本局结束 · %s" % ("通关成功" if won else "失败")
	modal_text.text = text
	clear_options()
	var button := Button.new()
	button.text = "再来一局"
	button.custom_minimum_size = Vector2(0, 48)
	button.add_theme_font_size_override("font_size", FONT_PRIMARY_BUTTON)
	apply_button_style(button, "primary")
	button.pressed.connect(func() -> void:
		modal_panel.visible = false
		reset_game_requested.emit()
	)
	option_box.add_child(button)


func add_reward_button(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 48)
	button.add_theme_font_size_override("font_size", FONT_PRIMARY_BUTTON)
	apply_button_style(button, "primary")
	button.pressed.connect(action)
	option_box.add_child(button)


func clear_options() -> void:
	if not option_box:
		return
	for child in option_box.get_children():
		child.queue_free()


func show_notice(title: String, text: String) -> void:
	var message := "%s：%s" % [title, text]
	toast_label.text = message
	toast_panel.visible = true
	add_history(message)
	if toast_tween and toast_tween.is_valid():
		toast_tween.kill()
	toast_tween = create_tween()
	toast_tween.tween_interval(1.8)
	toast_tween.tween_callback(func() -> void:
		toast_panel.visible = false
	)


func add_history(message: String) -> void:
	history_messages.push_front(message)
	while history_messages.size() > history_labels.size():
		history_messages.pop_back()
	for i in history_labels.size():
		var label: Label = history_labels[i]
		if i < history_messages.size():
			label.text = history_messages[i]
			label.visible = true
		else:
			label.visible = false


func render(state, tile_meta: Dictionary, goal_level: int, ticket_goal: int) -> void:
	if hud_labels.is_empty():
		return
	hud_labels["位置"].text = "%d · %s" % [state.position + 1, tile_meta.label]
	hud_labels["基地"].text = "%d / %d" % [state.total_building_level(), goal_level]
	hud_labels["门票"].text = "%d / %d" % [state.tickets, ticket_goal]
	hud_labels["辅助卡"].text = str(state.support_cards)
	hud_labels["骰子"].text = str(state.dice)
	hud_labels["金币"].text = str(state.gold)
	hud_labels["建材"].text = str(state.material)
	hud_labels["mint"].text = building_label(state, "mint")
	hud_labels["yard"].text = building_label(state, "yard")
	hud_labels["dojo"].text = building_label(state, "dojo")
	roll_button.disabled = state.moving or state.in_panel or state.game_over or state.dice < state.multiplier
	boss_button.disabled = state.moving or state.in_panel or state.game_over or not state.can_challenge_boss()
	phase_label.text = "本局结束" if state.game_over else ("Boss已解锁" if state.can_challenge_boss() else "等待投骰")
	for i in multiplier_buttons.size():
		var mult := i + 1
		multiplier_buttons[i].button_pressed = state.multiplier == mult
		multiplier_buttons[i].disabled = state.moving or state.in_panel or state.game_over or state.dice < mult
	for id in upgrade_buttons.keys():
		var cost: Dictionary = state.building_cost(id)
		var can_upgrade: bool = not state.moving and not state.in_panel and not state.game_over and state.gold >= cost.gold and state.material >= cost.material
		upgrade_buttons[id].text = "升级"
		upgrade_buttons[id].disabled = not can_upgrade


func building_label(state, id: String) -> String:
	var cost: Dictionary = state.building_cost(id)
	return "Lv.%d  %d金/%d材" % [state.buildings[id], cost.gold, cost.material]
