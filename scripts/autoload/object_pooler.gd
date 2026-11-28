extends Node
## High-performance O(1) stack-based Object Pooler for mobile horde survival.
## Pools Enemies, Bullets, XP Gems, VFX Bursts, and Floating Damage Popups
## to eliminate runtime instantiate()/queue_free() GC stutters.

var _pools: Dictionary = {}       # pool_id: String -> Array[Node]
var _prefabs: Dictionary = {}     # pool_id: String -> PackedScene
var _containers: Dictionary = {}  # pool_id: String -> Node


func register_pool(pool_id: String, scene: PackedScene, prewarm_count: int = 32, parent: Node = null) -> void:
	if _pools.has(pool_id):
		return
	_prefabs[pool_id] = scene
	_pools[pool_id] = []

	var container := Node.new()
	container.name = "Pool_" + pool_id
	if parent != null:
		parent.add_child(container)
	else:
		add_child(container)
	_containers[pool_id] = container

	for i in range(prewarm_count):
		var obj := _create_instance(pool_id)
		_deactivate(obj)
		_pools[pool_id].append(obj)


func spawn(pool_id: String) -> Node:
	if not _pools.has(pool_id):
		push_error("ObjectPooler: Unknown pool_id '%s'" % pool_id)
		return null

	var stack: Array = _pools[pool_id]
	var obj: Node = stack.pop_back() if stack.size() > 0 else _create_instance(pool_id)
	_activate(obj)
	return obj


func despawn(pool_id: String, obj: Node) -> void:
	if obj == null or not is_instance_valid(obj):
		return
	if not _pools.has(pool_id):
		obj.queue_free()
		return
	_deactivate(obj)
	_pools[pool_id].append(obj)


func clear_all_pools() -> void:
	for container in _containers.values():
		if is_instance_valid(container):
			container.queue_free()
	_pools.clear()
	_prefabs.clear()
	_containers.clear()


func _create_instance(pool_id: String) -> Node:
	var scene: PackedScene = _prefabs[pool_id]
	var obj: Node = scene.instantiate()
	obj.set_meta("pool_id", pool_id)
	_containers[pool_id].add_child(obj)
	return obj


func _activate(obj: Node) -> void:
	if obj is Node3D:
		obj.visible = true
	elif obj is Control:
		obj.visible = true
	obj.set_process(true)
	obj.set_physics_process(true)
	if obj.has_method("on_pool_spawn"):
		obj.on_pool_spawn()


func _deactivate(obj: Node) -> void:
	if obj.has_method("on_pool_despawn"):
		obj.on_pool_despawn()
	if obj is Node3D:
		obj.visible = false
		obj.global_position = Vector3(0, -100, 0)
	elif obj is Control:
		obj.visible = false
	obj.set_process(false)
	obj.set_physics_process(false)
