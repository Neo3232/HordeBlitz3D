extends Node3D
## Primary rapid-fire dual gun shooter.
## Alternates between left and right hand bone muzzles, spraying tracer bullets
## at the nearest enemy with multishot and fire-rate upgrades.

@export var fire_interval: float = 0.22
@export var bullet_damage: float = 18.0
@export var bullet_speed: float = 30.0
@export var projectiles_per_shot: int = 1
@export var crit_chance: float = 0.18

var _timer: float = 0.0
var _use_right: bool = true
var _right_muzzle: Marker3D = null
var _left_muzzle: Marker3D = null


func set_muzzles(r: Marker3D, l: Marker3D) -> void:
	_right_muzzle = r
	_left_muzzle = l


func _process(delta: float) -> void:
	if not GameManager.is_running:
		return
	_timer -= delta
	if _timer > 0.0:
		return

	var ws := get_parent() as WeaponSystem
	var target := ws.get_nearest_enemy()
	if target == null:
		return

	_timer = fire_interval
	_fire_volley(target, ws)


func _fire_volley(target: Node3D, ws: WeaponSystem) -> void:
	var muzzle := _right_muzzle if _use_right else _left_muzzle
	_use_right = not _use_right

	var origin := muzzle.global_position if (muzzle != null and is_instance_valid(muzzle)) else (global_position + Vector3(0, 1.0, 0))
	var base_dir := (target.global_position + Vector3(0, 0.9, 0) - origin)
	base_dir.y = 0.0
	if base_dir.length_squared() < 0.001:
		base_dir = Vector3.FORWARD
	base_dir = base_dir.normalized()

	var spread_step := deg_to_rad(10.0)
	var start_angle := -spread_step * float(projectiles_per_shot - 1) * 0.5

	for i in range(projectiles_per_shot):
		var angle := start_angle + spread_step * float(i)
		var dir := base_dir.rotated(Vector3.UP, angle)
		var proj := ObjectPooler.spawn("projectile")
		if proj != null and proj.has_method("launch"):
			var is_crit := randf() < crit_chance
			var dmg := bullet_damage * (1.75 if is_crit else 1.0)
			proj.launch(origin, dir, bullet_speed, dmg, is_crit, ws)

	AudioManager.play_sfx("blaster", 0.12, -8.0)
