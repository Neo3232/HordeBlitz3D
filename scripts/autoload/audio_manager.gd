extends Node
## Pooled SFX & BGM manager.
## Automatically loads downloaded Kenney CC0 / OpenGameArt files from res://assets/audio/
## and gracefully stays silent (no crashes) if audio packs haven't been dropped in yet.

const SFX_PATHS := {
	"blaster": "res://assets/audio/sfx/laserSmall_000.ogg",
	"spin_slash": "res://assets/audio/sfx/impactSoft_medium_000.ogg",
	"orbital_laser": "res://assets/audio/sfx/explosionCrunch_000.ogg",
	"enemy_hit": "res://assets/audio/sfx/impactGeneric_light_001.ogg",
	"enemy_die": "res://assets/audio/sfx/impactPunch_heavy_000.ogg",
	"xp_pickup": "res://assets/audio/sfx/confirmation_001.ogg",
	"level_up": "res://assets/audio/sfx/maximize_006.ogg",
	"player_hit": "res://assets/audio/sfx/impactMining_004.ogg",
	"boss_roar": "res://assets/audio/sfx/lowFrequency_explosion_000.ogg",
}

const BGM_PATH := "res://assets/audio/music/battle_loop.ogg"
const MAX_SFX_PLAYERS := 16

var _sfx_streams: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0
var _bgm_player: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in SFX_PATHS.keys():
		var path: String = SFX_PATHS[key]
		if ResourceLoader.exists(path):
			_sfx_streams[key] = load(path)

	for i in range(MAX_SFX_PLAYERS):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_pool.append(p)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = "Master"
	_bgm_player.volume_db = -8.0
	add_child(_bgm_player)
	if ResourceLoader.exists(BGM_PATH):
		_bgm_player.stream = load(BGM_PATH)


func play_bgm() -> void:
	if _bgm_player.stream != null and not _bgm_player.playing:
		_bgm_player.play()


func stop_bgm() -> void:
	_bgm_player.stop()


func play_sfx(sfx_name: String, pitch_jitter: float = 0.08, volume_db: float = -4.0) -> void:
	if not _sfx_streams.has(sfx_name):
		return
	var player := _sfx_pool[_sfx_index]
	_sfx_index = (_sfx_index + 1) % MAX_SFX_PLAYERS
	player.stream = _sfx_streams[sfx_name]
	player.volume_db = volume_db
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.play()
