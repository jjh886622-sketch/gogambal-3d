class_name PinballMachine
extends Node3D

signal reward_ready(slot: int)

var ball: RigidBody3D
var slot_nodes: Array = []
var running := false
var settling := false
var elapsed := 0.0


func _ready() -> void:
	position = Vector3(18.0, 0.25, 0.0)
	build_table()


func _physics_process(delta: float) -> void:
	if not running:
		return
	elapsed += delta
	if ball and is_instance_valid(ball):
		if ball.linear_velocity.y > 1.2:
			ball.linear_velocity.y = 1.2
		ball.apply_central_force(Vector3(0, 0, 0.85))
		if not settling and (ball.position.z > 2.42 or elapsed > 6.0):
			begin_slot_sequence()


func show_machine() -> void:
	visible = true


func hide_machine() -> void:
	visible = false
	running = false
	settling = false
	clear_ball()


func focus_position() -> Vector3:
	return global_position + Vector3(0, 0, 0.25)


func launch() -> void:
	if running:
		return
	clear_ball()
	ball = RigidBody3D.new()
	ball.name = "PinballBall"
	ball.mass = 0.35
	ball.gravity_scale = 0.95
	ball.linear_damp = 0.2
	ball.angular_damp = 0.15
	ball.physics_material_override = PhysicsMaterial.new()
	ball.physics_material_override.bounce = 0.38
	ball.physics_material_override.friction = 0.18
	ball.position = Vector3(randf_range(-0.18, 0.18), 0.64, -2.72)

	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.18
	collision.shape = sphere
	ball.add_child(collision)

	var mesh := MeshInstance3D.new()
	mesh.mesh = SphereMesh.new()
	mesh.scale = Vector3.ONE * 0.18
	mesh.material_override = make_material(Color(0.93, 0.98, 1.0), 0.12)
	ball.add_child(mesh)

	add_child(ball)
	ball.apply_impulse(Vector3(randf_range(-0.45, 0.45), 0.0, 1.35))
	running = true
	settling = false
	elapsed = 0.0


func clear_ball() -> void:
	if ball and is_instance_valid(ball):
		ball.queue_free()
	ball = null


func build_table() -> void:
	slot_nodes = []
	var board := create_static_box("PinballBoard", Vector3(4.4, 0.18, 6.2), Vector3(0, 0.0, 0), Color(0.08, 0.12, 0.18), 0.0)
	add_child(board)

	add_child(create_static_box("LeftWall", Vector3(0.18, 0.55, 6.2), Vector3(-2.2, 0.34, 0), Color(0.16, 0.22, 0.3), 0.08))
	add_child(create_static_box("RightWall", Vector3(0.18, 0.55, 6.2), Vector3(2.2, 0.34, 0), Color(0.16, 0.22, 0.3), 0.08))
	add_child(create_static_box("TopWall", Vector3(4.4, 0.55, 0.18), Vector3(0, 0.34, -3.1), Color(0.16, 0.22, 0.3), 0.08))
	add_child(create_static_box("BottomBackstop", Vector3(4.4, 0.42, 0.16), Vector3(0, 0.31, 3.08), Color(0.16, 0.22, 0.3), 0.08))

	for row in range(5):
		for col in range(5):
			var offset := 0.35 if row % 2 == 0 else 0.0
			var peg := create_static_cylinder("Peg", 0.1, 0.48, Vector3(-1.4 + col * 0.7 + offset, 0.37, -1.9 + row * 0.68), Color(0.28, 0.67, 1.0), 0.35)
			add_child(peg)

	for slot in range(5):
		var slot_x := -1.4 + slot * 0.7
		var slot_marker := create_static_box("Slot%d" % slot, Vector3(0.62, 0.16, 0.46), Vector3(slot_x, 0.2, 2.72), Color(0.95, 0.72, 0.2), 0.18)
		add_child(slot_marker)
		slot_nodes.append(slot_marker)
		if slot < 4:
			var divider := create_static_box("SlotDivider%d" % slot, Vector3(0.08, 0.44, 0.74), Vector3(slot_x + 0.35, 0.34, 2.72), Color(0.16, 0.22, 0.3), 0.08)
			add_child(divider)


func begin_slot_sequence() -> void:
	if not ball or not is_instance_valid(ball):
		return
	running = false
	settling = true
	var slot := clampi(int(floor((ball.position.x + 1.75) / 0.7)), 0, 4)
	var slot_x := -1.4 + slot * 0.7
	ball.freeze = true
	var settle_tween := create_tween()
	settle_tween.tween_property(ball, "position", Vector3(slot_x, 0.48, 2.74), 0.55).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN_OUT)
	await settle_tween.finished
	await light_slot(slot)
	settling = false
	reward_ready.emit(slot)


func light_slot(slot: int) -> void:
	if slot < 0 or slot >= slot_nodes.size():
		return
	var slot_node: StaticBody3D = slot_nodes[slot]
	var mesh := slot_node.get_child(1) as MeshInstance3D
	if not mesh:
		return
	var normal_material := make_material(Color(0.95, 0.72, 0.2), 0.18)
	var lit_material := make_material(Color(0.35, 1.0, 0.72), 1.65)
	for _i in range(3):
		mesh.material_override = lit_material
		await get_tree().create_timer(0.16).timeout
		mesh.material_override = normal_material
		await get_tree().create_timer(0.11).timeout
	mesh.material_override = lit_material
	await get_tree().create_timer(0.22).timeout


func create_static_box(node_name: String, size: Vector3, pos: Vector3, color: Color, emission := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.bounce = 0.62
	body.physics_material_override.friction = 0.1

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)

	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = make_material(color, emission)
	body.add_child(mesh)
	return body


func create_static_cylinder(node_name: String, radius: float, height: float, pos: Vector3, color: Color, emission := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.bounce = 0.82
	body.physics_material_override.friction = 0.04

	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	collision.shape = shape
	body.add_child(collision)

	var mesh := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = height
	cylinder.radial_segments = 16
	mesh.mesh = cylinder
	mesh.material_override = make_material(color, emission)
	body.add_child(mesh)
	return body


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
