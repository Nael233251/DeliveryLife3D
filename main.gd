extends Node3D

var player: CharacterBody3D
var camera_3d: Camera3D
var hud: Label
var mission: Label
var health := 100
var crystals := 0
var rescued := false
var move_forward := false
var move_back := false
var move_left := false
var move_right := false
var enemies: Array[Node3D] = []
var pickups: Array[Node3D] = []
var attack_cooldown := 0.0
var game_won := false

func _ready() -> void:
	_setup_world()
	_setup_player()
	_setup_ui()
	_update_hud()

func _mat(color: Color, glow: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.88
	if glow:
		m.emission_enabled = true
		m.emission = color * 0.65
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

func _sphere(parent: Node3D, pos: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	n.mesh = mesh
	n.material_override = _mat(color, true)
	n.position = pos
	parent.add_child(n)
	return n

func _setup_world() -> void:
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.52, 0.67, 0.78)
	env.ambient_light_energy = 0.9
	env_node.environment = env
	add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.35
	add_child(sun)

	# Island, beach and shallow ocean.
	_box(self, Vector3(0, -1.0, 0), Vector3(100, 1.5, 100), Color(0.12, 0.36, 0.48))
	_box(self, Vector3(0, -0.15, 0), Vector3(66, 1.0, 66), Color(0.77, 0.67, 0.43))
	_box(self, Vector3(0, 0.15, 0), Vector3(53, 0.8, 53), Color(0.20, 0.43, 0.22))
	# Raised jungle hills.
	for p in [Vector3(-14, 1.4, -13), Vector3(13, 1.0, 12), Vector3(15, 0.8, -15)]:
		var hill := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 8.0
		hm.height = 6.0
		hill.mesh = hm
		hill.material_override = _mat(Color(0.16, 0.36, 0.18))
		hill.position = p
		hill.scale = Vector3(1.4, 0.55, 1.2)
		add_child(hill)

	# Palm trees and rocks.
	for i in range(34):
		var angle := float(i) * 2.399
		var radius := 13.0 + float((i * 7) % 11)
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		if Vector2(x, z).length() < 9.0:
			continue
		_make_tree(Vector3(x, 0.2, z), i)
	for i in range(15):
		var x := float((i * 13) % 29) - 14.0
		var z := float((i * 9) % 27) - 13.0
		if Vector2(x, z).length() > 7.0:
			_make_rock(Vector3(x, 0.25, z))

	# Wrecked plane and rescue radio hut.
	_box(self, Vector3(-8, 0.8, 5), Vector3(7, 0.65, 2.2), Color(0.72, 0.74, 0.68))
	_box(self, Vector3(-8, 1.35, 5), Vector3(2.0, 0.8, 1.8), Color(0.28, 0.34, 0.38))
	_box(self, Vector3(10, 1.3, -9), Vector3(5.0, 2.6, 4.0), Color(0.42, 0.25, 0.13))
	_box(self, Vector3(10, 2.8, -9), Vector3(5.6, 0.35, 4.6), Color(0.25, 0.13, 0.09))
	_box(self, Vector3(10, 1.2, -6.9), Vector3(1.0, 1.6, 0.12), Color(0.18, 0.35, 0.48))

	# Glowing crystals to collect.
	for p in [Vector3(8, 0.8, 8), Vector3(-13, 0.8, -7), Vector3(3, 0.8, -18), Vector3(-18, 0.8, 9), Vector3(17, 0.8, 3)]:
		var c := _sphere(self, p, 0.65, Color(0.1, 0.85, 1.0))
		pickups.append(c)
	# Strange island creatures.
	for p in [Vector3(12, 0.8, 3), Vector3(-12, 0.8, -12), Vector3(4, 0.8, 17)]:
		_make_enemy(p)

func _make_tree(pos: Vector3, seed_value: int) -> void:
	var trunk := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.22
	cyl.bottom_radius = 0.38
	cyl.height = 3.8
	trunk.mesh = cyl
	trunk.material_override = _mat(Color(0.35, 0.20, 0.10))
	trunk.position = pos + Vector3(0, 1.9, 0)
	add_child(trunk)
	var leaves := _sphere(self, pos + Vector3(0, 4.1, 0), 1.8, Color(0.08, 0.32, 0.14))
	leaves.scale = Vector3(1.0, 1.35, 1.0)
	for j in range(3):
		var leaf := _sphere(self, pos + Vector3(cos(j * 2.1) * 1.2, 3.5, sin(j * 2.1) * 1.2), 1.1, Color(0.10, 0.39, 0.16))

func _make_rock(pos: Vector3) -> void:
	var rock := _sphere(self, pos, 1.0, Color(0.38, 0.40, 0.37))
	rock.scale = Vector3(1.4, 0.75, 1.0)

func _make_enemy(pos: Vector3) -> void:
	var e := Node3D.new()
	e.position = pos
	add_child(e)
	var body := _sphere(e, Vector3(0, 0.9, 0), 0.85, Color(0.35, 0.10, 0.42))
	body.scale = Vector3(1.0, 1.2, 0.8)
	_sphere(e, Vector3(0, 1.75, 0), 0.55, Color(0.48, 0.15, 0.52))
	_sphere(e, Vector3(-0.22, 1.85, -0.42), 0.12, Color(1.0, 0.15, 0.1))
	_sphere(e, Vector3(0.22, 1.85, -0.42), 0.12, Color(1.0, 0.15, 0.1))
	enemies.append(e)

func _setup_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 0.9, 12)
	add_child(player)
	var body := _sphere(player, Vector3(0, 0.9, 0), 0.55, Color(0.15, 0.35, 0.78))
	body.scale = Vector3(0.8, 1.4, 0.65)
	_sphere(player, Vector3(0, 1.85, 0), 0.42, Color(0.78, 0.58, 0.40))
	_box(player, Vector3(0, 1.15, -0.48), Vector3(0.65, 0.7, 0.2), Color(0.12, 0.15, 0.18))
	var camera_mount := Node3D.new()
	camera_mount.position = Vector3(0, 3.0, 7.0)
	player.add_child(camera_mount)
	camera_3d = Camera3D.new()
	camera_3d.position = Vector3(0, 0, 0)
	camera_3d.rotation_degrees = Vector3(-13, 0, 0)
	camera_mount.add_child(camera_3d)
	camera_3d.current = true

func _setup_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := ColorRect.new()
	panel.color = Color(0.015, 0.035, 0.045, 0.82)
	panel.position = Vector2(14, 12)
	panel.size = Vector2(480, 112)
	layer.add_child(panel)
	hud = Label.new()
	hud.position = Vector2(28, 20)
	hud.add_theme_font_size_override("font_size", 25)
	layer.add_child(hud)
	mission = Label.new()
	mission.position = Vector2(28, 66)
	mission.add_theme_font_size_override("font_size", 18)
	mission.add_theme_color_override("font_color", Color(0.55, 0.95, 1.0))
	layer.add_child(mission)
	_add_button(layer, "▲", Vector2(1080, 520), "forward")
	_add_button(layer, "▼", Vector2(1080, 620), "back")
	_add_button(layer, "◀", Vector2(980, 620), "left")
	_add_button(layer, "▶", Vector2(1180, 620), "right")
	var attack := Button.new()
	attack.text = "ضرب"
	attack.position = Vector2(850, 610)
	attack.size = Vector2(110, 78)
	attack.add_theme_font_size_override("font_size", 24)
	attack.pressed.connect(_attack)
	layer.add_child(attack)

func _add_button(layer: CanvasLayer, caption: String, pos: Vector2, control: String) -> void:
	var btn := Button.new()
	btn.text = caption
	btn.position = pos
	btn.size = Vector2(82, 72)
	btn.add_theme_font_size_override("font_size", 28)
	btn.button_down.connect(_set_move.bind(control, true))
	btn.button_up.connect(_set_move.bind(control, false))
	layer.add_child(btn)

func _set_move(control: String, value: bool) -> void:
	match control:
		"forward": move_forward = value
		"back": move_back = value
		"left": move_left = value
		"right": move_right = value

func _physics_process(delta: float) -> void:
	if game_won:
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
		if is_instance_valid(enemy):
			var to_player := player.global_position - enemy.global_position
			if to_player.length() < 13.0 and to_player.length() > 1.5:
				enemy.position += to_player.normalized() * delta * 2.1
			elif to_player.length() <= 1.5:
				health = maxi(0, health - 1)
				_update_hud()
				if health == 0:
					mission.text = "انتهت اللعبة! أعد تشغيلها للمحاولة"
	for crystal in pickups:
		if is_instance_valid(crystal) and crystal.visible and player.global_position.distance_to(crystal.global_position) < 2.0:
			crystal.visible = false
			crystals += 1
			_update_hud()
	if crystals >= 5 and not rescued:
		mission.text = "جمعت البلورات! اقترب من كوخ الراديو عند الجهة الشرقية"
	if crystals >= 5 and player.global_position.distance_to(Vector3(10, 0, -9)) < 5.0:
		rescued = true
		game_won = true
		mission.text = "نجحت! أرسلت إشارة الإنقاذ وهربت من الجزيرة!"

func _attack() -> void:
	if attack_cooldown > 0.0 or game_won:
		return
	attack_cooldown = 0.65
	for enemy in enemies:
		if is_instance_valid(enemy) and player.global_position.distance_to(enemy.global_position) < 4.0:
			enemies.erase(enemy)
			enemy.queue_free()
			mission.text = "هزمت مخلوقاً! تابع الاستكشاف"
			return
	mission.text = "اقترب من المخلوق قبل الضرب"

func _update_hud() -> void:
	hud.text = "الصحة: %d   البلورات: %d/5" % [health, crystals]
	if crystals < 5:
		mission.text = "المهمة: اجمع 5 بلورات زرقاء من الجزيرة"
