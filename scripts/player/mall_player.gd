class_name MallPlayer
extends CharacterBody3D

## Gamepad-first 3D mall survivor controller (no mouse-only or L3/R3 mechanics).

signal attacked(hits: int)

const BASE_SPEED: float = 7.5
const TURBO_SPEED: float = 11.5

var hp: float = 100.0
var max_hp: float = 100.0
var facing: Vector3 = Vector3.FORWARD
var horde_manager: Node3D = null
var mall_world: Node3D = null
var _attack_cooldown: float = 0.0

func _ready() -> void:
	_build_visual()

func _build_visual() -> void:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "PlayerMesh"
	var cap := CapsuleMesh.new()
	cap.radius = 0.38
	cap.height = 1.7
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#38BDF8")
	mat.roughness = 0.5
	cap.material = mat
	mesh_inst.mesh = cap
	mesh_inst.position = Vector3(0.0, 0.85, 0.0)
	add_child(mesh_inst)

	var cam := Camera3D.new()
	cam.name = "FollowCamera"
	cam.position = Vector3(0.0, 12.0, 11.0)
	cam.rotation_degrees = Vector3(-48.0, 0.0, 0.0)
	cam.current = true
	add_child(cam)

func _physics_process(delta: float) -> void:
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	var input_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var move_dir := Vector3(input_vec.x, 0.0, input_vec.y)
	var speed: float = TURBO_SPEED if Input.is_action_pressed("action_turbo") else BASE_SPEED

	if move_dir.length_squared() > 0.01:
		facing = move_dir.normalized()
		position += facing * speed * delta
		if mall_world != null:
			position = mall_world.clamp_to_mall(position)

	if Input.is_action_just_pressed("action_primary") and _attack_cooldown <= 0.0:
		perform_attack(3.0, 20.0)
		_attack_cooldown = 0.28
	elif Input.is_action_just_pressed("action_special") and _attack_cooldown <= 0.0:
		perform_attack(4.0, 35.0)
		_attack_cooldown = 0.55

func perform_attack(radius: float, damage: float) -> int:
	if horde_manager == null:
		return 0
	var hits: int = horde_manager.apply_melee_hit(position, facing, radius, damage)
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_confirm")
	attacked.emit(hits)
	return hits
