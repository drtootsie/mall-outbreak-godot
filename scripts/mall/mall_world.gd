class_name MallWorld
extends Node3D

## Multi-wing 3D Mall geometry and spatial query helpers (GL Compatibility safe).

const WING_ENTRANCE: String = "Entrance Plaza"
const WING_FOOD_COURT: String = "Food Court"
const WING_HARDWARE: String = "Hardware Store"

const MALL_MIN_X: float = -34.0
const MALL_MAX_X: float = 34.0
const MALL_MIN_Z: float = -18.0
const MALL_MAX_Z: float = 18.0

var _wing_bounds: Dictionary = {
	WING_ENTRANCE: Rect2(-14.0, -18.0, 28.0, 36.0),
	WING_FOOD_COURT: Rect2(-34.0, -14.0, 20.0, 28.0),
	WING_HARDWARE: Rect2(14.0, -14.0, 20.0, 28.0),
}

func _ready() -> void:
	_build_lighting()
	_build_wings()

func _build_lighting() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#111827")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#334155")
	env.ambient_light_energy = 0.75

	var world_env := WorldEnvironment.new()
	world_env.name = "MallEnvironment"
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.name = "Skylight"
	sun.rotation_degrees = Vector3(-55.0, 25.0, 0.0)
	sun.light_energy = 1.15
	add_child(sun)

func _build_wings() -> void:
	# Entrance Plaza (central hub)
	_create_floor_plate("EntranceFloor", Vector3(0.0, 0.0, 0.0), Vector2(28.0, 36.0), Color("#334155"))
	_create_landmark("PlazaFountain", Vector3(0.0, 0.6, 0.0), Vector3(4.5, 1.2, 4.5), Color("#38BDF8"))
	_create_landmark("PlazaPlanterNorth", Vector3(-6.0, 0.5, -10.0), Vector3(3.0, 1.0, 2.0), Color("#16A34A"))
	_create_landmark("PlazaPlanterSouth", Vector3(6.0, 0.5, 10.0), Vector3(3.0, 1.0, 2.0), Color("#16A34A"))

	# Food Court (west wing)
	_create_floor_plate("FoodCourtFloor", Vector3(-24.0, 0.0, 0.0), Vector2(20.0, 28.0), Color("#451A03"))
	_create_landmark("FoodCounter", Vector3(-31.0, 0.75, 0.0), Vector3(2.5, 1.5, 14.0), Color("#F59E0B"))
	_create_landmark("FoodTableA", Vector3(-21.0, 0.45, -6.0), Vector3(2.2, 0.9, 2.2), Color("#D97706"))
	_create_landmark("FoodTableB", Vector3(-21.0, 0.45, 6.0), Vector3(2.2, 0.9, 2.2), Color("#D97706"))

	# Hardware Store (east wing)
	_create_floor_plate("HardwareFloor", Vector3(24.0, 0.0, 0.0), Vector2(20.0, 28.0), Color("#1E293B"))
	_create_landmark("HardwareAisleA", Vector3(22.0, 1.1, -6.0), Vector3(8.0, 2.2, 1.6), Color("#EF4444"))
	_create_landmark("HardwareAisleB", Vector3(22.0, 1.1, 6.0), Vector3(8.0, 2.2, 1.6), Color("#EF4444"))
	_create_landmark("HardwareCounter", Vector3(31.5, 0.75, 0.0), Vector3(2.5, 1.5, 12.0), Color("#64748B"))

func _create_floor_plate(node_name: String, center: Vector3, size: Vector2, color: Color) -> void:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = node_name
	var box := BoxMesh.new()
	box.size = Vector3(size.x, 0.4, size.y)
	mesh_inst.mesh = box
	mesh_inst.position = center + Vector3(0.0, -0.2, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	mesh_inst.material_override = mat
	add_child(mesh_inst)

func _create_landmark(node_name: String, pos: Vector3, size: Vector3, color: Color) -> void:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.65
	mesh_inst.material_override = mat
	add_child(mesh_inst)

func get_wing_at(pos: Vector3) -> String:
	var p2 := Vector2(pos.x, pos.z)
	for wing_key: String in _wing_bounds.keys():
		var rect: Rect2 = _wing_bounds[wing_key] as Rect2
		if rect.has_point(p2):
			return wing_key
	return WING_ENTRANCE

func get_wing_bounds() -> Dictionary:
	return _wing_bounds.duplicate()

func get_spawn_points(wing_name: String) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	if wing_name == WING_FOOD_COURT:
		pts = [Vector3(-18.0, 0.0, -8.0), Vector3(-25.0, 0.0, 0.0), Vector3(-18.0, 0.0, 8.0), Vector3(-28.0, 0.0, -9.0)]
	elif wing_name == WING_HARDWARE:
		pts = [Vector3(18.0, 0.0, -8.0), Vector3(26.0, 0.0, 0.0), Vector3(18.0, 0.0, 8.0), Vector3(28.0, 0.0, 9.0)]
	else:
		pts = [Vector3(-8.0, 0.0, -12.0), Vector3(8.0, 0.0, -12.0), Vector3(-8.0, 0.0, 12.0), Vector3(8.0, 0.0, 12.0)]
	return pts

func clamp_to_mall(pos: Vector3) -> Vector3:
	return Vector3(
		clampf(pos.x, MALL_MIN_X + 1.0, MALL_MAX_X - 1.0),
		pos.y,
		clampf(pos.z, MALL_MIN_Z + 1.0, MALL_MAX_Z - 1.0)
	)
