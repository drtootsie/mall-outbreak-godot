extends Node3D

## PP (Prestige Point) Sticker collectible/photo-op system.

signal sticker_captured(sticker_id: String, label: String, pp_value: int)

var stickers: Array[Dictionary] = []
var _meshes: Dictionary = {}

func add_sticker(sticker_id: String, label: String, pos: Vector3, pp_value: int = 300) -> void:
	var st: Dictionary = {
		"id": sticker_id,
		"label": label,
		"pos": pos,
		"pp_value": pp_value,
		"captured": false,
	}
	stickers.append(st)
	if is_inside_tree():
		_create_marker(sticker_id, pos)

func _create_marker(sticker_id: String, pos: Vector3) -> void:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "PPSticker_%s" % sticker_id
	var box := BoxMesh.new()
	box.size = Vector3(0.7, 0.7, 0.15)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#EC4899")
	box.material = mat
	mesh_inst.mesh = box
	mesh_inst.position = pos + Vector3(0.0, 1.4, 0.0)
	add_child(mesh_inst)
	_meshes[sticker_id] = mesh_inst

func try_capture_nearest(player_pos: Vector3, max_dist: float = 5.0) -> Dictionary:
	var best_idx: int = -1
	var best_dist: float = max_dist
	for i: int in range(stickers.size()):
		var st: Dictionary = stickers[i]
		if bool(st.get("captured", false)):
			continue
		var pos: Vector3 = st["pos"] as Vector3
		var d: float = pos.distance_to(player_pos)
		if d <= best_dist:
			best_dist = d
			best_idx = i
	if best_idx < 0:
		return {}

	var chosen: Dictionary = stickers[best_idx]
	chosen["captured"] = true
	var sid: String = str(chosen.get("id", ""))
	var label: String = str(chosen.get("label", sid))
	var pp: int = int(chosen.get("pp_value", 300))
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null:
		gs.call("add_score", pp)
	if _meshes.has(sid):
		var m: MeshInstance3D = _meshes[sid] as MeshInstance3D
		if m != null:
			m.visible = false
	sticker_captured.emit(sid, label, pp)
	return chosen.duplicate(true)

func get_progress() -> Dictionary:
	var cap: int = 0
	var total_pp: int = 0
	for st: Dictionary in stickers:
		if bool(st.get("captured", false)):
			cap += 1
			total_pp += int(st.get("pp_value", 0))
	return {
		"captured": cap,
		"total": stickers.size(),
		"total_pp": total_pp,
	}
