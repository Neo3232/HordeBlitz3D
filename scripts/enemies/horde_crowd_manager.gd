extends Node
class_name HordeCrowdManager
## High-performance Spatial Hash Grid + Boids Crowd Avoidance for 300+ simultaneous mobs.
## Avoids O(N^2) neighbor loops and avoids Godot physics solver overhead so mobile stays 60 FPS.

const CELL_SIZE := 2.2
const SEPARATION_WEIGHT := 3.4
const PLAYER_CONTACT_RADIUS := 0.85

var active_enemies: Array[EnemyBase] = []
var _grid: Dictionary = {}  # Vector2i -> Array[EnemyBase]


func register_enemy(e: EnemyBase) -> void:
	active_enemies.append(e)


func _physics_process(delta: float) -> void:
	if not GameManager.is_running or GameManager.player_ref == null:
		return

	var player_pos := GameManager.player_ref.global_position
	_rebuild_spatial_grid()

	var i := active_enemies.size() - 1
	while i >= 0:
		var e := active_enemies[i]
		if not is_instance_valid(e) or not e.is_active:
			active_enemies.remove_at(i)
			i -= 1
			continue

		var pos := e.global_position
		var to_player := player_pos - pos
		to_player.y = 0.0
		var dist_sq := to_player.length_squared()
		var seek_dir := to_player.normalized() if dist_sq > 0.001 else Vector3.ZERO

		# Boids Separation via 3x3 spatial hash neighborhood
		var sep := _compute_separation(e, pos)
		var move_vec := (seek_dir * e.move_speed) + (sep * SEPARATION_WEIGHT) + e.knockback_vel
		move_vec.y = 0.0
		e.knockback_vel = e.knockback_vel.lerp(Vector3.ZERO, 10.0 * delta)

		e.global_position += move_vec * delta
		e.global_position.y = 0.0

		if seek_dir.length_squared() > 0.01:
			e.rotation.y = atan2(-seek_dir.x, -seek_dir.z)

		# Lightweight circle contact check against player
		var hit_dist := e.collision_radius + PLAYER_CONTACT_RADIUS
		if dist_sq <= hit_dist * hit_dist:
			GameManager.player_ref.take_damage(e.contact_damage)

		e.step_visuals(delta, player_pos)
		i -= 1


func _rebuild_spatial_grid() -> void:
	_grid.clear()
	for e in active_enemies:
		if not is_instance_valid(e) or not e.is_active:
			continue
		var key := _cell_key(e.global_position)
		if not _grid.has(key):
			_grid[key] = [e]
		else:
			_grid[key].append(e)


func _compute_separation(me: EnemyBase, my_pos: Vector3) -> Vector3:
	var key := _cell_key(my_pos)
	var push := Vector3.ZERO
	var count := 0

	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var nkey := Vector2i(key.x + dx, key.y + dz)
			if not _grid.has(nkey):
				continue
			for other in _grid[nkey]:
				if other == me:
					continue
				var diff: Vector3 = my_pos - other.global_position
				diff.y = 0.0
				var min_dist: float = me.collision_radius + other.collision_radius
				var dsq := diff.length_squared()
				if dsq > 0.0001 and dsq < min_dist * min_dist:
					var d := sqrt(dsq)
					push += (diff / d) * (min_dist - d)
					count += 1
					if count >= 6:  # Cap neighbor samples for mobile CPU budget
						return push
	return push


func find_nearest_enemy(origin: Vector3, max_range: float) -> EnemyBase:
	var best: EnemyBase = null
	var best_dsq := max_range * max_range
	for e in active_enemies:
		if not is_instance_valid(e) or not e.is_active:
			continue
		var dsq := origin.distance_squared_to(e.global_position)
		if dsq < best_dsq:
			best_dsq = dsq
			best = e
	return best


func query_enemies_in_radius(center: Vector3, radius: float) -> Array:
	var result := []
	var rsq := radius * radius
	var span := int(ceil(radius / CELL_SIZE))
	var ckey := _cell_key(center)
	for dx in range(-span, span + 1):
		for dz in range(-span, span + 1):
			var nkey := Vector2i(ckey.x + dx, ckey.y + dz)
			if not _grid.has(nkey):
				continue
			for e in _grid[nkey]:
				if is_instance_valid(e) and e.is_active and center.distance_squared_to(e.global_position) <= rsq:
					result.append(e)
	return result


func pick_cluster_targets(origin: Vector3, max_range: float, count: int) -> Array[Vector3]:
	var candidates: Array[Vector3] = []
	for e in active_enemies:
		if is_instance_valid(e) and e.is_active and origin.distance_to(e.global_position) <= max_range:
			candidates.append(e.global_position)
	candidates.shuffle()
	return candidates.slice(0, min(count, candidates.size()))


func _cell_key(pos: Vector3) -> Vector2i:
	return Vector2i(int(floor(pos.x / CELL_SIZE)), int(floor(pos.z / CELL_SIZE)))
