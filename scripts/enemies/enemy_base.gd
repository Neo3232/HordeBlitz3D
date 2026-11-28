extends Node3D
class_name EnemyBase

enum EnemyTier { ZOMBIE, SKELETON, DEMON_BRUTE, LAVA_BOSS }

const MODEL_PATHS := {
	EnemyTier.ZOMBIE: "res://assets/models/enemies/zombie.glb",
	EnemyTier.SKELETON: "res://assets/models/enemies/skeleton_warrior.glb",
	EnemyTier.DEMON_BRUTE: "res://assets/models/enemies/demon_brute.glb",
	EnemyTier.LAVA_BOSS: "res://assets/models/enemies/lava_golem_boss.glb",
}

var tier: EnemyTier = EnemyTier.ZOMBIE
var max_hp: float = 36.0
var hp: float = 36.0
var move_speed: float = 4.0
var contact_damage: float = 7.0
var xp_value: float = 5.0
var collision_radius: float = 0.55
var knockback_vel: Vector3 = Vector3.ZERO
var is_active: bool = false

var _flash_timer: float = 0.0
var _boss_aoe_timer: float = 4.0
var _wobble_phase: float = 0.0
var _visual_root: Node3D
var _boss_ring: MeshInstance3D
var _tier_nodes: Dictionary = {}  # EnemyTier -> Node3D
var _flash_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	_visual_root = Node3D.new()
	add_child(_visual_root)
	_build_boss_ring()


func configure(p_tier: EnemyTier, spawn_pos: Vector3, wave_scale: float) -> void:
	tier = p_tier
	global_position = Vector3(spawn_pos.x, 0.0, spawn_pos.z)
	knockback_vel = Vector3.ZERO
	_flash_timer = 0.0
	_wobble_phase = randf() * TAU
	is_active = true
	_activate_tier_visual(tier)

	match tier:
		EnemyTier.ZOMBIE:
			max_hp = 28.0 * wave_scale
			move_speed = randf_range(3.8, 4.7)
			contact_damage = 5.0
			xp_value = 5.0
			collision_radius = 0.50
			scale = Vector3.ONE
		EnemyTier.SKELETON:
			max_hp = 85.0 * wave_scale
			move_speed = 4.3
			contact_damage = 11.0
			xp_value = 16.0
			collision_radius = 0.62
			scale = Vector3(1.18, 1.18, 1.18)
		EnemyTier.DEMON_BRUTE:
			max_hp = 165.0 * wave_scale
			move_speed = 3.4
			contact_damage = 16.0
			xp_value = 28.0
			collision_radius = 0.85
			scale = Vector3(1.42, 1.42, 1.42)
		EnemyTier.LAVA_BOSS:
			max_hp = 1200.0 * wave_scale
			move_speed = 2.4
			contact_damage = 24.0
			xp_value = 180.0
			collision_radius = 1.85
			scale = Vector3(2.45, 2.45, 2.45)
			_boss_aoe_timer = 3.8
			GameManager.boss_spawned.emit("COLOSSAL LAVA TITAN", max_hp)

	hp = max_hp


func _activate_tier_visual(p_tier: EnemyTier) -> void:
	for k in _tier_nodes.keys():
		_tier_nodes[k].visible = false

	if not _tier_nodes.has(p_tier):
		var node: Node3D = null
		var path: String = MODEL_PATHS[p_tier]
		if ResourceLoader.exists(path):
			var packed: PackedScene = load(path)
			if packed != null:
				node = packed.instantiate()
				var ap := _find_anim(node)
				if ap != null:
					for anim_name in ["Running_A", "Walking_A", "Walk", "Run", "Idle"]:
						if ap.has_animation(anim_name):
							ap.play(anim_name)
							break
		if node == null:
			node = _build_stylized_monster(p_tier)
		_visual_root.add_child(node)
		_tier_nodes[p_tier] = node

	_tier_nodes[p_tier].visible = true
	_flash_meshes.clear()
	_collect_meshes(_tier_nodes[p_tier])


func _build_stylized_monster(p_tier: EnemyTier) -> Node3D:
	var root := Node3D.new()
	match p_tier:
		EnemyTier.ZOMBIE:
			# Hunched olive-grey zombie with outstretched arms & glowing yellow-green eyes
			var skin := _mat(Color(0.42, 0.50, 0.34))
			var rags := _mat(Color(0.32, 0.25, 0.20))
			var eye := _emissive(Color(0.85, 1.0, 0.2), 2.4)
			root.add_child(_box(Vector3(0.56, 0.66, 0.36), rags, Vector3(0, 0.78, 0), Vector3(0.22, 0, 0)))
			root.add_child(_sphere(0.28, skin, Vector3(0, 1.32, -0.10)))
			root.add_child(_box(Vector3(0.08, 0.06, 0.06), eye, Vector3(-0.10, 1.35, -0.34)))
			root.add_child(_box(Vector3(0.08, 0.06, 0.06), eye, Vector3(0.10, 1.35, -0.34)))
			# Outstretched zombie arms
			root.add_child(_box(Vector3(0.16, 0.16, 0.62), skin, Vector3(-0.36, 1.02, -0.32)))
			root.add_child(_box(Vector3(0.16, 0.16, 0.62), skin, Vector3(0.36, 1.02, -0.32)))
			root.add_child(_box(Vector3(0.20, 0.48, 0.22), rags, Vector3(-0.15, 0.25, 0)))
			root.add_child(_box(Vector3(0.20, 0.48, 0.22), rags, Vector3(0.15, 0.25, 0)))

		EnemyTier.SKELETON:
			# Armed Skeleton Warrior with dark iron armor, sword, and GLOWING BLUE EYES
			var bone := _mat(Color(0.90, 0.89, 0.84))
			var armor := _mat(Color(0.24, 0.26, 0.32), 0.6, 0.35)
			var blue_eye := _emissive(Color(0.10, 0.82, 1.0), 4.0)
			root.add_child(_box(Vector3(0.58, 0.68, 0.34), armor, Vector3(0, 0.86, 0)))
			root.add_child(_sphere(0.30, bone, Vector3(0, 1.48, 0)))
			# Glowing blue eyes
			root.add_child(_box(Vector3(0.09, 0.07, 0.08), blue_eye, Vector3(-0.11, 1.50, -0.26)))
			root.add_child(_box(Vector3(0.09, 0.07, 0.08), blue_eye, Vector3(0.11, 1.50, -0.26)))
			# Horned helmet & shoulder armor
			root.add_child(_sphere(0.20, armor, Vector3(-0.42, 1.18, 0)))
			root.add_child(_sphere(0.20, armor, Vector3(0.42, 1.18, 0)))
			# Iron greatsword in right hand
			root.add_child(_box(Vector3(0.10, 0.12, 1.15), armor, Vector3(0.46, 0.92, -0.58)))
			root.add_child(_box(Vector3(0.16, 0.54, 0.18), bone, Vector3(-0.15, 0.28, 0)))
			root.add_child(_box(Vector3(0.16, 0.54, 0.18), bone, Vector3(0.15, 0.28, 0)))

		EnemyTier.DEMON_BRUTE:
			# Hulking Purple Demonic Brute with horns & glowing crimson/magenta eyes
			var purple := _mat(Color(0.58, 0.16, 0.82), 0.1, 0.5)
			var horn := _mat(Color(0.14, 0.10, 0.16))
			var eye := _emissive(Color(1.0, 0.2, 0.45), 3.5)
			root.add_child(_box(Vector3(0.92, 0.86, 0.62), purple, Vector3(0, 0.92, 0)))
			root.add_child(_sphere(0.34, purple, Vector3(0, 1.56, -0.10)))
			root.add_child(_box(Vector3(0.10, 0.07, 0.08), eye, Vector3(-0.12, 1.60, -0.40)))
			root.add_child(_box(Vector3(0.10, 0.07, 0.08), eye, Vector3(0.12, 1.60, -0.40)))
			# Curved horns
			root.add_child(_box(Vector3(0.12, 0.34, 0.12), horn, Vector3(-0.24, 1.90, -0.05), Vector3(0.2, 0, 0.45)))
			root.add_child(_box(Vector3(0.12, 0.34, 0.12), horn, Vector3(0.24, 1.90, -0.05), Vector3(0.2, 0, -0.45)))
			# Massive fists
			root.add_child(_sphere(0.26, purple, Vector3(-0.62, 0.78, -0.26)))
			root.add_child(_sphere(0.26, purple, Vector3(0.62, 0.78, -0.26)))
			root.add_child(_box(Vector3(0.28, 0.52, 0.30), purple, Vector3(-0.24, 0.26, 0)))
			root.add_child(_box(Vector3(0.28, 0.52, 0.30), purple, Vector3(0.24, 0.26, 0)))

		EnemyTier.LAVA_BOSS:
			# Colossal Fiery Lava/Rock Giant with glowing magma core & burning fists
			var rock := _mat(Color(0.18, 0.14, 0.13), 0.15, 0.85)
			var lava := _emissive(Color(1.0, 0.38, 0.04), 4.2)
			root.add_child(_box(Vector3(1.15, 1.05, 0.78), rock, Vector3(0, 1.05, 0)))
			root.add_child(_box(Vector3(0.55, 0.52, 0.82), lava, Vector3(0, 1.08, 0)))  # Glowing magma chest
			root.add_child(_box(Vector3(0.62, 0.56, 0.56), rock, Vector3(0, 1.84, -0.08)))
			root.add_child(_box(Vector3(0.14, 0.09, 0.10), lava, Vector3(-0.15, 1.90, -0.36)))
			root.add_child(_box(Vector3(0.14, 0.09, 0.10), lava, Vector3(0.15, 1.90, -0.36)))
			# Fiery magma boulders on shoulders & giant fists
			root.add_child(_sphere(0.36, lava, Vector3(-0.76, 1.52, 0)))
			root.add_child(_sphere(0.36, lava, Vector3(0.76, 1.52, 0)))
			root.add_child(_box(Vector3(0.42, 0.42, 0.42), lava, Vector3(-0.84, 0.72, -0.32)))
			root.add_child(_box(Vector3(0.42, 0.42, 0.42), lava, Vector3(0.84, 0.72, -0.32)))
			root.add_child(_box(Vector3(0.38, 0.58, 0.40), rock, Vector3(-0.32, 0.28, 0)))
			root.add_child(_box(Vector3(0.38, 0.58, 0.40), rock, Vector3(0.32, 0.28, 0)))
	return root


func on_pool_despawn() -> void:
	is_active = false
	if _boss_ring != null:
		_boss_ring.visible = false


func step_visuals(delta: float, player_pos: Vector3) -> void:
	# Lively running/shambling wobble so swarms feel alive!
	_wobble_phase += delta * (9.5 if tier == EnemyTier.ZOMBIE else 6.5)
	_visual_root.position.y = abs(sin(_wobble_phase)) * 0.12
	_visual_root.rotation.z = sin(_wobble_phase) * 0.09

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_set_hit_flash(false)

	if tier == EnemyTier.LAVA_BOSS:
		_boss_aoe_timer -= delta
		if _boss_aoe_timer <= 1.2 and _boss_ring != null:
			_boss_ring.visible = true
			var pulse := 1.0 + sin(_wobble_phase * 3.0) * 0.1
			_boss_ring.scale = Vector3(pulse, 1.0, pulse)
		if _boss_aoe_timer <= 0.0:
			_boss_aoe_timer = 4.6
			if _boss_ring != null:
				_boss_ring.visible = false
			AudioManager.play_sfx("boss_roar", 0.05, -2.0)
			if global_position.distance_to(player_pos) <= 5.4 and GameManager.player_ref != null:
				GameManager.player_ref.take_damage(contact_damage * 1.4)


func take_damage(amount: float, knockback: Vector3, is_crit: bool, ws: WeaponSystem, prefix: String) -> void:
	if not is_active:
		return
	hp -= amount
	_flash_timer = 0.08
	_set_hit_flash(true)

	var kb_resist := 0.15 if tier == EnemyTier.LAVA_BOSS else (0.5 if tier == EnemyTier.DEMON_BRUTE else 1.0)
	knockback_vel += knockback * kb_resist

	if ws != null:
		ws.spawn_damage_popup(global_position + Vector3(0, 1.55 * scale.y, 0), int(round(amount)), is_crit, prefix)

	if tier == EnemyTier.LAVA_BOSS:
		GameManager.boss_hp_changed.emit(max(0.0, hp), max_hp)

	if hp <= 0.0:
		_die()
	else:
		AudioManager.play_sfx("enemy_hit", 0.15, -10.0)


func _die() -> void:
	is_active = false
	_set_hit_flash(false)
	AudioManager.play_sfx("enemy_die", 0.12, -7.0)
	GameManager.register_kill(tier == EnemyTier.LAVA_BOSS)

	var gem := ObjectPooler.spawn("xp_gem")
	if gem != null and gem.has_method("setup"):
		gem.setup(global_position + Vector3(0, 0.35, 0), xp_value, tier != EnemyTier.ZOMBIE)

	ObjectPooler.despawn("enemy", self)


func _set_hit_flash(active: bool) -> void:
	var overlay: StandardMaterial3D = null
	if active:
		overlay = StandardMaterial3D.new()
		overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		overlay.albedo_color = Color(1, 1, 1, 0.78)
		overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for m in _flash_meshes:
		if is_instance_valid(m):
			m.material_overlay = overlay


func _collect_meshes(n: Node) -> void:
	if n is MeshInstance3D:
		_flash_meshes.append(n)
	for c in n.get_children():
		_collect_meshes(c)


func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var f := _find_anim(c)
		if f != null:
			return f
	return null


func _build_boss_ring() -> void:
	_boss_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.65
	torus.outer_radius = 1.95
	_boss_ring.mesh = torus
	_boss_ring.position = Vector3(0, 0.08, 0)
	_boss_ring.material_override = _emissive(Color(1.0, 0.28, 0.05), 3.6)
	_boss_ring.visible = false
	add_child(_boss_ring)


func _mat(col: Color, metal: float = 0.0, rough: float = 0.72) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	return m


func _emissive(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m


func _box(sz: Vector3, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	return mi


func _sphere(r: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 10
	s.rings = 6
	mi.mesh = s
	mi.material_override = mat
	mi.position = pos
	return mi
