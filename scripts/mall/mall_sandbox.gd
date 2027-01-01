extends Node3D

## Playable Multi-Wing 3D Mall & Horde sandbox scene.

const MallWorldScript := preload("res://scripts/mall/mall_world.gd")
const HordeManagerScript := preload("res://scripts/mall/horde_manager.gd")
const MallPlayerScript := preload("res://scripts/player/mall_player.gd")

@onready var mall_world: Node3D = MallWorldScript.new()
@onready var horde_manager: Node3D = HordeManagerScript.new()
@onready var player: CharacterBody3D = MallPlayerScript.new()

var _hud_label: Label = Label.new()

func _ready() -> void:
	mall_world.name = "MallWorld"
	add_child(mall_world)

	horde_manager.name = "HordeManager"
	add_child(horde_manager)

	player.name = "MallPlayer"
	player.mall_world = mall_world
	player.horde_manager = horde_manager
	add_child(player)

	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null and not bool(gs.get("run_active")):
		gs.call("start_new_run", 101)
	horde_manager.spawn_horde(60, mall_world)

	_build_hud()

func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "HUD"
	add_child(canvas)

	var panel := PanelContainer.new()
	panel.position = Vector2(16.0, 16.0)
	canvas.add_child(panel)

	_hud_label.name = "StatusLabel"
	_hud_label.add_theme_font_size_override("font_size", 18)
	panel.add_child(_hud_label)
	_update_hud()

func _physics_process(delta: float) -> void:
	horde_manager.step_horde(delta, player.position)
	_update_hud()

func _update_hud() -> void:
	var wing: String = mall_world.get_wing_at(player.position)
	var gs: Node = get_node_or_null("/root/GameState")
	var current_score: int = int(gs.get("score")) if gs != null else 0
	_hud_label.text = "Wing: %s | Horde: %d | Kills: %d | Score: %d" % [
		wing,
		horde_manager.get_alive_count(),
		horde_manager.total_kills,
		current_score,
	]
