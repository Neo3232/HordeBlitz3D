extends Node3D
## Root scene coordinator: 45-degree isometric follow camera, stylized fantasy trees,
## mossy boulders, ancient stone ruins (with proper collision & clear center arena).

@onready var player: PlayerController = $Player
@onready var camera: Camera3D = $IsoCamera
@onready var crowd_manager: HordeCrowdManager = $HordeCrowdManager
@onready var spawner: EnemySpawner = $EnemySpawner
@onready var hud: CanvasLayer = $HUD
@onready var props_root: Node3D = $EnvironmentProps

const CAMERA_OFFSET := Vector3(0.0, 21.0, 21.0)


func _ready() -> void:
	GameManager.camera_ref = camera
	player.set_virtual_joystick(hud.joystick)
	player.weapon_system.crowd_manager = crowd_manager
	spawner.crowd_manager = crowd_manager
	_populate_stylized_arena_props()


func _process(delta: float) -> void:
	if player == null:
		return
	var desired := player.global_position + CAMERA_OFFSET
	camera.global_position = camera.global_position.lerp(desired, 9.0 * delta)
	camera.look_at(player.global_position, Vector3.UP)


func _populate_stylized_arena_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001

	var bark_mat := _mat(Color(0.36, 0.24, 0.14), 0.9)
	var leaf_mat := _mat(Color(0.16, 0.52, 0.20), 0.8)
	var leaf_hi := _mat(Color(0.24, 0.68, 0.24), 0.78)
	var rock_mat := _mat(Color(0.46, 0.48, 0.50), 0.88)
	var ruin_mat := _mat(Color(0.62, 0.60, 0.55), 0.85)

	# Keep center 14m completely clear so hero never gets stuck on spawn!
	for i in range(36):
		var angle := rng.randf() * TAU
		var dist := rng.randf_range(15.0, 42.0)
		var pos := Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
		var kind := i % 3
		if kind == 0:
			_spawn_stylized_tree(pos, rng.randf_range(0.95, 1.45), bark_mat, leaf_mat, leaf_hi)
		elif kind == 1:
			_spawn_boulder_cluster(pos, rng.randf_range(0.85, 1.35), rock_mat)
		else:
			_spawn_stone_ruin(pos, rng.randf() * TAU, ruin_mat)


func _spawn_stylized_tree(pos: Vector3, s: float, bark: Material, leaf1: Material, leaf2: Material) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 16
	body.position = pos
	body.scale = Vector3(s, s, s)

	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.65
	shape.height = 2.5
	col.shape = shape
	col.position = Vector3(0, 1.25, 0)
	body.add_child(col)

	var trunk := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 0.28
	tc.bottom_radius = 0.42
	tc.height = 1.8
	trunk.mesh = tc
	trunk.material_override = bark
	trunk.position = Vector3(0, 0.9, 0)
	body.add_child(trunk)

	# 3-tier stylized pine canopy
	for tier in range(3):
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.08
		cm.bottom_radius = 1.55 - tier * 0.34
		cm.height = 1.5
		cm.radial_segments = 8
		cone.mesh = cm
		cone.material_override = leaf1 if tier == 0 else leaf2
		cone.position = Vector3(0, 1.9 + tier * 0.95, 0)
		body.add_child(cone)

	props_root.add_child(body)


func _spawn_boulder_cluster(pos: Vector3, s: float, rock: Material) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 16
	body.position = pos
	body.scale = Vector3(s, s, s)

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.25
	col.shape = sph
	col.position = Vector3(0, 0.7, 0)
	body.add_child(col)

	var offsets := [Vector3(0, 0.65, 0), Vector3(0.85, 0.42, 0.45), Vector3(-0.72, 0.38, -0.4)]
	var radii := [1.15, 0.72, 0.64]
	for idx in range(3):
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = radii[idx]
		sm.height = radii[idx] * 1.45
		sm.radial_segments = 7
		sm.rings = 4
		mi.mesh = sm
		mi.material_override = rock
		mi.position = offsets[idx]
		body.add_child(mi)

	props_root.add_child(body)


func _spawn_stone_ruin(pos: Vector3, rot_y: float, ruin: Material) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 16
	body.position = pos
	body.rotation.y = rot_y

	var col := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.1, 2.8, 1.1)
	col.shape = bx
	col.position = Vector3(0, 1.4, 0)
	body.add_child(col)

	var pillar := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.95, 2.8, 0.95)
	pillar.mesh = pm
	pillar.material_override = ruin
	pillar.position = Vector3(0, 1.4, 0)
	body.add_child(pillar)

	var cap := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.25, 0.35, 1.25)
	cap.mesh = cm
	cap.material_override = ruin
	cap.position = Vector3(0, 2.85, 0)
	body.add_child(cap)

	props_root.add_child(body)


func _mat(col: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m
