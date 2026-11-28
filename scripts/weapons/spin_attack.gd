extends Node3D
## Persistent circular melee "spin attack" with golden glowing energy trail.
## Sweeps around the player to damage and knock back close foes.

@export var radius: float = 3.2
@export var damage: float = 24.0
@export var knockback_force: float = 9.5
@export var spin_speed: float = 5.5
@export var hit_interval: float = 0.45

var _hit_timer: float = 0.0
var _ring_mesh: MeshInstance3D


func _ready() -> void:
	_build_golden_trail_mesh()
	_update_visual_scale()


func _process(delta: float) -> void:
	if not GameManager.is_running:
		return
	rotate_y(spin_speed * delta)

	_hit_timer -= delta
	if _hit_timer <= 0.0:
		_hit_timer = hit_interval
		_apply_spin_hits()


func upgrade_radius(extra: float, extra_damage: float) -> void:
	radius += extra
	damage += extra_damage
	_update_visual_scale()


func _apply_spin_hits() -> void:
	var ws := get_parent() as WeaponSystem
	if ws == null or ws.crowd_manager == null:
		return
	var hits: Array = ws.crowd_manager.query_enemies_in_radius(global_position, radius)
	if hits.is_empty():
		return

	AudioManager.play_sfx("spin_slash", 0.1, -6.0)
	for enemy in hits:
		if enemy.has_method("take_damage"):
			var push_dir: Vector3 = (enemy.global_position - global_position)
			push_dir.y = 0.0
			push_dir = push_dir.normalized() if push_dir.length_squared() > 0.001 else Vector3.RIGHT
			enemy.take_damage(damage, push_dir * knockback_force, false, ws, "")


func _update_visual_scale() -> void:
	if _ring_mesh != null:
		var s := radius / 3.0
		_ring_mesh.scale = Vector3(s, 1.0, s)


func _build_golden_trail_mesh() -> void:
	_ring_mesh = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(6.4, 6.4)
	_ring_mesh.mesh = plane
	_ring_mesh.position = Vector3(0, 0.45, 0)

	var shader: Shader = load("res://shaders/spin_slash.gdshader")
	var mat := ShaderMaterial.new()
	mat.shader = shader
	_ring_mesh.material_override = mat
	add_child(_ring_mesh)
