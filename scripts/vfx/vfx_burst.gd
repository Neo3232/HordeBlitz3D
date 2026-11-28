extends Node3D
## Pooled lightweight impact burst & death dust VFX for mobile GPUs.

var _life: float = 0.0
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.25
	sph.radial_segments = 8
	sph.rings = 4
	_mesh.mesh = sph
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mesh.material_override = _mat
	add_child(_mesh)


func play_burst(pos: Vector3, color: Color) -> void:
	global_position = pos
	_life = 0.22
	scale = Vector3(0.4, 0.4, 0.4)
	_mat.albedo_color = color


func _process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		ObjectPooler.despawn("vfx_burst", self)
		return
	scale += Vector3.ONE * 5.2 * delta
	_mat.albedo_color.a = clamp(_life / 0.22, 0.0, 1.0)
