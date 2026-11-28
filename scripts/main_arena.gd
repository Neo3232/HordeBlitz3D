extends Node3D
## Root scene coordinator: binds 45-degree isometric follow camera, scatters
## stylized environment boulders/ruins (auto-loading Quaternius/Kenney GLBs if present),
## and connects Player, HordeCrowdManager, EnemySpawner, and HUD.

@onready var player: PlayerController = $Player
@onready var camera: Camera3D = $IsoCamera
@onready var crowd_manager: HordeCrowdManager = $HordeCrowdManager
@onready var spawner: EnemySpawner = $EnemySpawner
@onready var hud: CanvasLayer = $HUD
@onready var props_root: Node3D = $EnvironmentProps

const CAMERA_OFFSET := Vector3(0.0, 22.0, 22.0)  # True 45-degree top-down isometric angle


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
	camera.global_position = camera.global_position.lerp(desired, 8.0 * delta)
	camera.look_at(player.global_position, Vector3.UP)


func _populate_stylized_arena_props() -> void:
	# Scatter stylized rock formations & stone ruins around the grassy field
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var rock_glb := "res://assets/models/environment/Rock_1.glb"
	var packed_rock: PackedScene = load(rock_glb) if ResourceLoader.exists(rock_glb) else null

	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.42, 0.44, 0.46)
	rock_mat.roughness = 0.85

	for i in range(28):
		var angle := rng.randf() * TAU
		var dist := rng.randf_range(12.0, 44.0)
		var pos := Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
		if packed_rock != null:
			var r := packed_rock.instantiate()
			r.position = pos
			r.rotation.y = rng.randf() * TAU
			var s := rng.randf_range(0.9, 1.8)
			r.scale = Vector3(s, s, s)
			props_root.add_child(r)
		else:
			var mi := MeshInstance3D.new()
			var mesh := PrismMesh.new()
			mesh.size = Vector3(rng.randf_range(1.8, 3.4), rng.randf_range(1.4, 2.8), rng.randf_range(1.8, 3.4))
			mi.mesh = mesh
			mi.material_override = rock_mat
			mi.position = pos + Vector3(0, mesh.size.y * 0.4, 0)
			mi.rotation.y = rng.randf() * TAU
			props_root.add_child(mi)
