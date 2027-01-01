extends RefCounted

## Combo weapon recipe registry, part inventory, and durability/crafting logic.

signal weapon_crafted(weapon: Dictionary)
signal weapon_broken(weapon_name: String)

var parts_inventory: Dictionary = {}
var crafted_weapons: Array[Dictionary] = []
var active_weapon_index: int = -1

var _recipes: Dictionary = {
	"spiked_bat": {
		"id": "spiked_bat",
		"name": "Spiked Bat",
		"ingredients": ["Baseball Bat", "Nails"],
		"damage": 45.0,
		"max_durability": 30,
		"range": 2.6,
		"element": "bleed",
		"pp_bonus": 250,
	},
	"paddlesaw": {
		"id": "paddlesaw",
		"name": "Paddlesaw",
		"ingredients": ["Paddle", "Chainsaw"],
		"damage": 65.0,
		"max_durability": 35,
		"range": 3.4,
		"element": "slash",
		"pp_bonus": 400,
	},
	"laser_sword": {
		"id": "laser_sword",
		"name": "Laser Sword",
		"ingredients": ["Flashlight", "Gems"],
		"damage": 80.0,
		"max_durability": 40,
		"range": 2.8,
		"element": "energy",
		"pp_bonus": 500,
	},
	"boomstick": {
		"id": "boomstick",
		"name": "Boomstick",
		"ingredients": ["Propane Tank", "Machete"],
		"damage": 95.0,
		"max_durability": 18,
		"range": 4.0,
		"element": "explosive",
		"pp_bonus": 600,
	},
	"inferno_gloves": {
		"id": "inferno_gloves",
		"name": "Inferno Gloves",
		"ingredients": ["Gloves", "Motor Oil"],
		"damage": 55.0,
		"max_durability": 28,
		"range": 2.2,
		"element": "fire",
		"pp_bonus": 350,
	},
}

func get_recipe_ids() -> Array[String]:
	var ids: Array[String] = []
	for k: String in _recipes.keys():
		ids.append(k)
	return ids

func get_recipe(recipe_id: String) -> Dictionary:
	if _recipes.has(recipe_id):
		var rec: Dictionary = _recipes[recipe_id] as Dictionary
		return rec.duplicate(true)
	return {}

func add_part(part_name: String, count: int = 1) -> void:
	var current: int = int(parts_inventory.get(part_name, 0))
	parts_inventory[part_name] = max(0, current + count)

func get_part_count(part_name: String) -> int:
	return int(parts_inventory.get(part_name, 0))

func can_craft(recipe_id: String) -> bool:
	if not _recipes.has(recipe_id):
		return false
	var rec: Dictionary = _recipes[recipe_id] as Dictionary
	var ingredients: Array = rec.get("ingredients", []) as Array
	for item: Variant in ingredients:
		var part_name: String = str(item)
		if get_part_count(part_name) < 1:
			return false
	return true

func get_craftable_recipes() -> Array[String]:
	var out: Array[String] = []
	for recipe_id: String in _recipes.keys():
		if can_craft(recipe_id):
			out.append(recipe_id)
	return out

func craft_combo(recipe_id: String) -> Dictionary:
	if not can_craft(recipe_id):
		return {}
	var rec: Dictionary = _recipes[recipe_id] as Dictionary
	var ingredients: Array = rec.get("ingredients", []) as Array
	for item: Variant in ingredients:
		var part_name: String = str(item)
		parts_inventory[part_name] = get_part_count(part_name) - 1

	var weapon: Dictionary = {
		"id": str(rec.get("id", recipe_id)),
		"name": str(rec.get("name", recipe_id)),
		"damage": float(rec.get("damage", 25.0)),
		"durability": int(rec.get("max_durability", 20)),
		"max_durability": int(rec.get("max_durability", 20)),
		"range": float(rec.get("range", 2.5)),
		"element": str(rec.get("element", "physical")),
		"pp_bonus": int(rec.get("pp_bonus", 100)),
	}
	crafted_weapons.append(weapon)
	active_weapon_index = crafted_weapons.size() - 1
	weapon_crafted.emit(weapon)
	return weapon

func get_active_weapon() -> Dictionary:
	if active_weapon_index >= 0 and active_weapon_index < crafted_weapons.size():
		return crafted_weapons[active_weapon_index]
	return {}

func use_active_weapon() -> Dictionary:
	if active_weapon_index < 0 or active_weapon_index >= crafted_weapons.size():
		return {}
	var w: Dictionary = crafted_weapons[active_weapon_index]
	var dur: int = int(w.get("durability", 0)) - 1
	w["durability"] = max(0, dur)
	var result: Dictionary = w.duplicate(true)
	if dur <= 0:
		var w_name: String = str(w.get("name", "Weapon"))
		crafted_weapons.remove_at(active_weapon_index)
		active_weapon_index = crafted_weapons.size() - 1
		weapon_broken.emit(w_name)
	return result
