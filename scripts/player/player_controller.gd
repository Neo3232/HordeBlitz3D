extends CharacterBody3D
class_name PlayerController

@export var hero_glb_path: String = "res://assets/models/hero/hero_cyberpunk.glb"
@export var move_speed: float = 9.2
@export var max_hp: float = 100.0
@export var pickup_magnet_radius: float = 5.0
@export var arena_half_extent: float = 44.0

var current_hp: float = 100.0
var is_dead: bool = false
var _invuln_timer: float = 0.0
var _anim_player: AnimationPlayer = null
var _current_anim: String = ""
var _virtual_joystick: Control = null
var _run_cycle: float = 0.0
var _left_leg: Node3D = null
var _right_leg: Node3D = null
var _body_bob: Node3D = null

@onready var model_pivot: Node3D = $ModelPivot
@onready var weapon_attacher: WeaponBoneAttacher = $WeaponBoneAttacher
@onready var weapon_system: Node3D = $WeaponSystem


func _ready() -> void:
	current_hp = max_hp
	GameManager.player_ref = self
	_setup_hero_model()
	_add_hero_ground_ring()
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
	var move_dir := Vector3(input_vec.x, 0.0, input_vec.y)
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()

	velocity.x = move_dir.x * move_speed
	velocity.z = move_dir.z * move_speed
	velocity.y = 0.0
	move_and_slide()

	global_position.x = clamp(global_position.x, -arena_half_extent, arena_half_extent)
	global_position.z = clamp(global_position.z, -arena_half_extent, arena_half_extent)
	global_position.y = 0.0

	var target: Node3D = weapon_system.get_nearest_enemy() if weapon_system.has_method("get_nearest_enemy") else null
	var look_dir := Vector3.ZERO
	if target != null and is_instance_valid(target):
		look_dir = (target.global_position - global_position)
		look_dir.y = 0.0
	elif move_dir.length_squared() > 0.01:
		look_dir = move_dir

	if look_dir.length_squared() > 0.001:
		var target_yaw := atan2(-look_dir.x, -look_dir.z)
		model_pivot.rotation.y = lerp_angle(model_pivot.rotation.y, target_yaw, 16.0 * delta)

	var moving := move_dir.length() > 0.08
	_update_animation(moving, delta)


func _read_move_input() -> Vector2:
	var joy_vec := Vector2.ZERO
	if _virtual_joystick != null and _virtual_joystick.has_method("get_output"):
		joy_vec = _virtual_joystick.get_output()
	if joy_vec.length_squared() > 0.001:
		return joy_vec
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
	_play_anim_if_exists(["Hit_A", "HitRecieve", "Hit", "Impact"])
	if current_hp <= 0.0:
		is_dead = true
		_play_anim_if_exists(["Death_A", "Death", "Die"])
		GameManager.trigger_game_over()


func heal(amount: float) -> void:
	current_hp = min(max_hp, current_hp + amount)
	GameManager.health_changed.emit(current_hp, max_hp)


func _add_hero_ground_ring() -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.62
	torus.outer_radius = 0.76
	ring.mesh = torus
	ring.position = Vector3(0, 0.05, 0)
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color(0.15, 0.95, 1.0)
	ring.material_override = rmat
	add_child(ring)


func _setup_hero_model() -> void:
	if ResourceLoader.exists(hero_glb_path):
		var packed: PackedScene = load(hero_glb_path)
		if packed != null:
			var inst: Node3D = packed.instantiate()
			inst.scale = Vector3(0.95, 0.95, 0.95)
			model_pivot.add_child(inst)
			_apply_yellow_combat_suit_tint(inst)
			_anim_player = _find_animation_player(inst)
			return

	# Articulated stylized Yellow Combat-Armor Hero (with helmet, visor, pauldrons, armor plates & running legs)
	var yellow_armor := _make_mat(Color(1.0, 0.80, 0.08), 0.3, 0.32)
	var dark_suit := _make_mat(Color(0.14, 0.16, 0.22), 0.2, 0.55)
	var cyan_glow := _make_emissive_mat(Color(0.12, 0.95, 1.0), 3.0)

	_body_bob = Node3D.new()
	model_pivot.add_child(_body_bob)

	# Legs
	_left_leg = _make_box(Vector3(0.24, 0.62, 0.26), dark_suit, Vector3(-0.18, 0.34, 0))
	_right_leg = _make_box(Vector3(0.24, 0.62, 0.26), dark_suit, Vector3(0.18, 0.34, 0))
	model_pivot.add_child(_left_leg)
	model_pivot.add_child(_right_leg)
	# Yellow boots
	_left_leg.add_child(_make_box(Vector3(0.27, 0.22, 0.34), yellow_armor, Vector3(0, -0.22, -0.04)))
	_right_leg.add_child(_make_box(Vector3(0.27, 0.22, 0.34), yellow_armor, Vector3(0, -0.22, -0.04)))

	# Armored Torso + Glowing Chest Core
	_body_bob.add_child(_make_box(Vector3(0.66, 0.68, 0.42), yellow_armor, Vector3(0, 0.98, 0)))
	_body_bob.add_child(_make_box(Vector3(0.20, 0.20, 0.08), cyan_glow, Vector3(0, 1.04, -0.22)))
	# Belt
	_body_bob.add_child(_make_box(Vector3(0.68, 0.14, 0.44), dark_suit, Vector3(0, 0.66, 0)))

	# Shoulder Pauldrons
	_body_bob.add_child(_make_sphere(0.22, yellow_armor, Vector3(-0.46, 1.24, 0)))
	_body_bob.add_child(_make_sphere(0.22, yellow_armor, Vector3(0.46, 1.24, 0)))
	# Arms pointing forward to hold dual blasters
	_body_bob.add_child(_make_box(Vector3(0.20, 0.20, 0.52), dark_suit, Vector3(-0.48, 1.05, -0.22)))
	_body_bob.add_child(_make_box(Vector3(0.20, 0.20, 0.52), dark_suit, Vector3(0.48, 1.05, -0.22)))

	# Armored Helmet + Glowing Cyan Visor + Crest
	_body_bob.add_child(_make_sphere(0.32, yellow_armor, Vector3(0, 1.62, 0)))
	_body_bob.add_child(_make_box(Vector3(0.44, 0.16, 0.20), cyan_glow, Vector3(0, 1.64, -0.24)))
	_body_bob.add_child(_make_box(Vector3(0.12, 0.14, 0.44), dark_suit, Vector3(0, 1.92, 0.02)))


func _make_mat(col: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	return m


func _make_emissive_mat(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m


func _make_box(sz: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	return mi


func _make_sphere(r: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 8
	mi.mesh = s
	mi.material_override = mat
	mi.position = pos
	return mi


func _apply_yellow_combat_suit_tint(node: Node) -> void:
	if node is MeshInstance3D and node.mesh != null:
		var mat := _make_mat(Color(1.0, 0.80, 0.10), 0.28, 0.35)
		if node.get_surface_override_material_count() > 0:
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


func _update_animation(is_moving: bool, delta: float) -> void:
	if _anim_player != null:
		if is_moving:
			_play_anim_if_exists(["Running_A", "Run", "Run_Shoot", "Running", "Walking_A"])
		else:
			_play_anim_if_exists(["Idle", "Idle_B", "Idle_Gun"])
		return

	# Procedural run animation for articulated armor hero
	if is_moving:
		_run_cycle += delta * 14.0
		if _left_leg != null and _right_leg != null:
			_left_leg.rotation.x = sin(_run_cycle) * 0.65
			_right_leg.rotation.x = -sin(_run_cycle) * 0.65
		if _body_bob != null:
			_body_bob.position.y = abs(sin(_run_cycle)) * 0.12
	else:
		if _left_leg != null and _right_leg != null:
			_left_leg.rotation.x = lerpf(_left_leg.rotation.x, 0.0, 12.0 * delta)
			_right_leg.rotation.x = lerpf(_right_leg.rotation.x, 0.0, 12.0 * delta)
		if _body_bob != null:
			_body_bob.position.y = lerpf(_body_bob.position.y, 0.0, 12.0 * delta)


func _play_anim_if_exists(names: Array) -> void:
	if _anim_player == null:
		return
	for n in names:
		if _anim_player.has_animation(n):
			if _current_anim != n:
				_current_anim = n
				_anim_player.play(n, 0.12)
			return
