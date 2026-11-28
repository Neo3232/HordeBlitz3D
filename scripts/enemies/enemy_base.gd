extends Node3D
class_name EnemyBase
## Pooled mob entity supporting 4 tiers:
## - ZOMBIE (Standard fast swarm)
## - SKELETON (Elite armed warrior with glowing blue eyes)
## - DEMON_BRUTE (Elite purple heavy bruiser)
## - LAVA_BOSS (Colossal fiery lava/rock giant with telegraphed AoE slam)
##
## Auto-loads downloaded .glb models from res://assets/models/enemies/ when present,
## and falls back to instanced-shader stylized low-poly meshes so the prototype runs immediately.

enum EnemyTier { ZOMBIE, SKELETON, DEMON_BRUTE, LAVA_BOSS }

const MODEL_PATHS := {
	EnemyTier.ZOMBIE: "res://assets/models/enemies/zombie.glb",
	EnemyTier.SKELETON: "res://assets/models/enemies/skeleton_warrior.glb",
	EnemyTier.DEMON_BRUTE: "res://assets/models/enemies/demon_brute.glb",
	EnemyTier.LAVA_BOSS: "res://assets/models/enemies/lava_golem_boss.glb",
}

var tier: EnemyTier = EnemyTier.ZOMBIE
var max_hp: float = 40.0
var hp: float = 40.0
var move_speed: float = 3.8
var contact_damage: float = 8.0
var xp_value: float = 5.0
var collision_radius: float = 0.55
var knockback_vel: Vector3 = Vector3.ZERO
var is_active: bool = false

var _flash_timer: float = 0.0
var _boss_aoe_timer: float = 4.5
var _visual_mesh: MeshInstance3D
var _boss_ring: MeshInstance3D
var _loaded_tier_models: Dictionary = {}  # EnemyTier -> Node3D


func _ready() -> void:
	_build_fallback_visual()


func configure(p_tier: EnemyTier, spawn_pos: Vector3, wave_scale: float) -> void:
	tier = p_tier
	global_position = Vector3(spawn_pos.x, 0.0, spawn_pos.z)
	knockback_vel = Vector3.ZERO
	_flash_timer = 0.0
	is_active = true
	_activate_tier_visual(tier)

	match tier:
		EnemyTier.ZOMBIE:
			max_hp = 32.0 * wave_scale
			move_speed = randf_range(3.6, 4.4)
			contact_damage = 6.0
			xp_value = 5.0
			collision_radius = 0.50
			scale = Vector3.ONE
			_set_fallback_tint(Color(0.45, 0.48, 0.36))
		EnemyTier.SKELETON:
			max_hp = 95.0 * wave_scale
			move_speed = 4.1
			contact_damage = 12.0
			xp_value = 16.0
			collision_radius = 0.62
			scale = Vector3(1.18, 1.18, 1.18)
			_set_fallback_tint(Color(0.86, 0.88, 0.94), Color(0.1, 0.75, 1.0))  # Glowing blue eyes
		EnemyTier.DEMON_BRUTE:
			max_hp = 180.0 * wave_scale
			move_speed = 3.2
			contact_damage = 18.0
			xp_value = 28.0
			collision_radius = 0.85
			scale = Vector3(1.48, 1.48, 1.48)
			_set_fallback_tint(Color(0.55, 0.16, 0.78))  # Purple demonic brute
		EnemyTier.LAVA_BOSS:
			max_hp = 1400.0 * wave_scale
			move_speed = 2.2
			contact_damage = 28.0
			xp_value = 180.0
			collision_radius = 1.85
			scale = Vector3(2.8, 2.8, 2.8)
			_boss_aoe_timer = 4.0
			_set_fallback_tint(Color(0.22, 0.14, 0.12), Color(1.0, 0.32, 0.04))  # Fiery lava rock giant
			GameManager.boss_spawned.emit("COLOSSAL LAVA TITAN", max_hp)

	hp = max_hp


func _activate_tier_visual(p_tier: EnemyTier) -> void:
	for k in _loaded_tier_models.keys():
		_loaded_tier_models[k].visible = false

	var path: String = MODEL_PATHS[p_tier]
	if ResourceLoader.exists(path):
		if not _loaded_tier_models.has(p_tier):
			var packed: PackedScene = load(path)
			if packed != null:
				var inst: Node3D = packed.instantiate()
				add_child(inst)
				_loaded_tier_models[p_tier] = inst
		if _loaded_tier_models.has(p_tier):
			_loaded_tier_models[p_tier].visible = true
			if _visual_mesh != null:
				_visual_mesh.visible = false
			return

	if _visual_mesh != null:
		_visual_mesh.visible = true


func on_pool_despawn() -> void:
	is_active = false
	if _boss_ring != null:
		_boss_ring.visible = false


func step_visuals(delta: float, player_pos: Vector3) -> void:
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and _visual_mesh != null:
			_visual_mesh.set_instance_shader_parameter("flash_amount", 0.0)

	# Boss periodic AoE magma slam
	if tier == EnemyTier.LAVA_BOSS:
		_boss_aoe_timer -= delta
		if _boss_aoe_timer <= 1.1 and _boss_ring != null:
			_boss_ring.visible = true
		if _boss_aoe_timer <= 0.0:
			_boss_aoe_timer = 5.0
			if _boss_ring != null:
				_boss_ring.visible = false
			AudioManager.play_sfx("boss_roar", 0.05, -2.0)
			if global_position.distance_to(player_pos) <= 5.2 and GameManager.player_ref != null:
				GameManager.player_ref.take_damage(contact_damage * 1.4)


func take_damage(amount: float, knockback: Vector3, is_crit: bool, ws: WeaponSystem, prefix: String) -> void:
	if not is_active:
		return
	hp -= amount
	_flash_timer = 0.09
	if _visual_mesh != null and _visual_mesh.visible:
		_visual_mesh.set_instance_shader_parameter("flash_amount", 1.0)

	var kb_resist := 0.15 if tier == EnemyTier.LAVA_BOSS else (0.5 if tier == EnemyTier.DEMON_BRUTE else 1.0)
	knockback_vel += knockback * kb_resist

	if ws != null:
		ws.spawn_damage_popup(global_position + Vector3(0, 1.5 * scale.y, 0), int(round(amount)), is_crit, prefix)

	if tier == EnemyTier.LAVA_BOSS:
		GameManager.boss_hp_changed.emit(max(0.0, hp), max_hp)

	if hp <= 0.0:
		_die()
	else:
		AudioManager.play_sfx("enemy_hit", 0.15, -10.0)


func _die() -> void:
	is_active = false
	AudioManager.play_sfx("enemy_die", 0.12, -7.0)
	GameManager.register_kill(tier == EnemyTier.LAVA_BOSS)

	var gem := ObjectPooler.spawn("xp_gem")
	if gem != null and gem.has_method("setup"):
		gem.setup(global_position + Vector3(0, 0.35, 0), xp_value, tier != EnemyTier.ZOMBIE)

	ObjectPooler.despawn("enemy", self)


func _build_fallback_visual() -> void:
	_visual_mesh = MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.38
	cap.height = 1.25
	_visual_mesh.mesh = cap
	_visual_mesh.position = Vector3(0, 0.8, 0)

	var sh: Shader = load("res://shaders/enemy_hit_flash.gdshader")
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_visual_mesh.material_override = mat
	add_child(_visual_mesh)

	_boss_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.65
	torus.outer_radius = 1.9
	_boss_ring.mesh = torus
	_boss_ring.position = Vector3(0, 0.08, 0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.25, 0.05, 0.85)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.3, 0.05)
	rmat.emission_energy_multiplier = 3.0
	_boss_ring.material_override = rmat
	_boss_ring.visible = false
	add_child(_boss_ring)


func _set_fallback_tint(base_col: Color, glow_col: Color = Color.BLACK) -> void:
	if _visual_mesh != null:
		_visual_mesh.set_instance_shader_parameter("albedo_tint", base_col)
		_visual_mesh.set_instance_shader_parameter("glow_tint", glow_col)
		_visual_mesh.set_instance_shader_parameter("flash_amount", 0.0)
