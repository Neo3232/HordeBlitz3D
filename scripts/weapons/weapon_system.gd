extends Node3D
class_name WeaponSystem
## Orchestrates the hero's 3 auto-firing roguelike weapons:
## 1) Rapid-fire Dual Blasters (auto-aims nearest enemy)
## 2) Persistent Golden Circular Spin Attack (360-deg knockback slash)
## 3) Heavy Cyan Orbital Laser/Lightning Beams (strikes dense clusters)

@export var projectile_scene: PackedScene
@export var damage_popup_scene: PackedScene
@export var vfx_burst_scene: PackedScene

var crowd_manager: Node = null
var _right_muzzle: Marker3D = null
var _left_muzzle: Marker3D = null

@onready var dual_blaster: Node3D = $DualBlaster
@onready var spin_attack: Node3D = $SpinAttack
@onready var orbital_laser: Node3D = $OrbitalLaser


func _ready() -> void:
	if projectile_scene != null:
		ObjectPooler.register_pool("projectile", projectile_scene, 96, get_tree().current_scene)
	if damage_popup_scene != null:
		ObjectPooler.register_pool("damage_popup", damage_popup_scene, 64, get_tree().current_scene)
	if vfx_burst_scene != null:
		ObjectPooler.register_pool("vfx_burst", vfx_burst_scene, 48, get_tree().current_scene)


func bind_muzzles(r_muzzle: Marker3D, l_muzzle: Marker3D) -> void:
	_right_muzzle = r_muzzle
	_left_muzzle = l_muzzle
	dual_blaster.set_muzzles(r_muzzle, l_muzzle)


func get_nearest_enemy() -> Node3D:
	if crowd_manager == null or not crowd_manager.has_method("find_nearest_enemy"):
		return null
	return crowd_manager.find_nearest_enemy(global_position, 24.0)


func spawn_damage_popup(world_pos: Vector3, amount: int, is_crit: bool = false, label_prefix: String = "") -> void:
	var popup := ObjectPooler.spawn("damage_popup")
	if popup != null and popup.has_method("setup"):
		popup.setup(world_pos, amount, is_crit, label_prefix)


func spawn_hit_vfx(world_pos: Vector3, color: Color) -> void:
	var burst := ObjectPooler.spawn("vfx_burst")
	if burst != null and burst.has_method("play_burst"):
		burst.play_burst(world_pos, color)
