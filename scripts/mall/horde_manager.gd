class_name HordeManager
extends Node3D

## Spatial-hashed dense zombie crowd simulation with MultiMesh rendering.

signal zombie_killed(total_kills: int)

const CELL_SIZE: float = 2.5
const SEPARATION_RADIUS: float = 1.25
const AGGRO_RADIUS: float = 15.0
const SAME_WING_AGGRO_RADIUS: float = 22.0
const BASE_SPEED: float = 3.1

const MallWorldScript := preload("res://scripts/mall/mall_world.gd")

var zombies: Array[Dictionary] = []
var total_kills: int = 0
var mall_world: Node3D = null

var _multi_mesh: MultiMesh = MultiMesh.new()
var _multi_inst: MultiMeshInstance3D = MultiMeshInstance3D.new()
var _grid: Dictionary = {}

func _ready() -> void:
	_setup_multimesh()

func _setup_multimesh() -> void:
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.35
	capsule.height = 1.6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#4ADE80")
	mat.roughness = 0.7
	capsule.material = mat

	_multi_mesh.transform_format = MultiMesh.TRANSFORM_3D
	_multi_mesh.mesh = capsule
	_multi_mesh.instance_count = 0
	_multi_inst.name = "HordeMultiMesh"
	_multi_inst.multimesh = _multi_mesh
	add_child(_multi_inst)

func spawn_horde(count: int, world_ref: Node3D = null) -> void:
	mall_world = world_ref
	zombies.clear()
	total_kills = 0
	var wings: Array[String] = [MallWorldScript.WING_ENTRANCE, MallWorldScript.WING_FOOD_COURT, MallWorldScript.WING_HARDWARE]
	for i: int in range(count):
		var wing_name: String = wings[i % wings.size()]
		var pts: Array[Vector3] = [Vector3.ZERO]
		if mall_world != null:
			pts = mall_world.get_spawn_points(wing_name)
		var base_pt: Vector3 = pts[i % pts.size()]
		var offset := Vector3(randf_range(-4.0, 4.0), 0.0, randf_range(-4.0, 4.0))
		var pos: Vector3 = base_pt + offset
		if mall_world != null:
			pos = mall_world.clamp_to_mall(pos)
		var z: Dictionary = {
			"id": i,
			"pos": pos,
			"vel": Vector3.ZERO,
			"hp": 30.0,
			"max_hp": 30.0,
			"state": "wander",
			"wing": wing_name,
			"wander_angle": randf_range(0.0, TAU),
			"stagger_timer": 0.0,
		}
		zombies.append(z)
	_sync_multimesh()

func get_alive_count() -> int:
	var alive: int = 0
	for z: Dictionary in zombies:
		if str(z.get("state", "dead")) != "dead":
			alive += 1
	return alive

func _cell_key(pos: Vector3) -> Vector2i:
	return Vector2i(int(floorf(pos.x / CELL_SIZE)), int(floorf(pos.z / CELL_SIZE)))

func _rebuild_grid() -> void:
	_grid.clear()
	for i: int in range(zombies.size()):
		var z: Dictionary = zombies[i]
		if str(z.get("state", "dead")) == "dead":
			continue
		var key: Vector2i = _cell_key(z["pos"] as Vector3)
		if not _grid.has(key):
			var bucket: Array[int] = []
			_grid[key] = bucket
		var arr: Array[int] = _grid[key] as Array[int]
		arr.append(i)

func step_horde(delta: float, player_pos: Vector3, speed_mult: float = 1.0) -> void:
	_rebuild_grid()
	var player_wing: String = mall_world.get_wing_at(player_pos) if mall_world != null else MallWorldScript.WING_ENTRANCE

	for i: int in range(zombies.size()):
		var z: Dictionary = zombies[i]
		var state: String = str(z.get("state", "dead"))
		if state == "dead":
			continue

		var pos: Vector3 = z["pos"] as Vector3
		var stagger: float = float(z.get("stagger_timer", 0.0))
		if stagger > 0.0:
			z["stagger_timer"] = maxf(0.0, stagger - delta)
			z["state"] = "staggered"
			continue

		var z_wing: String = mall_world.get_wing_at(pos) if mall_world != null else str(z.get("wing", MallWorldScript.WING_ENTRANCE))
		z["wing"] = z_wing
		var effective_aggro: float = SAME_WING_AGGRO_RADIUS if z_wing == player_wing else AGGRO_RADIUS

		var to_player: Vector3 = player_pos - pos
		to_player.y = 0.0
		var dist: float = to_player.length()

		var desired_dir := Vector3.ZERO
		var move_speed: float = BASE_SPEED * speed_mult
		if dist <= effective_aggro and dist > 0.8:
			z["state"] = "chase"
			desired_dir = to_player.normalized()
		else:
			z["state"] = "wander"
			var angle: float = float(z.get("wander_angle", 0.0)) + randf_range(-0.4, 0.4) * delta
			z["wander_angle"] = angle
			desired_dir = Vector3(cos(angle), 0.0, sin(angle))
			move_speed *= 0.45

		var sep := Vector3.ZERO
		var cell: Vector2i = _cell_key(pos)
		for dx: int in range(-1, 2):
			for dz: int in range(-1, 2):
				var n_key := Vector2i(cell.x + dx, cell.y + dz)
				if not _grid.has(n_key):
					continue
				var neighbors: Array[int] = _grid[n_key] as Array[int]
				for j: int in neighbors:
					if j == i:
						continue
					var other_pos: Vector3 = zombies[j]["pos"] as Vector3
					var diff: Vector3 = pos - other_pos
					diff.y = 0.0
					var d: float = diff.length()
					if d > 0.001 and d < SEPARATION_RADIUS:
						sep += diff.normalized() * ((SEPARATION_RADIUS - d) / SEPARATION_RADIUS) * 2.4
					elif d <= 0.001:
						sep += Vector3(1.0, 0.0, 0.0) * 1.5

		var final_vel: Vector3 = desired_dir * move_speed + sep
		var new_pos: Vector3 = pos + final_vel * delta
		if mall_world != null:
			new_pos = mall_world.clamp_to_mall(new_pos)
		z["pos"] = new_pos
		z["vel"] = final_vel

	_sync_multimesh()

func apply_melee_hit(origin: Vector3, forward: Vector3, radius: float, damage: float) -> int:
	var hits: int = 0
	var fwd: Vector3 = Vector3(forward.x, 0.0, forward.z).normalized()
	if fwd.length_squared() < 0.01:
		fwd = Vector3.FORWARD

	for z: Dictionary in zombies:
		if str(z.get("state", "dead")) == "dead":
			continue
		var pos: Vector3 = z["pos"] as Vector3
		var to_z: Vector3 = pos - origin
		to_z.y = 0.0
		var d: float = to_z.length()
		if d <= radius:
			if d > 0.25 and fwd.dot(to_z.normalized()) < -0.25:
				continue
			var hp: float = float(z.get("hp", 0.0)) - damage
			z["hp"] = hp
			hits += 1
			if hp <= 0.0:
				z["state"] = "dead"
				total_kills += 1
				var gs: Node = get_node_or_null("/root/GameState")
				if gs != null:
					gs.call("add_score", 100)
				zombie_killed.emit(total_kills)
			else:
				z["state"] = "staggered"
				z["stagger_timer"] = 0.35
				var push: Vector3 = to_z.normalized() * 1.2 if d > 0.01 else fwd * 1.2
				var pushed: Vector3 = pos + push
				if mall_world != null:
					pushed = mall_world.clamp_to_mall(pushed)
				z["pos"] = pushed
	_sync_multimesh()
	return hits

func _sync_multimesh() -> void:
	if not is_inside_tree():
		return
	var alive: int = get_alive_count()
	_multi_mesh.instance_count = alive
	var idx: int = 0
	for z: Dictionary in zombies:
		if str(z.get("state", "dead")) == "dead":
			continue
		var pos: Vector3 = z["pos"] as Vector3
		var xform := Transform3D(Basis(), pos + Vector3(0.0, 0.8, 0.0))
		_multi_mesh.set_instance_transform(idx, xform)
		idx += 1
