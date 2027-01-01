extends SceneTree

const Clock72H := preload("res://scripts/systems/clock_72h.gd")
const ComboWeapons := preload("res://scripts/systems/combo_weapons.gd")
const WorkbenchStation := preload("res://scripts/systems/workbench_station.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	await process_frame
	for t: String in [
		"test_autoloads",
		"test_input_actions",
		"test_main_scene_instantiates",
		"test_72h_clock_day_night_aggression",
		"test_combo_weapon_crafting",
		"test_workbench_demo_scene_instantiates",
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
