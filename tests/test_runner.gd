extends SceneTree

const SurvivorEscortManager := preload("res://scripts/quests/survivor_escort.gd")
const PPStickerSystem := preload("res://scripts/quests/pp_stickers.gd")
const PsychopathBossManager := preload("res://scripts/quests/psychopath_boss.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	await process_frame
	for t: String in [
		"test_autoloads",
		"test_input_actions",
		"test_main_scene_instantiates",
		"test_survivor_escort_rescue_flow",
		"test_pp_sticker_capture",
		"test_psychopath_boss_phases_and_timeout",
		"test_escorts_psychopaths_demo_instantiates",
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

func test_survivor_escort_rescue_flow() -> bool:
	var gs := root.get_node("GameState")
	gs.start_new_run(11)
	var mgr := SurvivorEscortManager.new()
	root.add_child(mgr)
	mgr.safe_zone_pos = Vector3(0.0, 0.0, -10.0)
	mgr.spawn_survivor("bill", "Bill", Vector3(0.0, 0.0, 0.0), 500)
	assert_true(mgr.recruit_survivor("bill", Vector3(1.0, 0.0, 0.0)), "Survivor recruited within interact radius")
	assert_true(str(mgr.get_survivor("bill").get("state", "")) == "following", "Survivor enters following state")

	# Move player to safe zone and step escort
	for _i: int in range(30):
		mgr.step_escorts(0.2, mgr.safe_zone_pos)
	assert_true(str(mgr.get_survivor("bill").get("state", "")) == "rescued", "Survivor rescued at safe zone")
	assert_true(mgr.get_rescued_count() == 1 and gs.score >= 500, "Rescue awards PP score")
	mgr.queue_free()
	return true

func test_pp_sticker_capture() -> bool:
	var gs := root.get_node("GameState")
	gs.start_new_run(22)
	var sys := PPStickerSystem.new()
	root.add_child(sys)
	sys.add_sticker("st1", "Clock Tower", Vector3(2.0, 0.0, 0.0), 300)
	var cap: Dictionary = sys.try_capture_nearest(Vector3(0.0, 0.0, 0.0), 5.0)
	assert_true(str(cap.get("id", "")) == "st1", "PP sticker captured within range")
	assert_true(sys.try_capture_nearest(Vector3(0.0, 0.0, 0.0), 5.0).is_empty(), "Captured PP sticker cannot be recaptured")
	var prog: Dictionary = sys.get_progress()
	assert_true(int(prog.get("captured", 0)) == 1 and gs.score >= 300, "PP sticker capture updates progress and score")
	sys.queue_free()
	return true

func test_psychopath_boss_phases_and_timeout() -> bool:
	var gs := root.get_node("GameState")
	gs.start_new_run(33)
	var bmgr := PsychopathBossManager.new()
	root.add_child(bmgr)
	bmgr.register_boss("adam", "Adam the Clown", Vector3(0.0, 0.0, 5.0), 200.0, 60.0, 1500)
	bmgr.register_boss("cliff", "Cliff", Vector3(10.0, 0.0, 5.0), 200.0, 1.0, 1000)
	assert_true(bmgr.activate_boss("adam"), "Adam boss activates")
	assert_true(bmgr.activate_boss("cliff"), "Cliff boss activates")

	# Damage Adam below 50% -> Phase 2
	bmgr.damage_boss("adam", 110.0)
	assert_true(int(bmgr.get_boss("adam").get("phase", 1)) == 2, "Adam enters Phase 2 below 50% HP")
	# Defeat Adam
	assert_true(bmgr.damage_boss("adam", 100.0), "Adam defeated")
	assert_true(str(bmgr.get_boss("adam").get("state", "")) == "defeated" and gs.score >= 1500, "Defeating Adam awards PP")

	# Step 1.5s so Cliff's 1.0s timer expires
	bmgr.step_bosses(1.5, Vector3.ZERO)
	assert_true(str(bmgr.get_boss("cliff").get("state", "")) == "expired", "Cliff expires when timer runs out")
	bmgr.queue_free()
	return true

func test_escorts_psychopaths_demo_instantiates() -> bool:
	var packed := load("res://scenes/escorts_psychopaths_demo.tscn") as PackedScene
	assert_true(packed != null, "escorts_psychopaths_demo.tscn loads")
	var inst := packed.instantiate()
	root.add_child(inst)
	assert_true(inst.get_node_or_null("SurvivorEscortManager") != null, "SurvivorEscortManager present")
	assert_true(inst.get_node_or_null("PPStickerSystem") != null, "PPStickerSystem present")
	assert_true(inst.get_node_or_null("PsychopathBossManager") != null, "PsychopathBossManager present")
	inst.queue_free()
	return true
