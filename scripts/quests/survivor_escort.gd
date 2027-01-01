extends Node3D

## AI Survivor rescue quests: recruit stranded survivors and escort them to the Safe Zone.

signal survivor_recruited(survivor_id: String, display_name: String)
signal survivor_rescued(survivor_id: String, pp_reward: int)
signal survivor_died(survivor_id: String)

const INTERACT_RADIUS: float = 3.5
const SAFE_ZONE_RADIUS: float = 3.5
const FOLLOW_DISTANCE: float = 2.2
const FOLLOW_SPEED: float = 6.0

var safe_zone_pos: Vector3 = Vector3(0.0, 0.0, -12.0)
var survivors: Array[Dictionary] = []
var _meshes: Dictionary = {}

func spawn_survivor(survivor_id: String, display_name: String, pos: Vector3, pp_reward: int = 500) -> void:
	var s: Dictionary = {
		"id": survivor_id,
		"name": display_name,
		"pos": pos,
		"hp": 100.0,
		"max_hp": 100.0,
		"state": "stranded",
		"pp_reward": pp_reward,
	}
	survivors.append(s)
	if is_inside_tree():
		_create_mesh(survivor_id, pos)

func _create_mesh(survivor_id: String, pos: Vector3) -> void:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "Survivor_%s" % survivor_id
	var cap := CapsuleMesh.new()
	cap.radius = 0.34
	cap.height = 1.65
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#FACC15")
	cap.material = mat
	mesh_inst.mesh = cap
	mesh_inst.position = pos + Vector3(0.0, 0.825, 0.0)
	add_child(mesh_inst)
	_meshes[survivor_id] = mesh_inst

func get_survivor(survivor_id: String) -> Dictionary:
	for s: Dictionary in survivors:
		if str(s.get("id", "")) == survivor_id:
			return s
	return {}

func recruit_nearest(player_pos: Vector3) -> String:
	var best_id: String = ""
	var best_dist: float = INTERACT_RADIUS
	for s: Dictionary in survivors:
		if str(s.get("state", "")) != "stranded":
			continue
		var pos: Vector3 = s["pos"] as Vector3
		var d: float = pos.distance_to(player_pos)
		if d <= best_dist:
			best_dist = d
			best_id = str(s.get("id", ""))
	if best_id != "":
		recruit_survivor(best_id, player_pos)
	return best_id

func recruit_survivor(survivor_id: String, player_pos: Vector3) -> bool:
	for s: Dictionary in survivors:
		if str(s.get("id", "")) == survivor_id and str(s.get("state", "")) == "stranded":
			var pos: Vector3 = s["pos"] as Vector3
			if pos.distance_to(player_pos) <= INTERACT_RADIUS:
				s["state"] = "following"
				survivor_recruited.emit(survivor_id, str(s.get("name", survivor_id)))
				return true
	return false

func step_escorts(delta: float, player_pos: Vector3) -> void:
	var follower_idx: int = 0
	for s: Dictionary in survivors:
		var state: String = str(s.get("state", ""))
		if state != "following":
			continue
		var pos: Vector3 = s["pos"] as Vector3
		var trail_offset := Vector3(float((follower_idx % 2) * 2 - 1) * 1.1, 0.0, 1.5 + float(follower_idx) * 0.8)
		var target: Vector3 = player_pos + trail_offset
		var to_target: Vector3 = target - pos
		to_target.y = 0.0
		if to_target.length() > FOLLOW_DISTANCE * 0.5:
			pos += to_target.normalized() * minf(FOLLOW_SPEED * delta, to_target.length())
			s["pos"] = pos

		var sid: String = str(s.get("id", ""))
		if _meshes.has(sid):
			var m: MeshInstance3D = _meshes[sid] as MeshInstance3D
			if m != null:
				m.position = pos + Vector3(0.0, 0.825, 0.0)

		if pos.distance_to(safe_zone_pos) <= SAFE_ZONE_RADIUS:
			s["state"] = "rescued"
			var reward: int = int(s.get("pp_reward", 500))
			var gs: Node = get_node_or_null("/root/GameState")
			if gs != null:
				gs.call("add_score", reward)
			if _meshes.has(sid):
				var m_done: MeshInstance3D = _meshes[sid] as MeshInstance3D
				if m_done != null:
					m_done.visible = false
			survivor_rescued.emit(sid, reward)
		follower_idx += 1

func damage_survivor(survivor_id: String, amount: float) -> void:
	for s: Dictionary in survivors:
		if str(s.get("id", "")) == survivor_id:
			var st: String = str(s.get("state", ""))
			if st == "dead" or st == "rescued":
				return
			var hp: float = float(s.get("hp", 0.0)) - amount
			s["hp"] = maxf(0.0, hp)
			if hp <= 0.0:
				s["state"] = "dead"
				survivor_died.emit(survivor_id)
			return

func get_rescued_count() -> int:
	var c: int = 0
	for s: Dictionary in survivors:
		if str(s.get("state", "")) == "rescued":
			c += 1
	return c
