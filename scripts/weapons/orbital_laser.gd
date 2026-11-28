extends Node3D
## Heavy orbital attack: vertical cyan laser/lightning beams striking dense mob clusters.

@export var strike_interval: float = 3.2
@export var strike_damage: float = 65.0
@export var strike_radius: float = 3.0
@export var beam_count: int = 1

var _timer: float = 1.8
var _beam_shader: Shader


func _ready() -> void:
	_beam_shader = load("res://shaders/orbital_laser.gdshader")


func _process(delta: float) -> void:
	if not GameManager.is_running:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = strike_interval
		_trigger_orbital_strikes()


func _trigger_orbital_strikes() -> void:
	var ws := get_parent() as WeaponSystem
	if ws == null or ws.crowd_manager == null:
		return

	var targets: Array = ws.crowd_manager.pick_cluster_targets(global_position, 18.0, beam_count)
	if targets.is_empty():
		return

	AudioManager.play_sfx("orbital_laser", 0.08, -3.0)
	for pos in targets:
		_spawn_beam_visual(pos)
		var victims: Array = ws.crowd_manager.query_enemies_in_radius(pos, strike_radius)
		for enemy in victims:
			if enemy.has_method("take_damage"):
				var push: Vector2 = (enemy.global_position - pos).normalized() * 5.0
				enemy.take_damage(strike_damage, push, true, ws, "ZAP ")
		ws.spawn_hit_vfx(pos + Vector3(0, 0.5, 0), Color(0.1, 0.95, 1.0))


func _spawn_beam_visual(world_pos: Vector3) -> void:
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.65
	cyl.bottom_radius = 1.15
	cyl.height = 18.0
	beam.mesh = cyl
	beam.global_position = world_pos + Vector3(0, 9.0, 0)

	var mat := ShaderMaterial.new()
	mat.shader = _beam_shader
	beam.material_override = mat
	get_tree().current_scene.add_child(beam)

	var tw := get_tree().create_tween()
	tw.tween_property(beam, "scale", Vector3(1.4, 1.0, 1.4), 0.08)
	tw.tween_property(beam, "scale", Vector3(0.05, 1.0, 0.05), 0.28)
	tw.tween_callback(beam.queue_free)
