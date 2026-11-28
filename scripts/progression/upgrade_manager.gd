extends Node
class_name UpgradeManager
## Roguelike upgrade pool offered whenever the player levels up (3 random cards).

const UPGRADES := [
	{
		"id": "blaster_rate",
		"title": "OVERCLOCK BLASTERS",
		"desc": "+22% Dual Blaster fire rate & +4 bullet damage",
		"accent": Color(1.0, 0.82, 0.15),
	},
	{
		"id": "blaster_multishot",
		"title": "SPLIT VOLLEY",
		"desc": "+1 extra projectile per Dual Blaster burst",
		"accent": Color(1.0, 0.45, 0.15),
	},
	{
		"id": "spin_expand",
		"title": "SOLAR CYCLONE",
		"desc": "+30% Golden Spin Attack radius & +12 slash damage",
		"accent": Color(1.0, 0.88, 0.25),
	},
	{
		"id": "orbital_strike",
		"title": "ORBITAL ION STORM",
		"desc": "+1 Cyan Orbital Laser beam & +25 strike damage",
		"accent": Color(0.15, 0.92, 1.0),
	},
	{
		"id": "magnet_speed",
		"title": "TURBO BOOTS & MAGNET",
		"desc": "+12% Move Speed & +35% XP Gem magnet radius",
		"accent": Color(0.25, 1.0, 0.48),
	},
	{
		"id": "armor_heal",
		"title": "NANO ARMOR REPAIR",
		"desc": "+25 Max HP and restore 40% Health immediately",
		"accent": Color(1.0, 0.25, 0.38),
	},
]


func _ready() -> void:
	GameManager.upgrade_manager_ref = self


func roll_choices(count: int = 3) -> Array:
	var pool := UPGRADES.duplicate()
	pool.shuffle()
	return pool.slice(0, min(count, pool.size()))


func apply_upgrade(upgrade_id: String) -> void:
	var player := GameManager.player_ref as PlayerController
	if player == null:
		return
	var ws := player.weapon_system as WeaponSystem

	match upgrade_id:
		"blaster_rate":
			ws.dual_blaster.fire_interval = max(0.06, ws.dual_blaster.fire_interval * 0.78)
			ws.dual_blaster.bullet_damage += 4.0
		"blaster_multishot":
			ws.dual_blaster.projectiles_per_shot += 1
		"spin_expand":
			ws.spin_attack.upgrade_radius(0.95, 12.0)
		"orbital_strike":
			ws.orbital_laser.beam_count += 1
			ws.orbital_laser.strike_damage += 25.0
			ws.orbital_laser.strike_interval = max(1.2, ws.orbital_laser.strike_interval * 0.88)
		"magnet_speed":
			player.move_speed *= 1.12
			player.pickup_magnet_radius *= 1.35
		"armor_heal":
			player.max_hp += 25.0
			player.heal(player.max_hp * 0.40)

	GameManager.resume_after_upgrade()
