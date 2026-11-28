extends Node3D
class_name WeaponBoneAttacher
## Securely attaches 3D weapon models (e.g., Kenney Blaster Kit .glb) onto a rigged
## character's Skeleton3D right & left hand bones using BoneAttachment3D — zero mesh distortion.
## Supports Quaternius, KayKit, and Mixamo bone naming conventions automatically.

@export var right_weapon_path: String = "res://assets/models/weapons/blasterA.glb"
@export var left_weapon_path: String = "res://assets/models/weapons/blasterA.glb"
@export var weapon_scale: Vector3 = Vector3(0.45, 0.45, 0.45)

const RIGHT_HAND_CANDIDATES := [
	"handslot.r", "Hand.R", "hand.R", "RightHand", "mixamorig:RightHand", "DEF-hand.R"
]
const LEFT_HAND_CANDIDATES := [
	"handslot.l", "Hand.L", "hand.L", "LeftHand", "mixamorig:LeftHand", "DEF-hand.L"
]

var right_muzzle: Marker3D
var left_muzzle: Marker3D


func attach_to_character(model_root: Node3D) -> void:
	var skeleton := _find_skeleton(model_root)
	if skeleton != null:
		right_muzzle = _mount_weapon_on_bone(skeleton, RIGHT_HAND_CANDIDATES, right_weapon_path, "RightBlaster")
		left_muzzle = _mount_weapon_on_bone(skeleton, LEFT_HAND_CANDIDATES, left_weapon_path, "LeftBlaster")
	else:
		# Fallback sockets on procedural hero rig when external .glb isn't imported yet
		right_muzzle = _mount_fallback_weapon(model_root, Vector3(0.48, 1.05, -0.35), "RightBlaster")
		left_muzzle = _mount_fallback_weapon(model_root, Vector3(-0.48, 1.05, -0.35), "LeftBlaster")


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null


func _mount_weapon_on_bone(skeleton: Skeleton3D, candidates: Array, asset_path: String, label: String) -> Marker3D:
	var bone_name := ""
	for cand in candidates:
		if skeleton.find_bone(cand) != -1:
			bone_name = cand
			break
	if bone_name == "":
		return _mount_fallback_weapon(skeleton.get_parent(), Vector3(0.45, 1.0, -0.3), label)

	var attach := BoneAttachment3D.new()
	attach.name = label + "_BoneAttach"
	attach.bone_name = bone_name
	skeleton.add_child(attach)

	var weapon_node := _load_or_build_blaster(asset_path)
	weapon_node.scale = weapon_scale
	attach.add_child(weapon_node)

	var muzzle := Marker3D.new()
	muzzle.name = label + "_Muzzle"
	muzzle.position = Vector3(0, 0.08, -0.55)
	weapon_node.add_child(muzzle)
	return muzzle


func _mount_fallback_weapon(parent_node: Node3D, local_pos: Vector3, label: String) -> Marker3D:
	var weapon_node := _load_or_build_blaster(right_weapon_path)
	weapon_node.name = label
	weapon_node.position = local_pos
	parent_node.add_child(weapon_node)

	var muzzle := Marker3D.new()
	muzzle.name = label + "_Muzzle"
	muzzle.position = Vector3(0, 0.04, -0.42)
	weapon_node.add_child(muzzle)
	return muzzle


func _load_or_build_blaster(asset_path: String) -> Node3D:
	if ResourceLoader.exists(asset_path):
		var packed: PackedScene = load(asset_path)
		if packed != null:
			return packed.instantiate()

	# Stylized fallback blaster mesh (sleek dark-steel + cyan energy barrel)
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.14, 0.16, 0.45)
	body.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.18, 0.24)
	mat.metallic = 0.7
	mat.roughness = 0.3
	body.material_override = mat
	root.add_child(body)

	var tip := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.045
	cyl.bottom_radius = 0.045
	cyl.height = 0.12
	tip.mesh = cyl
	tip.rotation_degrees.x = 90.0
	tip.position = Vector3(0, 0.02, -0.26)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.1, 0.9, 1.0)
	glow.emission_enabled = true
	glow.emission = Color(0.1, 0.9, 1.0)
	glow.emission_energy_multiplier = 2.5
	tip.material_override = glow
	root.add_child(tip)
	return root
