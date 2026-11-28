extends Node
class_name EnemySpawner
## Exponential wave-based horde director.
## Spawns swarms of Zombies, periodic Elite Skeletons & Purple Demonic Brutes,
## and a Colossal Lava/Rock Boss every 120 seconds.

@export var enemy_scene: PackedScene
@export var xp_gem_scene: PackedScene
@export var max_active_mobs: int = 260
@export var spawn_ring_min: float = 16.0
@export var spawn_ring_max: float = 22.0

var crowd_manager: HordeCrowdManager = null
var _spawn_timer: float = 0.0
var _next_boss_time: float = 120.0


func _ready() -> void:
	if enemy_scene != null:
		ObjectPooler.register_pool("enemy", enemy_scene, 120, get_tree().current_scene)
	if xp_gem_scene != null:
		ObjectPooler.register_pool("xp_gem", xp_gem_scene, 150, get_tree().current_scene)


func _process(delta: float) -> void:
	if not GameManager.is_running or GameManager.player_ref == null or crowd_manager == null:
		return

	# Check colossal boss timer (every 2 minutes)
	if GameManager.elapsed_time >= _next_boss_time:
		_next_boss_time += 120.0
		_spawn_enemy(EnemyBase.EnemyTier.LAVA_BOSS)

	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return

	# Exponential horde density over time
	var minutes := GameManager.elapsed_time / 60.0
	var spawn_interval: float = max(0.18, 1.15 * pow(0.76, minutes))
	var batch_size := int(clamp(2.0 + floor(minutes * 2.5), 2.0, 12.0))
	_spawn_timer = spawn_interval

	for i in range(batch_size):
		if crowd_manager.active_enemies.size() >= max_active_mobs:
			break
		var tier := _roll_enemy_tier(minutes)
		_spawn_enemy(tier)


func _roll_enemy_tier(minutes: float) -> EnemyBase.EnemyTier:
	var roll := randf()
	if minutes >= 1.5 and roll < 0.08:
		return EnemyBase.EnemyTier.DEMON_BRUTE
	if minutes >= 0.5 and roll < 0.22:
		return EnemyBase.EnemyTier.SKELETON
	return EnemyBase.EnemyTier.ZOMBIE


func _spawn_enemy(tier: EnemyBase.EnemyTier) -> void:
	var enemy := ObjectPooler.spawn("enemy") as EnemyBase
	if enemy == null:
		return
	var angle := randf() * TAU
	var dist := randf_range(spawn_ring_min, spawn_ring_max)
	var origin := GameManager.player_ref.global_position
	var pos := origin + Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
	pos.x = clamp(pos.x, -45.0, 45.0)
	pos.z = clamp(pos.z, -45.0, 45.0)

	var wave_scale := 1.0 + (GameManager.elapsed_time / 60.0) * 0.45
	enemy.configure(tier, pos, wave_scale)
	crowd_manager.register_enemy(enemy)
