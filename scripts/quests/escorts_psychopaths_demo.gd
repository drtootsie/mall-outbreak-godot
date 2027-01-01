extends Node3D

## Playable Survivor Escorts, PP Stickers & Timed Psychopath Bosses demo scene.

const EscortScript := preload("res://scripts/quests/survivor_escort.gd")
const StickerScript := preload("res://scripts/quests/pp_stickers.gd")
const BossScript := preload("res://scripts/quests/psychopath_boss.gd")

@onready var escort_mgr: Node3D = EscortScript.new()
@onready var sticker_sys: Node3D = StickerScript.new()
@onready var boss_mgr: Node3D = BossScript.new()

var _player_mesh: MeshInstance3D = MeshInstance3D.new()
var _player_pos: Vector3 = Vector3(0.0, 0.0, 2.0)
var _hud_label: Label = Label.new()

func _ready() -> void:
	escort_mgr.name = "SurvivorEscortManager"
	add_child(escort_mgr)

	sticker_sys.name = "PPStickerSystem"
	add_child(sticker_sys)

	boss_mgr.name = "PsychopathBossManager"
	add_child(boss_mgr)

	_build_arena()
	_seed_quests()
	_build_hud()

	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null and not bool(gs.get("run_active")):
		gs.call("start_new_run", 303)

func _build_arena() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#111827")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#475569")
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 20.0, 0.0)
	add_child(sun)

	var floor_inst := MeshInstance3D.new()
	var floor_box := BoxMesh.new()
	floor_box.size = Vector3(32.0, 0.4, 32.0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color("#1E293B")
	floor_box.material = floor_mat
	floor_inst.mesh = floor_box
	floor_inst.position = Vector3(0.0, -0.2, 0.0)
	add_child(floor_inst)

	# Safe Zone Beacon
	var safe_inst := MeshInstance3D.new()
	var safe_cyl := CylinderMesh.new()
	safe_cyl.top_radius = 2.5
	safe_cyl.bottom_radius = 2.5
	safe_cyl.height = 0.2
	var safe_mat := StandardMaterial3D.new()
	safe_mat.albedo_color = Color("#22C55E")
	safe_cyl.material = safe_mat
	safe_inst.mesh = safe_cyl
	safe_inst.position = escort_mgr.safe_zone_pos + Vector3(0.0, 0.1, 0.0)
	add_child(safe_inst)

	# Player visual + Camera
	var cap := CapsuleMesh.new()
	cap.radius = 0.38
	cap.height = 1.7
	var p_mat := StandardMaterial3D.new()
	p_mat.albedo_color = Color("#38BDF8")
	cap.material = p_mat
	_player_mesh.mesh = cap
	_player_mesh.position = _player_pos + Vector3(0.0, 0.85, 0.0)
	add_child(_player_mesh)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 14.0, 14.0)
	cam.rotation_degrees = Vector3(-45.0, 0.0, 0.0)
	cam.current = true
	add_child(cam)

func _seed_quests() -> void:
	escort_mgr.spawn_survivor("greg", "Greg (Security)", Vector3(-6.0, 0.0, 4.0), 500)
	escort_mgr.spawn_survivor("sophie", "Sophie (Shopper)", Vector3(6.0, 0.0, 5.0), 600)

	sticker_sys.add_sticker("plaza_clock", "Plaza Clock", Vector3(-3.0, 0.0, -3.0), 300)
	sticker_sys.add_sticker("clown_sign", "Wonderland Sign", Vector3(4.0, 0.0, -2.0), 350)

	boss_mgr.register_boss("adam", "Adam the Clown", Vector3(0.0, 0.0, 9.0), 200.0, 90.0, 1500)
	boss_mgr.activate_boss("adam")

func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "HUD"
	add_child(canvas)

	var panel := PanelContainer.new()
	panel.position = Vector2(16.0, 16.0)
	canvas.add_child(panel)

	_hud_label.name = "QuestHUD"
	_hud_label.add_theme_font_size_override("font_size", 17)
	panel.add_child(_hud_label)
	_update_hud()

func _physics_process(delta: float) -> void:
	var input_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var speed: float = 11.0 if Input.is_action_pressed("action_turbo") else 7.5
	_player_pos += Vector3(input_vec.x, 0.0, input_vec.y) * speed * delta
	_player_pos.x = clampf(_player_pos.x, -14.5, 14.5)
	_player_pos.z = clampf(_player_pos.z, -14.5, 14.5)
	_player_mesh.position = _player_pos + Vector3(0.0, 0.85, 0.0)

	if Input.is_action_just_pressed("action_secondary"):
		escort_mgr.recruit_nearest(_player_pos)
	if Input.is_action_just_pressed("action_special"):
		sticker_sys.try_capture_nearest(_player_pos)
	if Input.is_action_just_pressed("action_primary"):
		var adam: Dictionary = boss_mgr.get_boss("adam")
		if not adam.is_empty() and (_player_pos.distance_to(adam["pos"] as Vector3) <= 4.5):
			boss_mgr.damage_boss("adam", 40.0)

	escort_mgr.step_escorts(delta, _player_pos)
	boss_mgr.step_bosses(delta, _player_pos)
	_update_hud()

func _update_hud() -> void:
	var prog: Dictionary = sticker_sys.get_progress()
	var adam: Dictionary = boss_mgr.get_boss("adam")
	var boss_txt: String = "None"
	if not adam.is_empty():
		boss_txt = "%s [%s] HP: %.0f/%.0f (%.0fs)" % [
			str(adam.get("name", "")),
			str(adam.get("state", "")),
			float(adam.get("hp", 0.0)),
			float(adam.get("max_hp", 0.0)),
			float(adam.get("time_remaining", 0.0)),
		]
	var gs: Node = get_node_or_null("/root/GameState")
	var current_score: int = int(gs.get("score")) if gs != null else 0
	_hud_label.text = "Score/PP: %d | Rescued: %d/%d | PP Stickers: %d/%d\nBoss: %s\n[E/B] Recruit | [Q/X] Photo PP | [Space/A] Attack" % [
		current_score,
		escort_mgr.get_rescued_count(),
		escort_mgr.survivors.size(),
		int(prog.get("captured", 0)),
		int(prog.get("total", 0)),
		boss_txt,
	]
