extends Node
class_name EnemySpawner

@export var enemy_scene: PackedScene
@export var xp_gem_scene: PackedScene
@export var max_active_mobs: int = 260
@export var spawn_ring_min: float = 12.0
@export var spawn_ring_max: float = 18.0

var crowd_manager: HordeCrowdManager = null
var _spawn_timer: float = 0.0
var _next_boss_time: float = 60.0
var _did_opening_wave: bool = false


func _ready() -> void:
	if enemy_scene != null:
		ObjectPooler.register_pool("enemy", enemy_scene, 140, get_tree().current_scene)
	if xp_gem_scene != null:
		ObjectPooler.register_pool("xp_gem", xp_gem_scene, 180, get_tree().current_scene)
	GameManager.run_started.connect(_on_run_started)


func _on_run_started() -> void:
	_did_opening_wave = false
	_next_boss_time = 60.0
	_spawn_timer = 0.1


func _process(delta: float) -> void:
	if not GameManager.is_running or GameManager.player_ref == null or crowd_manager == null:
		return

	# Immediate opening swarm so combat starts on second 1!
	if not _did_opening_wave:
		_did_opening_wave = true
		for i in range(18):
			_spawn_enemy(EnemyBase.EnemyTier.ZOMBIE)
		for i in range(2):
			_spawn_enemy(EnemyBase.EnemyTier.SKELETON)

	if GameManager.elapsed_time >= _next_boss_time:
		_next_boss_time += 75.0
		_spawn_enemy(EnemyBase.EnemyTier.LAVA_BOSS)

	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return

	var minutes := GameManager.elapsed_time / 60.0
	var spawn_interval: float = max(0.16, 0.58 * pow(0.75, minutes))
	var batch_size := int(clamp(4.0 + floor(minutes * 3.5), 4.0, 14.0))
	_spawn_timer = spawn_interval

	for i in range(batch_size):
		if crowd_manager.active_enemies.size() >= max_active_mobs:
			break
		_spawn_enemy(_roll_enemy_tier(minutes))


func _roll_enemy_tier(minutes: float) -> EnemyBase.EnemyTier:
	var roll := randf()
	if GameManager.elapsed_time >= 30.0 and roll < 0.12:
		return EnemyBase.EnemyTier.DEMON_BRUTE
	if GameManager.elapsed_time >= 12.0 and roll < 0.28:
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
	pos.x = clamp(pos.x, -42.0, 42.0)
	pos.z = clamp(pos.z, -42.0, 42.0)

	var wave_scale := 1.0 + (GameManager.elapsed_time / 60.0) * 0.45
	enemy.configure(tier, pos, wave_scale)
	crowd_manager.register_enemy(enemy)
