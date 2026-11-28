extends Node
## Central game loop controller: run timer, XP progression, level-up pause,
## wave tracking, kill counter, and boss alert state.

signal xp_changed(current_xp: float, required_xp: float, level: int)
signal level_up_triggered(new_level: int)
signal health_changed(current_hp: float, max_hp: float)
signal kills_changed(total_kills: int)
signal boss_spawned(boss_name: String, max_hp: float)
signal boss_hp_changed(current_hp: float, max_hp: float)
signal boss_defeated()
signal game_over(survival_time: float, total_kills: int, level_reached: int)
signal run_started()

var is_running: bool = false
var elapsed_time: float = 0.0
var level: int = 1
var current_xp: float = 0.0
var required_xp: float = 15.0
var total_kills: int = 0
var current_wave: int = 1

var player_ref: Node3D = null
var camera_ref: Camera3D = null
var upgrade_manager_ref: Node = null


func start_run() -> void:
	is_running = true
	elapsed_time = 0.0
	level = 1
	current_xp = 0.0
	required_xp = 15.0
	total_kills = 0
	current_wave = 1
	get_tree().paused = false
	xp_changed.emit(current_xp, required_xp, level)
	kills_changed.emit(total_kills)
	run_started.emit()


func _process(delta: float) -> void:
	if not is_running or get_tree().paused:
		return
	elapsed_time += delta
	current_wave = int(elapsed_time / 30.0) + 1


func add_xp(amount: float) -> void:
	if not is_running:
		return
	current_xp += amount
	AudioManager.play_sfx("xp_pickup")
	if current_xp >= required_xp:
		current_xp -= required_xp
		level += 1
		required_xp = floor(15.0 * pow(1.28, level - 1))
		AudioManager.play_sfx("level_up")
		get_tree().paused = true
		level_up_triggered.emit(level)
	xp_changed.emit(current_xp, required_xp, level)


func resume_after_upgrade() -> void:
	get_tree().paused = false


func register_kill(is_boss: bool = false) -> void:
	total_kills += 1
	kills_changed.emit(total_kills)
	if is_boss:
		boss_defeated.emit()


func trigger_game_over() -> void:
	is_running = false
	get_tree().paused = true
	game_over.emit(elapsed_time, total_kills, level)


func format_time(sec: float) -> String:
	var mins := int(sec) / 60
	var secs := int(sec) % 60
	return "%02d:%02d" % [mins, secs]
