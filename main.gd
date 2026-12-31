extends Node3D

var player: CharacterBody3D
var camera_3d: Camera3D
var hud: Label
var mission: Label
var notice: Label
var restart_button: Button
var health := 100
var crystals := 0
var move_forward := false
var move_back := false
var move_left := false
var move_right := false
var enemies: Array[Node3D] = []
var pickups: Array[Node3D] = []
var attack_cooldown := 0.0
var game_over := false
var won := false
var radio_position := Vector3(18, 0, -17)

func _ready() -> void:
	_setup_world()
	_setup_player()
	_setup_ui()
	_update_hud()
	_show_notice("أهلاً بك! ابحث عن البلورات الزرقاء الخمس.")

func _mat(color: Color, glow: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	if glow:
		m.emission_enabled = true
		m.emission = color * 0.8
	return m

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	n.mesh = mesh
	n.material_override = _mat(color)
	n.position = pos
	parent.add_child(n)
	return n

func _sphere(parent: Node3D, pos: Vector3, radius: float, color: Color, glow: bool = false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	n.mesh = mesh
	n.material_override = _mat(color, glow)
	n.position = pos
	parent.add_child(n)
	return n

func _setup_world() -> void:
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.56, 0.68, 0.78)
	env.ambient_light_energy = 0.85
	env_node.environment = env
	add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.25
	add_child(sun)

	# Ocean and solid island ground.
	_box(self, Vector3(0, -1.25, 0), Vector3(120, 1.0, 120), Color(0.035, 0.24, 0.38))
	var ground := StaticBody3D.new()
	ground.position.y = -0.45
	add_child(ground)
	_box(ground, Vector3.ZERO, Vector3(58, 0.9, 58), Color(0.22, 0.43, 0.22))
	var ground_shape := CollisionShape3D.new()
	var ground_box := BoxShape3D.new()
	ground_box.size = Vector3(58, 0.9, 58)
	ground_shape.shape = ground_box
	ground.add_child(ground_shape)
	_box(self, Vector3(0, -0.05, 0), Vector3(58, 0.18, 58), Color(0.72, 0.61, 0.39))

	# Hills, jungle and rocks.
	for p in [Vector3(-15, 1.0, -13), Vector3(13, 0.8, 12), Vector3(15, 0.6, -15), Vector3(-17, 0.6, 14)]:
		var hill := _sphere(self, p, 7.0, Color(0.13, 0.32, 0.17))
		hill.scale = Vector3(1.5, 0.55, 1.2)
	for i in range(38):
		var angle := float(i) * 2.399
		var radius := 12.0 + float((i * 7) % 12)
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		if Vector2(x, z).length() > 10.0 and Vector2(x, z).length() < 27.0:
			_make_tree(Vector3(x, 0.05, z), i)
	for i in range(17):
		var x := float((i * 13) % 31) - 15.0
		var z := float((i * 9) % 29) - 14.0
		if Vector2(x, z).length() > 8.0:
			var rock := _sphere(self, Vector3(x, 0.35, z), 0.8, Color(0.34, 0.38, 0.37))
			rock.scale = Vector3(1.5, 0.75, 1.0)

	# Plane wreck and radio hut landmarks.
	var wreck := Node3D.new()
	wreck.position = Vector3(-11, 0.35, 7)
	add_child(wreck)
	var wing := _box(wreck, Vector3.ZERO, Vector3(8, 0.35, 2.0), Color(0.72, 0.74, 0.68))
	wing.rotation.y = -0.18
	_box(wreck, Vector3(0, 0.55, 0), Vector3(2.0, 0.8, 1.7), Color(0.28, 0.35, 0.40))
	_box(wreck, Vector3(-2.8, 0.25, 1.8), Vector3(2.0, 0.3, 0.5), Color(0.62, 0.28, 0.12))

	var hut := Node3D.new()
	hut.position = radio_position
	add_child(hut)
	_box(hut, Vector3(0, 1.15, 0), Vector3(5.0, 2.3, 4.0), Color(0.43, 0.25, 0.13))
	_box(hut, Vector3(0, 2.45, 0), Vector3(5.6, 0.35, 4.6), Color(0.24, 0.12, 0.08))
	_box(hut, Vector3(0, 1.1, 2.06), Vector3(1.0, 1.7, 0.12), Color(0.12, 0.36, 0.52))
	_box(hut, Vector3(1.7, 3.7, 0), Vector3(0.12, 2.4, 0.12), Color(0.65, 0.68, 0.72))
	_sphere(hut, Vector3(1.7, 4.9, 0), 0.28, Color(0.2, 0.9, 1.0), true)

	# Five glowing crystals in different parts of the island.
	for p in [Vector3(8, 0.9, 8), Vector3(-17, 0.9, -7), Vector3(2, 0.9, -21), Vector3(-20, 0.9, 13), Vector3(20, 0.9, 5)]:
		var crystal := Node3D.new()
		crystal.position = p
		add_child(crystal)
		var gem := _sphere(crystal, Vector3.ZERO, 0.62, Color(0.08, 0.82, 1.0), true)
		gem.scale = Vector3(0.72, 1.35, 0.72)
		var ring := MeshInstance3D.new()
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 0.8
		ring_mesh.outer_radius = 0.92
		ring.mesh = ring_mesh
		ring.material_override = _mat(Color(0.12, 0.72, 1.0), true)
		ring.rotation.x = deg_to_rad(72)
		crystal.add_child(ring)
		pickups.append(crystal)

	for p in [Vector3(12, 0.7, 3), Vector3(-12, 0.7, -12), Vector3(4, 0.7, 18), Vector3(-21, 0.7, -18)]:
		_make_enemy(p)

func _make_tree(pos: Vector3, seed_value: int) -> void:
	var trunk := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.20
	cyl.bottom_radius = 0.34
	cyl.height = 3.5
	trunk.mesh = cyl
	trunk.material_override = _mat(Color(0.34, 0.19, 0.09))
	trunk.position = pos + Vector3(0, 1.75, 0)
	add_child(trunk)
	var crown := _sphere(self, pos + Vector3(0, 3.8, 0), 1.65, Color(0.06, 0.29, 0.12))
	crown.scale = Vector3(1.1, 1.25, 1.1)
	for j in range(4):
		var a := float(j) * 1.57 + float(seed_value) * 0.1
		_sphere(self, pos + Vector3(cos(a) * 1.0, 3.25, sin(a) * 1.0), 0.95, Color(0.08, 0.37, 0.15))

func _make_enemy(pos: Vector3) -> void:
	var enemy := Node3D.new()
	enemy.position = pos
	enemy.set_meta("damage_timer", 0.0)
	add_child(enemy)
	var body := _sphere(enemy, Vector3(0, 0.72, 0), 0.72, Color(0.32, 0.08, 0.38))
	body.scale = Vector3(1.0, 1.15, 0.85)
	_sphere(enemy, Vector3(0, 1.52, 0), 0.48, Color(0.48, 0.13, 0.50))
	_sphere(enemy, Vector3(-0.19, 1.62, -0.38), 0.105, Color(1.0, 0.18, 0.08), true)
	_sphere(enemy, Vector3(0.19, 1.62, -0.38), 0.105, Color(1.0, 0.18, 0.08), true)
	enemies.append(enemy)

func _setup_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 0.95, 12)
	add_child(player)
	var capsule := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.42
	capsule_shape.height = 1.8
	capsule.shape = capsule_shape
	player.add_child(capsule)
	var body := _sphere(player, Vector3(0, 0.0, 0), 0.48, Color(0.12, 0.32, 0.82))
	body.scale = Vector3(0.85, 1.35, 0.65)
	_sphere(player, Vector3(0, 0.82, 0), 0.36, Color(0.78, 0.57, 0.39))
	_box(player, Vector3(0, 0.15, -0.40), Vector3(0.58, 0.55, 0.18), Color(0.10, 0.13, 0.18))
	camera_3d = Camera3D.new()
	camera_3d.position = Vector3(0, 5.2, 8.8)
	camera_3d.rotation_degrees = Vector3(-22, 0, 0)
	camera_3d.current = true
	player.add_child(camera_3d)

func _setup_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.02
	panel.anchor_top = 0.025
	panel.anchor_right = 0.55
	panel.anchor_bottom = 0.19
	root.add_child(panel)
	var info := VBoxContainer.new()
	panel.add_child(info)
	hud = Label.new()
	hud.add_theme_font_size_override("font_size", 22)
	info.add_child(hud)
	mission = Label.new()
	mission.add_theme_font_size_override("font_size", 16)
	mission.add_theme_color_override("font_color", Color(0.45, 0.9, 1.0))
	info.add_child(mission)

	notice = Label.new()
	notice.anchor_left = 0.25
	notice.anchor_right = 0.75
	notice.anchor_top = 0.21
	notice.anchor_bottom = 0.30
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_font_size_override("font_size", 20)
	notice.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	root.add_child(notice)

	_add_button(root, "▲", 0.10, 0.72, 0.21, 0.84, "forward")
	_add_button(root, "▼", 0.10, 0.86, 0.21, 0.98, "back")
	_add_button(root, "◀", 0.00, 0.86, 0.10, 0.98, "left")
	_add_button(root, "▶", 0.21, 0.86, 0.31, 0.98, "right")
	var attack := Button.new()
	attack.text = "⚔ هجوم"
	attack.anchor_left = 0.78
	attack.anchor_right = 0.98
	attack.anchor_top = 0.82
	attack.anchor_bottom = 0.96
	attack.add_theme_font_size_override("font_size", 21)
	attack.pressed.connect(_attack)
	root.add_child(attack)

	restart_button = Button.new()
	restart_button.text = "إعادة المحاولة"
	restart_button.anchor_left = 0.36
	restart_button.anchor_right = 0.64
	restart_button.anchor_top = 0.55
	restart_button.anchor_bottom = 0.66
	restart_button.visible = false
	restart_button.pressed.connect(_restart)
	root.add_child(restart_button)

func _add_button(root: Control, caption: String, left: float, top: float, right: float, bottom: float, control: String) -> void:
	var btn := Button.new()
	btn.text = caption
	btn.anchor_left = left
	btn.anchor_top = top
	btn.anchor_right = right
	btn.anchor_bottom = bottom
	btn.add_theme_font_size_override("font_size", 25)
	btn.button_down.connect(_set_move.bind(control, true))
	btn.button_up.connect(_set_move.bind(control, false))
	root.add_child(btn)

func _set_move(control: String, value: bool) -> void:
	match control:
		"forward": move_forward = value
		"back": move_back = value
		"left": move_left = value
		"right": move_right = value

func _process(delta: float) -> void:
	if game_over:
		return
	for crystal in pickups:
		if is_instance_valid(crystal) and crystal.visible:
			crystal.rotate_y(delta * 1.25)
			crystal.position.y = 0.9 + sin(Time.get_ticks_msec() * 0.002 + crystal.position.x) * 0.12

func _physics_process(delta: float) -> void:
	if game_over:
		return
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	var input_dir := Vector2.ZERO
	if move_left: input_dir.x -= 1.0
	if move_right: input_dir.x += 1.0
	if move_forward: input_dir.y -= 1.0
	if move_back: input_dir.y += 1.0
	var direction := Vector3(input_dir.x, 0, input_dir.y).normalized()
	player.velocity.x = direction.x * 7.0
	player.velocity.z = direction.z * 7.0
	player.move_and_slide()
	player.position.x = clampf(player.position.x, -27.0, 27.0)
	player.position.z = clampf(player.position.z, -27.0, 27.0)

	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue
		var to_player := player.global_position - enemy.global_position
		var distance := to_player.length()
		if distance < 15.0 and distance > 1.7:
			enemy.position += to_player.normalized() * delta * 2.0
		elif distance <= 1.7:
			var timer := float(enemy.get_meta("damage_timer")) - delta
			if timer <= 0.0:
				health = maxi(0, health - 8)
				timer = 0.8
				_update_hud()
				enemy.set_meta("damage_timer", timer)
				if health <= 0:
					_end_game(false)
			else:
				enemy.set_meta("damage_timer", timer)

	for crystal in pickups:
		if is_instance_valid(crystal) and crystal.visible and player.global_position.distance_to(crystal.global_position) < 2.0:
			crystal.visible = false
			crystals += 1
			_update_hud()
			_show_notice("بلورة جديدة! أحسنت، بقي %d." % (5 - crystals))
	if crystals >= 5 and player.global_position.distance_to(radio_position) < 5.0:
		_end_game(true)

func _attack() -> void:
	if attack_cooldown > 0.0 or game_over:
		return
	attack_cooldown = 0.55
	var closest: Node3D = null
	var best_distance := 4.5
	for enemy in enemies:
		if is_instance_valid(enemy):
			var d := player.global_position.distance_to(enemy.global_position)
			if d < best_distance:
				best_distance = d
				closest = enemy
	if closest != null:
		enemies.erase(closest)
		closest.queue_free()
		_show_notice("هزمت مخلوق الجزيرة! ⚔")
	else:
		_show_notice("اقترب من المخلوق حتى يصيب الهجوم.")

func _update_hud() -> void:
	hud.text = "❤️ الصحة: %d     💎 البلورات: %d/5" % [health, crystals]
	if crystals < 5:
		mission.text = "المهمة: اجمع البلورات الزرقاء الخمس"
	else:
		mission.text = "المهمة الأخيرة: اذهب إلى كوخ الراديو!"

func _show_notice(message: String) -> void:
	notice.text = message
	var timer := get_tree().create_timer(2.4)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(notice):
			notice.text = ""
	)

func _end_game(success: bool) -> void:
	game_over = true
	won = success
	if success:
		mission.text = "اكتملت المهمة!"
		notice.text = "🏆 نجوت من الجزيرة وأرسلت إشارة الإنقاذ!"
	else:
		mission.text = "انتهت المغامرة."
		notice.text = "خسرت! حاول مرة ثانية وابتعد عن المخلوقات."
	restart_button.visible = true

func _restart() -> void:
	get_tree().reload_current_scene()
