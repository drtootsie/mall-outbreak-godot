extends Node3D

## 3D Maintenance Room Workbench for gamepad-first combo weapon crafting.

signal recipe_cycled(recipe_id: String)
signal combo_crafted(weapon: Dictionary)

const ComboWeaponsScript := preload("res://scripts/systems/combo_weapons.gd")

var combo_system: RefCounted = ComboWeaponsScript.new()
var selected_recipe_index: int = 0
var interact_radius: float = 3.5

func _ready() -> void:
	_build_visual()

func _build_visual() -> void:
	var bench := MeshInstance3D.new()
	bench.name = "WorkbenchMesh"
	var box := BoxMesh.new()
	box.size = Vector3(2.4, 1.0, 1.2)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#B45309")
	mat.roughness = 0.6
	box.material = mat
	bench.mesh = box
	bench.position = Vector3(0.0, 0.5, 0.0)
	add_child(bench)

func get_selected_recipe_id() -> String:
	var ids: Array[String] = combo_system.get_recipe_ids()
	if ids.is_empty():
		return ""
	return ids[selected_recipe_index % ids.size()]

func cycle_recipe(step_dir: int = 1) -> String:
	var ids: Array[String] = combo_system.get_recipe_ids()
	if ids.is_empty():
		return ""
	selected_recipe_index = (selected_recipe_index + step_dir + ids.size()) % ids.size()
	var rid: String = get_selected_recipe_id()
	recipe_cycled.emit(rid)
	return rid

func try_craft_at_bench(player_pos: Vector3) -> Dictionary:
	if player_pos.distance_to(global_position) > interact_radius:
		return {}
	var rid: String = get_selected_recipe_id()
	var weapon: Dictionary = combo_system.craft_combo(rid)
	if not weapon.is_empty():
		var gs: Node = get_node_or_null("/root/GameState")
		if gs != null:
			gs.call("add_score", int(weapon.get("pp_bonus", 100)))
		var am: Node = get_node_or_null("/root/AudioManager")
		if am != null:
			am.call("play_confirm")
		combo_crafted.emit(weapon)
	return weapon
