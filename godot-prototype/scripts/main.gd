extends Node3D

const GameConfig = preload("res://scripts/core/game_config.gd")
const EconomyState = preload("res://scripts/core/economy_state.gd")
const GameHud = preload("res://scripts/ui/game_hud.gd")
const BoardPath = preload("res://scripts/board/board_path.gd")
const MahjongJokerGame = preload("res://scripts/games/hard/mahjong_joker_game.gd")
const MahjongRoundUI = preload("res://scripts/games/hard/mahjong_round_ui.gd")
const PinballMachineScript = preload("res://scripts/games/casual/pinball_machine.gd")

const GOAL_LEVEL := GameConfig.GOAL_LEVEL
const TICKET_GOAL := GameConfig.TICKET_GOAL
const MAX_TURNS := GameConfig.MAX_TURNS
const TILE_TYPES := GameConfig.TILE_TYPES
const BUILDINGS := GameConfig.BUILDINGS
const BATTLE_CHOICES := GameConfig.BATTLE_CHOICES
const CASUAL_GAMES := GameConfig.CASUAL_GAMES
const TILE_META := GameConfig.TILE_META
const BOARD_ASSET_DIR := "res://assets/ui/board_page/"
const DICE_ASSET_DIR := "res://assets/ui/dice/"

var state := EconomyState.new()

var tile_positions: Array = []
var tile_meshes: Array = []
var building_nodes := {}
var player: Node3D
var dice_mesh: Node3D
var dice_shadow: MeshInstance3D
var camera: Camera3D
var camera_mode := "board"
var hud
var mahjong_game := MahjongJokerGame.new()
var mahjong_ui: MahjongRoundUI
var mahjong_refresh_pending := false
var pinball_machine: Node3D
var texture_cache := {}


func _ready() -> void:
	randomize()
	if has_node("EditorPreview"):
		get_node("EditorPreview").queue_free()
	tile_positions = make_path()
	setup_scene()
	setup_ui()
	render_hud()


func _process(delta: float) -> void:
	if camera and player and camera_mode == "board":
		var target := Vector3(player.position.x * 0.03, 0.0, player.position.z * 0.03 + 0.8)
		var follow := Vector3(player.position.x * 0.03 + 0.4, 18.6, player.position.z * 0.03 + 21.4)
		camera.position = camera.position.lerp(follow, min(delta * 3.4, 1.0))
		camera.look_at(target, Vector3.UP)
	if player:
		player.rotate_y(delta * 0.7)


func setup_scene() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.03, 0.04, 0.06)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.35, 0.48, 0.62)
	environment.ambient_light_energy = 0.75
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.light_energy = 2.2
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-48, 38, 0)
	add_child(sun)

	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 40
	camera.position = Vector3(0.4, 18.6, 21.4)
	add_child(camera)

	var ground := MeshInstance3D.new()
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(15.2, 0.3, 27.0)
	ground.mesh = ground_mesh
	ground.position.y = -0.42
	ground.material_override = make_textured_material("bg_city.png", Color(0.07, 0.09, 0.13), 0.15)
	add_child(ground)

	var center := MeshInstance3D.new()
	var center_mesh := BoxMesh.new()
	center_mesh.size = Vector3(4.2, 0.24, 11.2)
	center.mesh = center_mesh
	center.position.y = 0.02
	center.material_override = make_material(Color(0.07, 0.11, 0.16, 0.82), 0.0)
	add_child(center)

	create_tiles()
	create_buildings()
	create_player()
	create_dice()
	create_minigame_modules()


func create_tiles() -> void:
	for index in TILE_TYPES.size():
		var tile_type: String = TILE_TYPES[index]
		var meta: Dictionary = TILE_META[tile_type]
		var tile := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(1.42, 0.24, 1.42)
		tile.mesh = mesh
		tile.position = tile_positions[index] + Vector3(0, 0.14, 0)
		tile.material_override = make_material(meta.color, 0.26)
		tile.name = "%02d_%s" % [index + 1, meta.label]
		add_child(tile)
		tile_meshes.append(tile)

		var number_label := Label3D.new()
		number_label.text = "%02d" % [index + 1]
		number_label.font_size = 30
		number_label.outline_size = 0
		number_label.rotation_degrees.x = -90
		number_label.position = tile_positions[index] + Vector3(-0.42, 0.285, 0.38)
		number_label.set("modulate", Color(0.08, 0.08, 0.08))
		add_child(number_label)

		var type_label := Label3D.new()
		type_label.text = meta.label
		type_label.font_size = 48 if tile_type == "resource" else 34
		type_label.outline_size = 0
		type_label.rotation_degrees.x = -90
		type_label.position = tile_positions[index] + Vector3(0, 0.29, 0)
		type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		type_label.set("modulate", Color(0.08, 0.08, 0.08))
		add_child(type_label)


func create_buildings() -> void:
	var configs := [
		{ "id": "mint", "label": "冥币铺", "position": Vector3(0, 0, -3.05), "color": Color(0.95, 0.72, 0.2), "height": 1.7, "texture": "building_coin_shop.png", "pixel_size": 0.0095 },
		{ "id": "yard", "label": "鬼工坊", "position": Vector3(0, 0, 0.0), "color": Color(0.38, 0.86, 0.55), "height": 1.35, "texture": "building_workshop.png", "pixel_size": 0.009 },
		{ "id": "dojo", "label": "雀魂馆", "position": Vector3(0, 0, 3.05), "color": Color(0.94, 0.34, 0.22), "height": 1.55, "texture": "building_mahjong_house.png", "pixel_size": 0.0095 }
	]
	for config in configs:
		var root := Node3D.new()
		root.position = config.position
		root.name = config.id

		var sprite := Sprite3D.new()
		sprite.texture = load_asset_texture(config.texture)
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.pixel_size = config.pixel_size
		sprite.position.y = config.height
		sprite.no_depth_test = true
		sprite.render_priority = 12
		root.add_child(sprite)

		var label := Label3D.new()
		label.text = config.label
		label.font_size = 48
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.outline_size = 10
		label.position.y = config.height + 1.0
		label.no_depth_test = true
		label.render_priority = 13
		root.add_child(label)

		add_child(root)
		building_nodes[config.id] = root


func create_player() -> void:
	player = Node3D.new()
	var body := MeshInstance3D.new()
	var body_mesh := CylinderMesh.new()
	body_mesh.top_radius = 0.34
	body_mesh.bottom_radius = 0.42
	body_mesh.height = 0.95
	body_mesh.radial_segments = 24
	body.mesh = body_mesh
	body.position.y = 0.85
	body.material_override = make_material(Color(0.93, 0.98, 1.0), 0.05)
	player.add_child(body)

	var head := MeshInstance3D.new()
	head.mesh = SphereMesh.new()
	head.position.y = 1.48
	head.scale = Vector3.ONE * 0.36
	head.material_override = make_material(Color(0.93, 0.98, 1.0), 0.05)
	player.add_child(head)

	add_child(player)
	set_player_to_tile(0)


func create_dice() -> void:
	dice_mesh = Node3D.new()
	var size := 1.15
	var half := size * 0.5
	var faces := [
		{ "value": 1, "position": Vector3(0, half, 0), "rotation": Vector3(0, 0, 0) },
		{ "value": 6, "position": Vector3(0, -half, 0), "rotation": Vector3(PI, 0, 0) },
		{ "value": 2, "position": Vector3(0, 0, half), "rotation": Vector3(PI * 0.5, 0, 0) },
		{ "value": 5, "position": Vector3(0, 0, -half), "rotation": Vector3(-PI * 0.5, 0, 0) },
		{ "value": 3, "position": Vector3(half, 0, 0), "rotation": Vector3(0, 0, -PI * 0.5) },
		{ "value": 4, "position": Vector3(-half, 0, 0), "rotation": Vector3(0, 0, PI * 0.5) }
	]
	for face in faces:
		var face_mesh := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(size, size)
		face_mesh.mesh = plane
		face_mesh.position = face.position
		face_mesh.rotation = face.rotation
		face_mesh.material_override = make_dice_face_material(int(face.value))
		dice_mesh.add_child(face_mesh)
	dice_mesh.position = Vector3(1.95, 1.45, 6.45)
	dice_mesh.visible = false
	add_child(dice_mesh)

	dice_shadow = MeshInstance3D.new()
	var shadow_mesh := CylinderMesh.new()
	shadow_mesh.top_radius = 0.62
	shadow_mesh.bottom_radius = 0.62
	shadow_mesh.height = 0.025
	shadow_mesh.radial_segments = 24
	dice_shadow.mesh = shadow_mesh
	dice_shadow.position = Vector3(0.75, 0.18, 5.65)
	dice_shadow.material_override = make_shadow_material()
	dice_shadow.visible = false
	add_child(dice_shadow)


func create_minigame_modules() -> void:
	pinball_machine = PinballMachineScript.new()
	pinball_machine.reward_ready.connect(_on_pinball_reward_ready)
	add_child(pinball_machine)
	pinball_machine.hide_machine()

	mahjong_ui = MahjongRoundUI.new()
	add_child(mahjong_ui)
	mahjong_ui.tile_toggled.connect(_on_mahjong_tile_toggled)
	mahjong_ui.play_requested.connect(_on_mahjong_play_requested)
	mahjong_ui.discard_requested.connect(_on_mahjong_discard_requested)
	mahjong_ui.sort_requested.connect(_on_mahjong_sort_requested)
	mahjong_ui.prep_requested.connect(_on_mahjong_prep_requested)
	mahjong_ui.finish_requested.connect(_on_mahjong_finish_requested)


func setup_ui() -> void:
	hud = GameHud.new()
	add_child(hud)
	hud.setup(BUILDINGS)
	hud.roll_requested.connect(roll_dice)
	hud.boss_requested.connect(func() -> void:
		if state.can_challenge_boss():
			start_battle("boss")
	)
	hud.reset_camera_requested.connect(func() -> void:
		reset_board_camera()
	)
	hud.multiplier_selected.connect(func(mult: int) -> void:
		if state.moving or state.in_panel or state.game_over:
			return
		state.multiplier = mult
		render_hud()
	)
	hud.building_upgrade_requested.connect(upgrade_building)
	hud.option_effect_requested.connect(apply_menu_effect)
	hud.reset_game_requested.connect(reset_game)


func roll_dice() -> void:
	if state.moving or state.in_panel or state.game_over or state.dice < state.multiplier:
		return
	state.moving = true
	state.turn += 1
	state.dice -= state.multiplier
	var roll := randi_range(1, 6)
	hud.set_roll_value(roll)
	hud.set_phase("骰子滚动")
	render_hud()

	var dice_start := Vector3(3.2, 2.6, 7.9)
	var dice_apex := Vector3(1.2, 3.6, 6.7)
	var dice_target := Vector3(0.75, 0.96, 5.65)
	var dice_bounce := dice_target + Vector3(0.22, 0.36, -0.14)
	dice_mesh.position = dice_start
	dice_mesh.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
	dice_mesh.visible = true
	dice_shadow.position = Vector3(dice_target.x, 0.18, dice_target.z)
	dice_shadow.visible = true
	var dice_tween := create_tween()
	dice_tween.set_parallel()
	dice_tween.tween_property(dice_mesh, "position", dice_apex, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	dice_tween.tween_property(dice_mesh, "rotation", dice_mesh.rotation + Vector3(4.2, 6.0, 4.8), 0.26).set_trans(Tween.TRANS_LINEAR)
	dice_tween.chain().set_parallel()
	dice_tween.tween_property(dice_mesh, "position", dice_target, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	dice_tween.tween_property(dice_mesh, "rotation", dice_mesh.rotation + Vector3(8.0, 10.2, 7.4), 0.34).set_trans(Tween.TRANS_LINEAR)
	dice_tween.chain().set_parallel()
	dice_tween.tween_property(dice_mesh, "position", dice_bounce, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	dice_tween.tween_property(dice_mesh, "rotation", dice_result_rotation(roll) + Vector3(0.35, -0.25, 0.18), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	dice_tween.chain().set_parallel()
	dice_tween.tween_property(dice_mesh, "position", dice_target, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	dice_tween.tween_property(dice_mesh, "rotation", dice_result_rotation(roll), 0.16).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	await dice_tween.finished
	await get_tree().create_timer(0.45).timeout
	dice_mesh.visible = false
	dice_shadow.visible = false
	await move_player(roll)
	state.moving = false
	resolve_tile()
	render_hud()


func move_player(steps: int) -> void:
	for _i in range(steps):
		var target_index := wrapi(state.position + 1, 0, TILE_TYPES.size())
		var tween := create_tween()
		tween.tween_property(player, "position", tile_player_position(target_index), 0.22).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		await tween.finished
		state.position = target_index
		pulse_tile(state.position)
		render_hud()


func resolve_tile(from_flight := false) -> void:
	normalize_multiplier()
	var tile_type: String = TILE_TYPES[state.position]
	if tile_type == "start":
		add_dice(1)
		show_event("起点", "阎罗牌馆入口", "补充1枚骰子，继续推进地图。")
	elif tile_type == "resource":
		resolve_resource()
	elif tile_type == "hard":
		start_battle("hard")
	elif tile_type == "casual":
		start_casual_game()
	elif tile_type == "event":
		start_event_choice()
	elif tile_type == "flight":
		if from_flight:
			add_dice(1)
			show_event("飞行", "飞行落点", "再次命中飞行格，补偿1枚骰子。")
		else:
			start_flight()
	elif tile_type == "shop":
		start_shop()
	elif tile_type == "boss" and state.can_challenge_boss():
		start_battle("boss")
	else:
		show_event("Boss", "最终牌桌门禁", "需要基地%d级和%d张门票。当前基地%d级，门票%d张。" % [GOAL_LEVEL, TICKET_GOAL, state.total_building_level(), state.tickets])
	normalize_multiplier()
	check_failure()


func resolve_resource() -> void:
	var roll := randi_range(0, 4)
	if roll == 0:
		var amount := add_gold(120 + state.buildings.mint * 28)
		show_event("资源", "黄色资源格 · 金币", "获得%d金币。" % amount)
	elif roll == 1:
		var amount := add_material(45 + state.buildings.yard * 18)
		show_event("资源", "黄色资源格 · 建材", "获得%d建材。" % amount)
	elif roll == 2:
		var amount := add_dice(2)
		show_event("资源", "黄色资源格 · 骰子", "获得%d枚骰子。" % amount)
	elif roll == 3:
		add_gold(80)
		add_material(28)
		show_event("资源", "黄色资源格 · 混合", "获得80金币和28建材。")
	else:
		add_support_cards(1)
		show_event("资源", "黄色资源格 · 辅助卡", "获得1张辅助卡。")


func start_casual_game() -> void:
	state.in_panel = true
	var game: Dictionary = CASUAL_GAMES.pick_random()
	if game.id == "pachinko":
		start_pinball_game(game)
		return
	show_choice("休闲小游戏", "%s · %s" % [game.label, game.reward], "轻操作小游戏主要产出辅助卡，帮助硬核小游戏更稳。", [
		{ "label": "稳一点", "desc": "成功率高，奖励1张辅助卡", "action": func() -> void: finish_casual_game(game, false) },
		{ "label": "搏一下", "desc": "成功率较低，奖励2张辅助卡和少量金币", "action": func() -> void: finish_casual_game(game, true) }
	])


func start_pinball_game(game: Dictionary) -> void:
	enter_pinball_view()
	show_choice("休闲小游戏", "%s · %s" % [game.label, game.reward], "镜头已切到独立弹珠机。点击发射后，弹珠会用物理碰撞下落。", [
		{ "label": "发射弹珠", "desc": "真实物理下落和反弹", "action": func() -> void: launch_pinball() },
		{ "label": "保守领取", "desc": "直接获得1张辅助卡", "action": func() -> void: exit_pinball_view(); add_support_cards(1); show_event("休闲", "弹珠机保底", "获得1张辅助卡。") }
	])


func launch_pinball() -> void:
	if not pinball_machine:
		return
	state.in_panel = true
	pinball_machine.launch()
	hud.set_event_text("休闲小游戏 · 弹珠机", "弹珠正在下落，碰到钉子会反弹。")
	clear_options()


func _on_pinball_reward_ready(slot: int) -> void:
	var title := "弹珠机 · 奖励槽%d" % [slot + 1]
	var reward_text := ""
	if slot == 0:
		add_dice(2)
		reward_text = "获得2枚骰子。"
	elif slot == 1:
		add_support_cards(1)
		reward_text = "获得1张辅助卡。"
	elif slot == 2:
		add_support_cards(2)
		reward_text = "中大奖，获得2张辅助卡。"
	elif slot == 3:
		add_gold(120)
		reward_text = "获得120金币。"
	else:
		add_material(55)
		reward_text = "获得55建材。"
	hud.set_event_text("休闲 · %s" % title, reward_text)
	clear_options()
	exit_pinball_view()
	state.in_panel = false
	check_failure()
	render_hud()


func enter_pinball_view() -> void:
	if not pinball_machine:
		return
	pinball_machine.show_machine()
	camera_mode = "pinball"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8.8
	var tween := create_tween()
	tween.tween_property(camera, "position", pinball_machine.focus_position() + Vector3(0, 7.2, 0), 0.45).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	await tween.finished
	camera.look_at(pinball_machine.focus_position(), Vector3.FORWARD)


func exit_pinball_view() -> void:
	camera_mode = "board"
	reset_board_camera()
	if pinball_machine:
		pinball_machine.hide_machine()


func finish_casual_game(game: Dictionary, greedy: bool) -> void:
	var success_rate: float = game.success - 0.18 if greedy else game.success + 0.12
	var success := randf() <= success_rate
	if success:
		var cards := 2 if greedy else 1
		add_support_cards(cards)
		var gold := add_gold(90) if greedy else 0
		show_event("休闲", "%s成功" % game.label, "获得%d张辅助卡%s。" % [cards, "和%d金币" % gold if gold > 0 else ""])
	else:
		add_dice(1)
		show_event("休闲", "%s失手" % game.label, "没有拿到大奖，补偿1枚骰子。")


func start_event_choice() -> void:
	state.in_panel = true
	var events := [
		{
			"title": "老千巡逻",
			"text": "街区巡逻压过来了，选一个处理方式。",
			"options": [
				{ "label": "交保护费", "desc": "花120金币，获得1张辅助卡", "effect": "pay_guard" },
				{ "label": "赌一把", "desc": "50%获得260金币，否则失去1枚骰子", "effect": "gamble_patrol" },
				{ "label": "绕路", "desc": "直接获得2枚骰子", "effect": "detour" }
			]
		},
		{
			"title": "地下赞助",
			"text": "赞助商愿意投资源，但条件不同。",
			"options": [
				{ "label": "拿金币", "desc": "获得180金币", "effect": "sponsor_gold" },
				{ "label": "拿建材", "desc": "获得70建材", "effect": "sponsor_material" },
				{ "label": "拿卡牌", "desc": "获得2张辅助卡", "effect": "sponsor_cards" }
			]
		},
		{
			"title": "黑市合同",
			"text": "黑市提供一次短期交易。",
			"options": [
				{ "label": "升级折扣", "desc": "下次建筑升级便宜25%", "effect": "black_discount" },
				{ "label": "买骰子", "desc": "花160金币买3枚骰子", "effect": "black_dice" },
				{ "label": "买情报", "desc": "获得1张辅助卡和40建材", "effect": "black_info" }
			]
		}
	]
	var event: Dictionary = events.pick_random()
	show_choice("街区事件", event.title, event.text, event.options)


func start_shop() -> void:
	state.in_panel = true
	var options := [
		{ "label": "买5枚骰子", "desc": "260金币", "enabled": state.gold >= 260, "effect": "shop_dice" },
		{ "label": "买2张辅助卡", "desc": "220金币", "enabled": state.gold >= 220, "effect": "shop_cards" },
		{ "label": "建筑折扣券", "desc": "180金币", "enabled": state.gold >= 180, "effect": "shop_discount" },
		{ "label": "建材包", "desc": "240金币换95建材", "enabled": state.gold >= 240, "effect": "shop_material" }
	]
	show_choice("商店", "筹码便利店", "商店用于节奏补救，不直接卖通关。", options)


func start_flight() -> void:
	var candidates := []
	for i in TILE_TYPES.size():
		if i != state.position and TILE_TYPES[i] in ["resource", "casual", "hard", "shop", "event"]:
			candidates.append(i)
	var target_index: int = candidates.pick_random()
	state.moving = true
	hud.set_phase("飞行跳转")
	var apex := (player.position + tile_player_position(target_index)) * 0.5 + Vector3(0, 3.0, 0)
	var tween := create_tween()
	tween.tween_property(player, "position", apex, 0.36).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(player, "position", tile_player_position(target_index), 0.42).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	await tween.finished
	state.position = target_index
	pulse_tile(state.position)
	state.moving = false
	resolve_tile(true)
	render_hud()


func start_battle(type: String) -> void:
	state.in_panel = true
	var used_card: bool = type != "boss" and state.support_cards > 0
	if used_card:
		state.support_cards -= 1
	var target := battle_target(type)
	var title := "最终牌桌" if type == "boss" else "麻将小丑牌"
	var text := "最终Boss需要打过目标分。" if type == "boss" else ("已自动消耗1张辅助卡，本场获得宝牌强化和额外弃牌。" if used_card else "没有辅助卡，本场按基础规则开局。")
	hud.set_event_text("%s · %s" % ["硬核小游戏" if type != "boss" else "最终Boss", title], text)
	clear_options()
	mahjong_game.start_round(type, target, state.buildings.dojo, used_card)
	mahjong_ui.render(mahjong_game, state.gold)
	render_hud()


func finish_battle(type: String, choice: Dictionary, used_card: bool) -> void:
	var score := estimate_battle_score(choice, used_card)
	var target := battle_target(type)
	var success_chance: float = MahjongJokerGame.success_chance(choice, type, used_card)
	var success := randf() <= success_chance or score >= target
	if type == "boss":
		if success and score >= target * 0.82:
			show_end(true, "最终牌桌打出%d分，基地%d级，门票%d张，成功通关。" % [score, state.total_building_level(), state.tickets])
		else:
			add_dice(3)
			show_event("Boss", "Boss未破", "本次%d分，未能压过最终牌桌。返还3枚骰子。" % score)
		return

	var ratio: float = max(1.0, float(score) / float(target)) if success else 0.65
	var gold := add_gold(roundi(210 * ratio * state.multiplier))
	var material := add_material(roundi(60 * ratio * state.multiplier))
	if success:
		state.tickets = min(TICKET_GOAL, state.tickets + 1)
	show_event("硬核", "%s%s" % [choice.label, "得手" if success else "失手"], "%s，获得%d金币和%d建材。门票%d/%d。" % ["获得1张Boss门票" if success else "只拿到保底", gold, material, state.tickets, TICKET_GOAL])


func show_choice(label: String, title: String, text: String, options: Array) -> void:
	var display_options := []
	for option in options:
		var option_copy: Dictionary = option.duplicate()
		var original_action: Callable = option.action if option.has("action") else Callable()
		option_copy.action = func(action_copy: Callable = original_action, effect := str(option.get("effect", ""))) -> void:
			state.in_panel = false
			if action_copy.is_valid():
				action_copy.call()
			else:
				apply_menu_effect(effect)
			render_hud()
		display_options.append(option_copy)
	hud.show_choice(label, title, text, display_options)
	render_hud()


func apply_menu_effect(effect: String) -> void:
	match effect:
		"pay_guard":
			spend_gold(120)
			add_support_cards(1)
			show_event("事件", "交保护费", "获得1张辅助卡。")
		"gamble_patrol":
			if randf() < 0.5:
				add_gold(260)
				show_event("事件", "赌赢", "获得260金币。")
			else:
				add_dice(-1)
				show_event("事件", "赌输", "失去1枚骰子。")
		"detour":
			add_dice(2)
			show_event("事件", "绕路", "获得2枚骰子。")
		"sponsor_gold":
			add_gold(180)
			show_event("事件", "金币赞助", "获得180金币。")
		"sponsor_material":
			add_material(70)
			show_event("事件", "建材赞助", "获得70建材。")
		"sponsor_cards":
			add_support_cards(2)
			show_event("事件", "辅助卡赞助", "获得2张辅助卡。")
		"black_discount":
			state.upgrade_discount = max(state.upgrade_discount, 0.25)
			show_event("事件", "升级折扣", "下次建筑升级便宜25%。")
		"black_dice":
			spend_gold(160)
			add_dice(3)
			show_event("事件", "黑市骰子", "获得3枚骰子。")
		"black_info":
			add_support_cards(1)
			add_material(40)
			show_event("事件", "黑市情报", "获得1张辅助卡和40建材。")
		"shop_dice":
			spend_gold(260)
			add_dice(5)
			show_event("商店", "买5枚骰子", "花260金币，获得5枚骰子。")
		"shop_cards":
			spend_gold(220)
			add_support_cards(2)
			show_event("商店", "买辅助卡", "获得2张辅助卡。")
		"shop_discount":
			spend_gold(180)
			state.upgrade_discount = max(state.upgrade_discount, 0.25)
			show_event("商店", "建筑折扣券", "下次建筑升级便宜25%。")
		"shop_material":
			spend_gold(240)
			add_material(95)
			show_event("商店", "建材包", "获得95建材。")


func show_event(label: String, title: String, text: String) -> void:
	state.in_panel = false
	hud.show_continue(label, title, text)
	check_failure()
	render_hud()


func clear_options() -> void:
	hud.clear_options()


func upgrade_building(id: String) -> void:
	if state.moving or state.in_panel or state.game_over:
		return
	var cost := building_cost(id)
	if state.gold < cost.gold or state.material < cost.material:
		show_event("升级不足", "%s无法升级" % BUILDINGS[id]["name"], "需要%d金币和%d建材。" % [cost.gold, cost.material])
		return
	state.gold -= cost.gold
	state.material -= cost.material
	state.upgrade_discount = 0.0
	state.buildings[id] += 1
	apply_building_scale()
	show_event("基地升级", "%s Lv.%d" % [BUILDINGS[id]["name"], state.buildings[id]], "基地总等级%d/%d。" % [total_building_level(), GOAL_LEVEL])


func building_cost(id: String) -> Dictionary:
	return state.building_cost(id)


func total_building_level() -> int:
	return state.total_building_level()


func can_challenge_boss() -> bool:
	return state.can_challenge_boss()


func battle_target(type: String) -> int:
	return MahjongJokerGame.target_score(type, total_building_level())


func estimate_battle_score(choice: Dictionary, used_card := false) -> int:
	return MahjongJokerGame.estimate_score(choice, state.buildings.dojo, used_card)


func _on_mahjong_tile_toggled(uid: String) -> void:
	mahjong_game.toggle_select(uid)
	refresh_mahjong_ui_deferred()


func _on_mahjong_play_requested() -> void:
	mahjong_ui.set_actions_locked(true)
	var meld := mahjong_game.play_selected()
	if not meld.is_empty():
		hud.set_event_text("麻将快战", "打出%s，获得%d分。" % [meld.label, floori(float(meld.score))])
	refresh_mahjong_ui_deferred()
	render_hud()
	if mahjong_game.has_round() and mahjong_game.battle.plays <= 0:
		call_deferred("_on_mahjong_finish_requested")


func _on_mahjong_discard_requested() -> void:
	var discarded := mahjong_game.discard_selected()
	if not discarded.is_empty():
		hud.set_event_text("麻将快战", "弃掉%d张牌，补牌继续找组合。" % discarded.size())
	refresh_mahjong_ui_deferred()


func _on_mahjong_sort_requested() -> void:
	mahjong_game.sort_hand()
	refresh_mahjong_ui_deferred()


func _on_mahjong_prep_requested(kind: String) -> void:
	if not mahjong_game.can_buy_prep(kind, state.gold):
		return
	var cost := mahjong_game.prep_cost(kind)
	spend_gold(cost)
	mahjong_game.buy_prep(kind)
	var label := "+2弃牌" if kind == "discard" else ("+1出牌" if kind == "play" else "宝牌强化")
	hud.set_event_text("战前购买", "%s，花费%d金币。" % [label, cost])
	refresh_mahjong_ui_deferred()
	render_hud()


func refresh_mahjong_ui_deferred() -> void:
	if mahjong_refresh_pending:
		return
	mahjong_refresh_pending = true
	call_deferred("_refresh_mahjong_ui")


func _refresh_mahjong_ui() -> void:
	mahjong_refresh_pending = false
	if mahjong_game.has_round():
		mahjong_ui.render(mahjong_game, state.gold)
		mahjong_ui.set_actions_locked(false)


func _on_mahjong_finish_requested() -> void:
	if not mahjong_game.has_round():
		return
	mahjong_ui.set_actions_locked(true)
	var result := mahjong_game.finish_round()
	mahjong_ui.hide_round()
	apply_mahjong_result(result)


func apply_mahjong_result(result: Dictionary) -> void:
	var type: String = result.type
	var score := float(result.score)
	var target := int(result.target)
	var reward_mult := float(result.reward_multiplier)
	state.in_panel = false
	if type == "boss":
		if score >= target:
			show_end(true, "最终Boss牌局获得%d分，目标%d。基地%d级，门票%d张，成功通关。" % [floori(score), target, state.total_building_level(), state.tickets])
		else:
			add_dice(3)
			show_event("Boss", "Boss未破", "最终Boss牌局只有%d分，目标%d。返还3枚骰子。" % [floori(score), target])
		return

	var success := score >= target
	var ratio := reward_mult if success else 1.0
	var gold := add_gold(roundi(180 * state.multiplier * ratio))
	var material := add_material(roundi(35 * state.multiplier * ratio))
	if success:
		state.tickets = min(TICKET_GOAL, state.tickets + 1)
	show_event("硬核", "麻将快战%s" % ("胜利" if success else "保底"), "本场%d分，目标%d，倍率×%.1f。获得%d金币和%d建材。门票%d/%d。" % [floori(score), target, reward_mult, gold, material, state.tickets, TICKET_GOAL])


func check_failure() -> void:
	if state.game_over or state.in_panel or state.moving:
		return
	if state.dice <= 0 or state.turn >= MAX_TURNS:
		if can_challenge_boss():
			return
		show_end(false, "骰子或回合耗尽。基地%d/%d，门票%d/%d。" % [total_building_level(), GOAL_LEVEL, state.tickets, TICKET_GOAL])


func show_end(won: bool, text: String) -> void:
	state.game_over = true
	state.in_panel = true
	hud.show_end(won, text)
	render_hud()


func reset_game() -> void:
	exit_pinball_view()
	state.reset()
	set_player_to_tile(0)
	apply_building_scale()
	clear_options()
	hud.set_event_text("阎罗牌馆入口", "投骰走格，验证 Godot 3D 地图与玩法节奏。")
	render_hud()


func apply_building_scale() -> void:
	for id in building_nodes.keys():
		var level: int = state.buildings[id]
		building_nodes[id].scale.y = 1.0 + (level - 1) * 0.16


func pulse_tile(index: int) -> void:
	for i in tile_meshes.size():
		tile_meshes[i].scale = Vector3.ONE * (1.12 if i == index else 1.0)


func render_hud() -> void:
	normalize_multiplier()
	var tile_type: String = TILE_TYPES[state.position]
	var meta: Dictionary = TILE_META[tile_type]
	hud.render(state, meta, GOAL_LEVEL, TICKET_GOAL)


func normalize_multiplier() -> void:
	if state.dice <= 0:
		state.multiplier = 1
		return
	if state.dice < state.multiplier:
		state.multiplier = clampi(state.dice, 1, 3)


func building_label(id: String) -> String:
	return hud.building_label(state, id)


func set_player_to_tile(index: int) -> void:
	player.position = tile_player_position(index)
	pulse_tile(index)


func reset_board_camera() -> void:
	if not camera:
		return
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 40
	camera.position = Vector3(0.4, 18.6, 21.4)
	camera.look_at(Vector3(0.0, 0.0, 0.8), Vector3.UP)


func dice_result_rotation(value: int) -> Vector3:
	var rotations := {
		1: Vector3(0, 0, 0),
		2: Vector3(-PI * 0.5, 0, 0),
		3: Vector3(0, 0, PI * 0.5),
		4: Vector3(0, 0, -PI * 0.5),
		5: Vector3(PI * 0.5, 0, 0),
		6: Vector3(PI, 0, 0)
	}
	var final_rotation: Vector3 = rotations.get(value, Vector3.ZERO)
	final_rotation.y = float(randi_range(0, 3)) * PI * 0.5
	return final_rotation


func tile_player_position(index: int) -> Vector3:
	return tile_positions[index] + Vector3(0, 0.54, 0)


func make_path() -> Array:
	return BoardPath.make_rect_loop(TILE_TYPES.size())


func make_material(color: Color, emission := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.48
	material.metallic = 0.22
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	return material


func make_textured_material(file_name: String, fallback_color: Color, emission := 0.0) -> StandardMaterial3D:
	var material := make_material(fallback_color, emission)
	var texture := load_asset_texture(file_name)
	if texture:
		material.albedo_texture = texture
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.alpha_scissor_threshold = 0.04
		if emission > 0.0:
			material.emission_texture = texture
	return material


func make_dice_face_material(value: int) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.WHITE
	material.albedo_texture = load("%sdice_%d.png" % [DICE_ASSET_DIR, value])
	material.roughness = 0.42
	material.metallic = 0.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func make_shadow_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.0, 0.0, 0.0, 0.38)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 1.0
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func load_asset_texture(file_name: String) -> Texture2D:
	if texture_cache.has(file_name):
		return texture_cache[file_name]
	var texture := load(BOARD_ASSET_DIR + file_name)
	texture_cache[file_name] = texture
	return texture


func add_gold(amount: int) -> int:
	return state.add_gold(amount)


func spend_gold(amount: int) -> int:
	return state.spend_gold(amount)


func add_material(amount: int) -> int:
	return state.add_material(amount)


func add_dice(amount: int) -> int:
	return state.add_dice(amount)


func add_support_cards(amount: int) -> int:
	return state.add_support_cards(amount)
