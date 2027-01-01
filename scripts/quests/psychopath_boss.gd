extends Node3D

## Timed Psychopath Boss encounter manager with Phase 1 / Phase 2 enrage mechanics.

signal boss_activated(boss_id: String, boss_name: String)
signal boss_phase_changed(boss_id: String, phase: int)
signal boss_defeated(boss_id: String, pp_reward: int)
signal boss_expired(boss_id: String)

var bosses: Array[Dictionary] = []
var _meshes: Dictionary = {}

func register_boss(boss_id: String, boss_name: String, pos: Vector3, max_hp: float = 200.0, time_limit: float = 120.0, pp_reward: int = 1500) -> void:
	var b: Dictionary = {
		"id": boss_id,
		"name": boss_name,
		"pos": pos,
		"hp": max_hp,
		"max_hp": max_hp,
		"time_remaining": time_limit,
		"phase": 1,
		"state": "pending",
		"pp_reward": pp_reward,
		"speed": 4.2,
		"attack_cooldown": 0.0,
	}
	bosses.append(b)
	if is_inside_tree():
		_create_boss_mesh(boss_id, pos)

func _create_boss_mesh(boss_id: String, pos: Vector3) -> void:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "Boss_%s" % boss_id
	var cap := CapsuleMesh.new()
	cap.radius = 0.55
	cap.height = 2.1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#EF4444")
	cap.material = mat
	mesh_inst.mesh = cap
	mesh_inst.position = pos + Vector3(0.0, 1.05, 0.0)
	mesh_inst.visible = false
	add_child(mesh_inst)
	_meshes[boss_id] = mesh_inst

func get_boss(boss_id: String) -> Dictionary:
	for b: Dictionary in bosses:
		if str(b.get("id", "")) == boss_id:
			return b
	return {}

func activate_boss(boss_id: String) -> bool:
	for b: Dictionary in bosses:
		if str(b.get("id", "")) == boss_id and str(b.get("state", "")) == "pending":
			b["state"] = "active"
			if _meshes.has(boss_id):
				var m: MeshInstance3D = _meshes[boss_id] as MeshInstance3D
				if m != null:
					m.visible = true
			boss_activated.emit(boss_id, str(b.get("name", boss_id)))
			return true
	return false

func step_bosses(delta: float, player_pos: Vector3) -> void:
	for b: Dictionary in bosses:
		if str(b.get("state", "")) != "active":
			continue
		var bid: String = str(b.get("id", ""))
		var rem: float = float(b.get("time_remaining", 0.0)) - delta
		b["time_remaining"] = maxf(0.0, rem)
		if rem <= 0.0:
			b["state"] = "expired"
			if _meshes.has(bid):
				var m_exp: MeshInstance3D = _meshes[bid] as MeshInstance3D
				if m_exp != null:
					m_exp.visible = false
			boss_expired.emit(bid)
			continue

		var pos: Vector3 = b["pos"] as Vector3
		var to_player: Vector3 = player_pos - pos
		to_player.y = 0.0
		var phase: int = int(b.get("phase", 1))
		var spd: float = float(b.get("speed", 4.2)) * (1.45 if phase >= 2 else 1.0)
		if to_player.length() > 1.5:
			pos += to_player.normalized() * spd * delta
			b["pos"] = pos
		if _meshes.has(bid):
			var m: MeshInstance3D = _meshes[bid] as MeshInstance3D
			if m != null:
				m.position = pos + Vector3(0.0, 1.05, 0.0)

func damage_boss(boss_id: String, amount: float) -> bool:
	for b: Dictionary in bosses:
		if str(b.get("id", "")) == boss_id and str(b.get("state", "")) == "active":
			var max_hp: float = float(b.get("max_hp", 200.0))
			var hp: float = maxf(0.0, float(b.get("hp", 0.0)) - amount)
			b["hp"] = hp
			if hp > 0.0 and hp <= max_hp * 0.5 and int(b.get("phase", 1)) == 1:
				b["phase"] = 2
				boss_phase_changed.emit(boss_id, 2)
			if hp <= 0.0:
				b["state"] = "defeated"
				var reward: int = int(b.get("pp_reward", 1500))
				var gs: Node = get_node_or_null("/root/GameState")
				if gs != null:
					gs.call("add_score", reward)
				if _meshes.has(boss_id):
					var m: MeshInstance3D = _meshes[boss_id] as MeshInstance3D
					if m != null:
						m.visible = false
				boss_defeated.emit(boss_id, reward)
				return true
			return false
	return false
