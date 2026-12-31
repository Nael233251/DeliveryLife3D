extends Node3D

var rider: CharacterBody3D
var camera_3d: Camera3D
var speed := 10.0
var money := 0
var delivered := 0
var has_package := true
var forward_pressed := false
var back_pressed := false
var left_pressed := false
var right_pressed := false
var hud_label: Label
var mission_label: Label
var delivery_marker: MeshInstance3D
var delivery_position := Vector3(0, 0, -48)
var buildings: Array[Node3D] = []

func _ready() -> void:
	_setup_world()
	_setup_rider()
	_setup_ui()
	_update_hud()

func _setup_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.78, 0.86)
	env.ambient_light_energy = 0.8
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_energy = 1.25
	add_child(sun)

	_make_box("Ground", Vector3(0, -0.6, -35), Vector3(100, 1, 130), Color(0.22, 0.42, 0.24))
	_make_box("Main road", Vector3(0, -0.05, -35), Vector3(12, 0.12, 130), Color(0.13, 0.14, 0.16))
	for z in range(-90, 25, 8):
		_make_box("Road marking", Vector3(0, 0.025, z), Vector3(0.22, 0.025, 3.5), Color(0.95, 0.88, 0.55))
	_make_box("Sidewalk left", Vector3(-7.2, -0.12, -35), Vector3(2.2, 0.35, 130), Color(0.62, 0.62, 0.58))
	_make_box("Sidewalk right", Vector3(7.2, -0.12, -35), Vector3(2.2, 0.35, 130), Color(0.62, 0.62, 0.58))

	for i in range(13):
		var z := -88.0 + float(i) * 9.0
		_make_building(Vector3(-13.0, 0, z), i)
		_make_building(Vector3(13.0, 0, z), i + 5)
		_make_tree(Vector3(-8.7, 0, z + 3.5))
		_make_tree(Vector3(8.7, 0, z + 3.5))

	_make_box("Restaurant", Vector3(-18, 2.2, -17), Vector3(8, 4.4, 8), Color(0.78, 0.34, 0.16))
	_make_box("Restaurant sign", Vector3(-18, 4.8, -12.85), Vector3(5, 0.7, 0.18), Color(1.0, 0.82, 0.2))
	_make_box("Delivery shop", Vector3(18, 2.2, -48), Vector3(8, 4.4, 8), Color(0.16, 0.43, 0.72))
	_make_box("Shop sign", Vector3(18, 4.8, -43.85), Vector3(5, 0.7, 0.18), Color(0.95, 0.9, 0.35))
	_create_delivery_marker()

func _make_box(label: String, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var box := MeshInstance3D.new()
	box.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	box.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	box.material_override = mat
	box.position = pos
	add_child(box)
	return box

func _make_building(pos: Vector3, seed_value: int) -> void:
	var h := 5.0 + float((seed_value * 7) % 8)
	var w := 5.0 + float(seed_value % 3)
	var colors := [Color(0.72,0.62,0.49), Color(0.58,0.66,0.72), Color(0.78,0.72,0.58), Color(0.62,0.59,0.56)]
	var b := _make_box("City building", pos + Vector3(0, h * 0.5, 0), Vector3(w, h, 7), colors[seed_value % colors.size()])
	buildings.append(b)
	for floor_i in range(int(h / 2.2)):
		for side in [-1, 1]:
			_make_box("Window", pos + Vector3(side * (w * 0.5 + 0.015), 1.5 + floor_i * 2.2, -0.2), Vector3(0.05, 0.85, 1.15), Color(0.18, 0.55, 0.72))

func _make_tree(pos: Vector3) -> void:
	var trunk := _make_box("Tree trunk", pos + Vector3(0, 1.0, 0), Vector3(0.45, 2, 0.45), Color(0.32, 0.19, 0.1))
	var crown := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.5
	sphere.height = 3.0
	crown.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.38, 0.16)
	crown.material_override = mat
	crown.position = pos + Vector3(0, 3.0, 0)
	add_child(crown)

func _setup_rider() -> void:
	rider = CharacterBody3D.new()
	rider.position = Vector3(0, 0.65, 4)
	add_child(rider)
	var body := MeshInstance3D.new()
	var bike := BoxMesh.new()
	bike.size = Vector3(0.85, 0.65, 1.65)
	body.mesh = bike
	var bike_mat := StandardMaterial3D.new()
	bike_mat.albedo_color = Color(0.88, 0.12, 0.08)
	body.material_override = bike_mat
	rider.add_child(body)
	var seat := MeshInstance3D.new()
	var seat_mesh := BoxMesh.new()
	seat_mesh.size = Vector3(0.62, 0.18, 0.7)
	seat.mesh = seat_mesh
	seat.position = Vector3(0, 0.42, 0.05)
	var seat_mat := StandardMaterial3D.new()
	seat_mat.albedo_color = Color(0.08, 0.08, 0.09)
	seat.material_override = seat_mat
	rider.add_child(seat)
	for x in [-0.48, 0.48]:
		var wheel := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.32
		cyl.bottom_radius = 0.32
		cyl.height = 0.16
		wheel.mesh = cyl
		wheel.rotation_degrees.z = 90
		wheel.position = Vector3(x, -0.25, 0)
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color(0.035,0.035,0.04)
		wheel.material_override = wm
		rider.add_child(wheel)

	camera_3d = Camera3D.new()
	camera_3d.position = Vector3(0, 5.2, 9.5)
	camera_3d.rotation_degrees = Vector3(-20, 0, 0)
	rider.add_child(camera_3d)
	camera_3d.current = true

func _create_delivery_marker() -> void:
	delivery_marker = MeshInstance3D.new()
	var marker_mesh := CylinderMesh.new()
	marker_mesh.top_radius = 1.8
	marker_mesh.bottom_radius = 1.8
	marker_mesh.height = 0.12
	delivery_marker.mesh = marker_mesh
	var marker_mat := StandardMaterial3D.new()
	marker_mat.albedo_color = Color(0.15, 0.95, 0.35, 0.8)
	marker_mat.emission_enabled = true
	marker_mat.emission = Color(0.05, 0.5, 0.1)
	delivery_marker.material_override = marker_mat
	delivery_marker.position = delivery_position + Vector3(0, 0.12, 0)
	add_child(delivery_marker)

func _setup_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := ColorRect.new()
	panel.color = Color(0.025, 0.04, 0.055, 0.78)
	panel.position = Vector2(16, 14)
	panel.size = Vector2(350, 100)
	layer.add_child(panel)

	hud_label = Label.new()
	hud_label.position = Vector2(32, 22)
	hud_label.add_theme_font_size_override("font_size", 25)
	layer.add_child(hud_label)

	mission_label = Label.new()
	mission_label.position = Vector2(32, 62)
	mission_label.add_theme_font_size_override("font_size", 18)
	mission_label.add_theme_color_override("font_color", Color(1, 0.88, 0.35))
	layer.add_child(mission_label)

	_add_control_button(layer, "▲", Vector2(1050, 535), "forward")
	_add_control_button(layer, "▼", Vector2(1050, 625), "back")
	_add_control_button(layer, "◀", Vector2(955, 625), "left")
	_add_control_button(layer, "▶", Vector2(1145, 625), "right")
	var deliver_btn := Button.new()
	deliver_btn.text = "تسليم الطلب"
	deliver_btn.position = Vector2(20, 610)
	deliver_btn.size = Vector2(190, 66)
	deliver_btn.add_theme_font_size_override("font_size", 22)
	deliver_btn.pressed.connect(_try_deliver)
	layer.add_child(deliver_btn)

func _add_control_button(layer: CanvasLayer, caption: String, pos: Vector2, control: String) -> void:
	var btn := Button.new()
	btn.text = caption
	btn.position = pos
	btn.size = Vector2(78, 72)
	btn.add_theme_font_size_override("font_size", 28)
	btn.button_down.connect(_set_control.bind(control, true))
	btn.button_up.connect(_set_control.bind(control, false))
	layer.add_child(btn)

func _set_control(control: String, value: bool) -> void:
	match control:
		"forward": forward_pressed = value
		"back": back_pressed = value
		"left": left_pressed = value
		"right": right_pressed = value

func _physics_process(delta: float) -> void:
	var direction := 0.0
	if forward_pressed: direction -= 1.0
	if back_pressed: direction += 1.0
	var steering := 0.0
	if left_pressed: steering += 1.0
	if right_pressed: steering -= 1.0
	rider.velocity = Vector3(steering * speed * 0.7, 0, direction * speed)
	rider.move_and_slide()
	rider.position.x = clampf(rider.position.x, -5.0, 5.0)
	rider.position.z = clampf(rider.position.z, -96.0, 18.0)
	var target := rider.global_position + Vector3(0, 5.2, 9.5)
	camera_3d.global_position = camera_3d.global_position.lerp(target, minf(delta * 5.0, 1.0))
	camera_3d.look_at(rider.global_position + Vector3(0, 0.8, -5), Vector3.UP)
	if rider.global_position.distance_to(delivery_position) < 5.0:
		mission_label.text = "وصلت! اضغط تسليم الطلب"

func _try_deliver() -> void:
	if rider.global_position.distance_to(delivery_position) < 5.0 and has_package:
		has_package = false
		money += 25
		delivered += 1
		mission_label.text = "تم التسليم! +25 دينار"
		delivery_marker.visible = false
		_update_hud()
	elif has_package:
		mission_label.text = "اتبع العلامة الخضراء لتوصيل الطلب"

func _update_hud() -> void:
	hud_label.text = "الفلوس: %d د.ل    الطلبات: %d" % [money, delivered]
	if has_package:
		mission_label.text = "المهمة: وصل الطلب إلى العلامة الخضراء"
	else:
		mission_label.text = "ممتاز! أنهيت أول توصيل"
