extends Node3D
## Pooled glowing green/blue XP cube dropped by defeated mobs.
## Magnetically flies into the player when within pickup_magnet_radius.

var xp_amount: float = 5.0
var _magnetized: bool = false
var _mesh: MeshInstance3D


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.32, 0.32, 0.32)
	_mesh.mesh = box
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/xp_gem_glow.gdshader")
	_mesh.material_override = mat
	add_child(_mesh)


func setup(pos: Vector3, amount: float, is_elite_blue: bool = false) -> void:
	global_position = pos
	xp_amount = amount
	_magnetized = false
	if _mesh != null:
		var col := Color(0.15, 0.72, 1.0) if is_elite_blue else Color(0.18, 1.0, 0.38)
		_mesh.set_instance_shader_parameter("gem_color", col)


func _physics_process(delta: float) -> void:
	if GameManager.player_ref == null:
		return
	rotate_y(2.8 * delta)

	var ppos := GameManager.player_ref.global_position + Vector3(0, 0.7, 0)
	var dist := global_position.distance_to(ppos)
	var magnet_r: float = GameManager.player_ref.pickup_magnet_radius

	if dist <= magnet_r:
		_magnetized = true

	if _magnetized:
		global_position = global_position.move_toward(ppos, 18.0 * delta)
		if dist <= 0.65:
			GameManager.add_xp(xp_amount)
			ObjectPooler.despawn("xp_gem", self)
