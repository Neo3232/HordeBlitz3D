extends CharacterBody3D
class_name PlayerController
## Lone Hero controller in yellow combat suit/armor.
## Supports mobile Virtual Joystick + WASD/Arrow keys, auto-faces nearest target
## while running, drives IDLE/RUN/HIT/DIE animations, and mounts dual blasters via bone sockets.

@export var hero_glb_path: String = "res://assets/models/hero/hero_cyberpunk.glb"
@export var move_speed: float = 8.5
@export var max_hp: float = 100.0
@export var pickup_magnet_radius: float = 4.2
@export var arena_half_extent: float = 46.0

var current_hp: float = 100.0
var is_dead: bool = false
var _invuln_timer: float = 0.0
var _anim_player: AnimationPlayer = null
var _current_anim: String = ""
var _virtual_joystick: Control = null

@onready var model_pivot: Node3D = $ModelPivot
@onready var weapon_attacher: WeaponBoneAttacher = $WeaponBoneAttacher
@onready var weapon_system: Node3D = $WeaponSystem


func _ready() -> void:
	current_hp = max_hp
	GameManager.player_ref = self
	_setup_hero_model()
	weapon_attacher.attach_to_character(model_pivot)
	if weapon_system.has_method("bind_muzzles"):
		weapon_system.bind_muzzles(weapon_attacher.right_muzzle, weapon_attacher.left_muzzle)
	GameManager.health_changed.emit(current_hp, max_hp)


func set_virtual_joystick(joystick: Control) -> void:
	_virtual_joystick = joystick


func _physics_process(delta: float) -> void:
	if is_dead or not GameManager.is_running:
		return

	if _invuln_timer > 0.0:
		_invuln_timer -= delta

	var input_vec := _read_move_input()
	# Convert 2D screen joystick into 3D isometric top-down movement (X/Z plane)
	var move_dir := Vector3(input_vec.x, 0.0, input_vec.y)
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()

	velocity.x = move_dir.x * move_speed
	velocity.z = move_dir.z * move_speed
	velocity.y = 0.0
	move_and_slide()

	# Keep hero inside the arena bounds
	global_position.x = clamp(global_position.x, -arena_half_extent, arena_half_extent)
	global_position.z = clamp(global_position.z, -arena_half_extent, arena_half_extent)
	global_position.y = 0.0

	# Auto-face nearest enemy when shooting; otherwise face movement direction
	var target: Node3D = weapon_system.get_nearest_enemy() if weapon_system.has_method("get_nearest_enemy") else null
	var look_dir := Vector3.ZERO
	if target != null and is_instance_valid(target):
		look_dir = (target.global_position - global_position)
		look_dir.y = 0.0
	elif move_dir.length_squared() > 0.01:
		look_dir = move_dir

	if look_dir.length_squared() > 0.001:
		var target_yaw := atan2(-look_dir.x, -look_dir.z)
		model_pivot.rotation.y = lerp_angle(model_pivot.rotation.y, target_yaw, 14.0 * delta)

	_update_animation(move_dir.length() > 0.1)


func _read_move_input() -> Vector2:
	var joy_vec := Vector2.ZERO
	if _virtual_joystick != null and _virtual_joystick.has_method("get_output"):
		joy_vec = _virtual_joystick.get_output()
	if joy_vec.length_squared() > 0.001:
		return joy_vec

	# Desktop keyboard fallback for rapid editor testing
	var kb := Vector2(
		Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left"),
		Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
	)
	return kb.normalized() if kb.length() > 1.0 else kb


func take_damage(amount: float) -> void:
	if is_dead or _invuln_timer > 0.0:
		return
	current_hp = max(0.0, current_hp - amount)
	_invuln_timer = 0.35
	AudioManager.play_sfx("player_hit")
	GameManager.health_changed.emit(current_hp, max_hp)
	_play_anim_if_exists(["HitRecieve", "Hit", "Impact", "HitReact"])

	if current_hp <= 0.0:
		is_dead = true
		_play_anim_if_exists(["Death", "Die", "Dead"])
		GameManager.trigger_game_over()


func heal(amount: float) -> void:
	current_hp = min(max_hp, current_hp + amount)
	GameManager.health_changed.emit(current_hp, max_hp)


func _setup_hero_model() -> void:
	if ResourceLoader.exists(hero_glb_path):
		var packed: PackedScene = load(hero_glb_path)
		if packed != null:
			var inst: Node3D = packed.instantiate()
			model_pivot.add_child(inst)
			_apply_yellow_combat_suit_tint(inst)
			_anim_player = _find_animation_player(inst)
			return

	# Stylized yellow combat-suit hero fallback (runs immediately before external GLB download)
	var suit_mat := StandardMaterial3D.new()
	suit_mat.albedo_color = Color(0.98, 0.78, 0.10)  # Signature yellow combat armor
	suit_mat.roughness = 0.35
	suit_mat.metallic = 0.25

	var visor_mat := StandardMaterial3D.new()
	visor_mat.albedo_color = Color(0.1, 0.85, 1.0)
	visor_mat.emission_enabled = true
	visor_mat.emission = Color(0.1, 0.85, 1.0)
	visor_mat.emission_energy_multiplier = 2.0

	var torso := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.36
	cap.height = 1.2
	torso.mesh = cap
	torso.position = Vector3(0, 0.9, 0)
	torso.material_override = suit_mat
	model_pivot.add_child(torso)

	var head := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.30
	head.mesh = sph
	head.position = Vector3(0, 1.68, 0)
	head.material_override = suit_mat
	model_pivot.add_child(head)

	var visor := MeshInstance3D.new()
	var vbox := BoxMesh.new()
	vbox.size = Vector3(0.38, 0.14, 0.22)
	visor.mesh = vbox
	visor.position = Vector3(0, 1.70, -0.22)
	visor.material_override = visor_mat
	model_pivot.add_child(visor)


func _apply_yellow_combat_suit_tint(node: Node) -> void:
	if node is MeshInstance3D:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.98, 0.78, 0.12)
		mat.metallic = 0.25
		mat.roughness = 0.4
		node.material_overlay = null
		if node.mesh != null and node.get_surface_override_material_count() > 0:
			node.set_surface_override_material(0, mat)
	for c in node.get_children():
		_apply_yellow_combat_suit_tint(c)


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for c in node.get_children():
		var found := _find_animation_player(c)
		if found != null:
			return found
	return null


func _update_animation(is_moving: bool) -> void:
	if _anim_player == null:
		return
	if is_moving:
		_play_anim_if_exists(["Run", "Run_Shoot", "Running", "Walk"])
	else:
		_play_anim_if_exists(["Idle", "Idle_Gun", "Idle_Neutral"])


func _play_anim_if_exists(names: Array) -> void:
	if _anim_player == null:
		return
	for n in names:
		if _anim_player.has_animation(n):
			if _current_anim != n:
				_current_anim = n
				_anim_player.play(n, 0.15)
			return
