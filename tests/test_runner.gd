extends SceneTree

const SurvivorEscortManager := preload("res://scripts/quests/survivor_escort.gd")
const PPStickerSystem := preload("res://scripts/quests/pp_stickers.gd")
const PsychopathBossManager := preload("res://scripts/quests/psychopath_boss.gd")
const Clock72H := preload("res://scripts/systems/clock_72h.gd")
const ComboWeapons := preload("res://scripts/systems/combo_weapons.gd")
const WorkbenchStation := preload("res://scripts/systems/workbench_station.gd")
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
		"test_survivor_escort_rescue_flow",
		"test_pp_sticker_capture",
		"test_psychopath_boss_phases_and_timeout",
		"test_escorts_psychopaths_demo_instantiates",
		"test_72h_clock_day_night_aggression",
		"test_combo_weapon_crafting",
		"test_workbench_demo_scene_instantiates",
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

func test_72h_clock_day_night_aggression() -> bool:
	var clock := Clock72H.new()
	root.add_child(clock)
	clock.reset_clock()
	assert_true(not clock.is_night(), "06:00 Day 1 starts in DAY phase")
	var day_agg: Dictionary = clock.get_aggression_profile()
	assert_true(float(day_agg.get("speed_mult", 0.0)) == 1.0, "Day speed_mult is 1.0")

	# Advance 14 hours -> 20:00 (Night)
	clock.advance_hours(14.0)
	assert_true(clock.is_night(), "20:00 is NIGHT phase")
	var night_agg: Dictionary = clock.get_aggression_profile()
	assert_true(float(night_agg.get("speed_mult", 0.0)) > 1.4, "Night aggression increases zombie speed")
	assert_true(float(night_agg.get("damage_mult", 0.0)) > 1.2, "Night aggression increases zombie damage")

	# Advance remaining 58 hours -> 72h expired
	clock.advance_hours(58.0)
	assert_true(clock.expired and clock.get_hours_remaining() == 0.0, "Clock expires at 72.0 hours")
	clock.queue_free()
	return true

func test_combo_weapon_crafting() -> bool:
	var cw := ComboWeapons.new()
	assert_true(not cw.can_craft("spiked_bat"), "Cannot craft Spiked Bat without parts")
	cw.add_part("Baseball Bat", 1)
	cw.add_part("Nails", 1)
	assert_true(cw.can_craft("spiked_bat"), "Can craft Spiked Bat with Baseball Bat + Nails")
	var weapon: Dictionary = cw.craft_combo("spiked_bat")
	assert_true(str(weapon.get("name", "")) == "Spiked Bat", "Crafted weapon is Spiked Bat")
	assert_true(cw.get_part_count("Baseball Bat") == 0 and cw.get_part_count("Nails") == 0, "Ingredients consumed")

	var max_dur: int = int(weapon.get("max_durability", 0))
	assert_true(max_dur > 0, "Crafted weapon has positive durability")
	for _i: int in range(max_dur):
		cw.use_active_weapon()
	assert_true(cw.get_active_weapon().is_empty(), "Weapon breaks and is removed when durability hits 0")
	return true

func test_workbench_demo_scene_instantiates() -> bool:
	var packed := load("res://scenes/clock_workbench_demo.tscn") as PackedScene
	assert_true(packed != null, "clock_workbench_demo.tscn loads")
	var inst := packed.instantiate()
	root.add_child(inst)
	assert_true(inst.get_node_or_null("Clock72H") != null, "Clock72H present in demo")
	assert_true(inst.get_node_or_null("WorkbenchStation") != null, "WorkbenchStation present in demo")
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
