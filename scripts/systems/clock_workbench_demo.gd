extends Node3D

## Playable 72-Hour Clock & Combo Weapons demo scene (GL Compatibility & gamepad-first).

const Clock72HScript := preload("res://scripts/systems/clock_72h.gd")
const WorkbenchScript := preload("res://scripts/systems/workbench_station.gd")

@onready var clock: Node = Clock72HScript.new()
@onready var workbench: Node3D = WorkbenchScript.new()

var _sun: DirectionalLight3D = DirectionalLight3D.new()
var _env: Environment = Environment.new()
var _hud_label: Label = Label.new()
var _player_pos: Vector3 = Vector3(0.0, 0.0, 1.5)

func _ready() -> void:
	clock.name = "Clock72H"
	clock.time_scale_hours_per_sec = 0.25
	add_child(clock)

	workbench.name = "WorkbenchStation"
	workbench.position = Vector3(0.0, 0.0, 0.0)
	add_child(workbench)

	# Seed starter parts so player can test crafting immediately
	workbench.combo_system.add_part("Baseball Bat", 1)
	workbench.combo_system.add_part("Nails", 1)
	workbench.combo_system.add_part("Flashlight", 1)
	workbench.combo_system.add_part("Gems", 1)

	_build_environment()
	_build_hud()

	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null and not bool(gs.get("run_active")):
		gs.call("start_new_run", 202)

func _build_environment() -> void:
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = _env
	add_child(we)

	_sun.name = "MallSun"
	_sun.rotation_degrees = Vector3(-45.0, 20.0, 0.0)
	add_child(_sun)

	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "RoomFloor"
	var box := BoxMesh.new()
	box.size = Vector3(16.0, 0.4, 16.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#1E293B")
	box.material = mat
	floor_mesh.mesh = box
	floor_mesh.position = Vector3(0.0, -0.2, 0.0)
	add_child(floor_mesh)

	var cam := Camera3D.new()
	cam.name = "DemoCamera"
	cam.position = Vector3(0.0, 6.0, 8.0)
	cam.rotation_degrees = Vector3(-35.0, 0.0, 0.0)
	cam.current = true
	add_child(cam)

func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "HUD"
	add_child(canvas)

	var panel := PanelContainer.new()
	panel.position = Vector2(16.0, 16.0)
	canvas.add_child(panel)

	_hud_label.name = "ClockComboHUD"
	_hud_label.add_theme_font_size_override("font_size", 18)
	panel.add_child(_hud_label)
	_update_visuals_and_hud()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("action_special"):
		workbench.cycle_recipe(1)
	elif event.is_action_pressed("action_secondary"):
		workbench.try_craft_at_bench(_player_pos)
	elif event.is_action_pressed("action_primary"):
		workbench.combo_system.use_active_weapon()

func _physics_process(delta: float) -> void:
	clock.step(delta)
	_update_visuals_and_hud()

func _update_visuals_and_hud() -> void:
	var is_night_now: bool = clock.is_night()
	if is_night_now:
		_env.background_color = Color("#090D16")
		_env.ambient_light_color = Color("#7F1D1D")
		_sun.light_energy = 0.35
	else:
		_env.background_color = Color("#1E293B")
		_env.ambient_light_color = Color("#94A3B8")
		_sun.light_energy = 1.15

	var agg: Dictionary = clock.get_aggression_profile()
	var rid: String = workbench.get_selected_recipe_id()
	var rec: Dictionary = workbench.combo_system.get_recipe(rid)
	var active: Dictionary = workbench.combo_system.get_active_weapon()
	var active_str: String = "None"
	if not active.is_empty():
		active_str = "%s (%d/%d)" % [str(active.get("name", "")), int(active.get("durability", 0)), int(active.get("max_durability", 0))]

	_hud_label.text = "%s | %s (Spd x%.2f)\n[Q/X] Recipe: %s | [E/B] Craft | [Space/A] Swing: %s" % [
		clock.get_formatted_time(),
		str(agg.get("phase", "DAY")),
		float(agg.get("speed_mult", 1.0)),
		str(rec.get("name", rid)),
		active_str,
	]
