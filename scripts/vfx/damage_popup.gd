extends Control
## Pooled dynamic floating arcade damage numbers ('30', '18', 'Double 31')
## popping and bouncing above hit enemies in vibrant cyan/red/yellow.

var _world_pos: Vector3 = Vector3.ZERO
var _velocity_y: float = 110.0
var _offset_y: float = 0.0
var _life: float = 0.0
var _max_life: float = 0.65

@onready var label: Label = $Label


func setup(world_pos: Vector3, amount: int, is_crit: bool, prefix: String = "") -> void:
	_world_pos = world_pos + Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.4, 0.4))
	_velocity_y = 140.0 if is_crit else 95.0
	_offset_y = 0.0
	_life = _max_life

	label.text = "%s%d" % [prefix, amount]
	if is_crit:
		label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.12))  # Vibrant Arcade Yellow
		label.add_theme_font_size_override("font_size", 34)
	elif prefix != "":
		label.add_theme_color_override("font_color", Color(0.12, 0.96, 1.0))  # Vibrant Cyan
		label.add_theme_font_size_override("font_size", 30)
	else:
		label.add_theme_color_override("font_color", Color(1.0, 0.34, 0.28))  # Punchy Red-Orange
		label.add_theme_font_size_override("font_size", 24)

	modulate.a = 1.0
	scale = Vector2(1.35, 1.35) if is_crit else Vector2(1.1, 1.1)


func _process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		ObjectPooler.despawn("damage_popup", self)
		return

	_velocity_y -= 360.0 * delta  # Bouncy gravity arc
	_offset_y += _velocity_y * delta
	scale = scale.lerp(Vector2.ONE, 10.0 * delta)
	modulate.a = clamp(_life / (_max_life * 0.45), 0.0, 1.0)

	var cam := GameManager.camera_ref
	if cam != null and not cam.is_position_behind(_world_pos):
		var screen_pos := cam.unproject_position(_world_pos)
		position = screen_pos + Vector2(-40.0, -_offset_y)
