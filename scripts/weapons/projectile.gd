extends Node3D
## Pooled lightweight tracer bullet using fast spatial-grid hit checks (zero rigidbody overhead).

var _direction: Vector3 = Vector3.FORWARD
var _speed: float = 30.0
var _damage: float = 18.0
var _is_crit: bool = false
var _lifetime: float = 0.0
var _ws: WeaponSystem = null

const HIT_RADIUS := 0.85
const MAX_LIFETIME := 1.4


func launch(origin: Vector3, dir: Vector3, speed: float, dmg: float, is_crit: bool, ws: WeaponSystem) -> void:
	global_position = origin
	_direction = dir.normalized()
	_speed = speed
	_damage = dmg
	_is_crit = is_crit
	_ws = ws
	_lifetime = MAX_LIFETIME
	look_at(origin + _direction, Vector3.UP)


func _physics_process(delta: float) -> void:
	global_position += _direction * _speed * delta
	_lifetime -= delta
	if _lifetime <= 0.0:
		ObjectPooler.despawn("projectile", self)
		return

	if _ws != null and _ws.crowd_manager != null:
		var hit_enemy: Node3D = _ws.crowd_manager.find_nearest_enemy(global_position, HIT_RADIUS)
		if hit_enemy != null and hit_enemy.has_method("take_damage"):
			var prefix := "Double " if _is_crit else ""
			hit_enemy.take_damage(_damage, _direction * 2.4, _is_crit, _ws, prefix)
			_ws.spawn_hit_vfx(global_position, Color(1.0, 0.9, 0.2) if _is_crit else Color(0.2, 0.95, 1.0))
			ObjectPooler.despawn("projectile", self)
