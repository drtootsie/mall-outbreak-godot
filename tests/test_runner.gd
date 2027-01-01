extends SceneTree

const MallWorld := preload("res://scripts/mall/mall_world.gd")
const HordeManager := preload("res://scripts/mall/horde_manager.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	await process_frame
	for t: String in [
		"test_autoloads",
		"test_input_actions",
		"test_main_scene_instantiates",
		"test_mall_wings_and_bounds",
		"test_horde_spawning_and_separation",
		"test_horde_combat_and_score",
		"test_mall_sandbox_scene_instantiates",
	]:
		if call(t) != true:
			failed += 1
			push_error("FAIL %s" % t)
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func assert_true(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s" % label)

func test_autoloads() -> bool:
	var gs := root.get_node_or_null("GameState")
	var am := root.get_node_or_null("AudioManager")
	assert_true(gs != null, "GameState autoload present")
	assert_true(am != null, "AudioManager autoload present")
	gs.start_new_run(42)
	assert_true(gs.run_active and gs.run_seed == 42, "GameState start_new_run works")
	return true

func test_input_actions() -> bool:
	for action: String in ["move_left", "move_right", "move_up", "move_down", "action_primary", "action_secondary", "action_special", "action_turbo", "pause"]:
		assert_true(InputMap.has_action(action), "InputMap has %s" % action)
	return true

func test_main_scene_instantiates() -> bool:
	var packed := load("res://scenes/main.tscn") as PackedScene
	assert_true(packed != null, "main.tscn loads")
	var inst := packed.instantiate()
	root.add_child(inst)
	assert_true(inst != null, "main.tscn instantiates")
	inst.queue_free()
	return true

func test_mall_wings_and_bounds() -> bool:
	var mall := MallWorld.new()
	root.add_child(mall)
	assert_true(mall.get_wing_at(Vector3(0.0, 0.0, 0.0)) == MallWorld.WING_ENTRANCE, "Origin is Entrance Plaza")
	assert_true(mall.get_wing_at(Vector3(-24.0, 0.0, 0.0)) == MallWorld.WING_FOOD_COURT, "West wing is Food Court")
	assert_true(mall.get_wing_at(Vector3(24.0, 0.0, 0.0)) == MallWorld.WING_HARDWARE, "East wing is Hardware Store")
	assert_true(mall.get_spawn_points(MallWorld.WING_FOOD_COURT).size() >= 3, "Food Court has spawn points")
	var clamped: Vector3 = mall.clamp_to_mall(Vector3(999.0, 0.0, -999.0))
	assert_true(clamped.x < MallWorld.MALL_MAX_X and clamped.z > MallWorld.MALL_MIN_Z, "clamp_to_mall keeps coords in bounds")
	mall.queue_free()
	return true

func test_horde_spawning_and_separation() -> bool:
	var mall := MallWorld.new()
	var horde := HordeManager.new()
	root.add_child(mall)
	root.add_child(horde)
	seed(777)
	horde.spawn_horde(60, mall)
	assert_true(horde.get_alive_count() == 60, "Horde spawns 60 zombies")
	for _step: int in range(15):
		horde.step_horde(0.1, Vector3.ZERO)
	var min_dist: float = 999.0
	for i: int in range(horde.zombies.size()):
		var pi: Vector3 = horde.zombies[i]["pos"] as Vector3
		for j: int in range(i + 1, horde.zombies.size()):
			var pj: Vector3 = horde.zombies[j]["pos"] as Vector3
			var d: float = Vector2(pi.x - pj.x, pi.z - pj.z).length()
			if d < min_dist:
				min_dist = d
	assert_true(min_dist > 0.2, "Horde separation prevents exact stacking (min_dist=%.2f)" % min_dist)
	horde.queue_free()
	mall.queue_free()
	return true

func test_horde_combat_and_score() -> bool:
	var gs := root.get_node("GameState")
	gs.start_new_run(99)
	var horde := HordeManager.new()
	root.add_child(horde)
	horde.spawn_horde(5, null)
	# Place first zombie directly in front of origin
	horde.zombies[0]["pos"] = Vector3(0.0, 0.0, -1.5)
	var hits: int = horde.apply_melee_hit(Vector3.ZERO, Vector3.FORWARD, 3.0, 50.0)
	assert_true(hits >= 1, "Melee hit connects with zombie in front")
	assert_true(horde.total_kills >= 1, "Lethal melee hit kills zombie")
	assert_true(gs.score >= 100, "Killing zombie awards score")
	horde.queue_free()
	return true

func test_mall_sandbox_scene_instantiates() -> bool:
	var packed := load("res://scenes/mall_sandbox.tscn") as PackedScene
	assert_true(packed != null, "mall_sandbox.tscn loads")
	var inst := packed.instantiate()
	root.add_child(inst)
	assert_true(inst.get_node_or_null("MallWorld") != null, "MallWorld present in sandbox")
	assert_true(inst.get_node_or_null("HordeManager") != null, "HordeManager present in sandbox")
	assert_true(inst.get_node_or_null("MallPlayer") != null, "MallPlayer present in sandbox")
	inst.queue_free()
	return true
