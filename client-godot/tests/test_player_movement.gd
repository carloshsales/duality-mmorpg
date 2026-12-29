# Player movement: WASD moves the player relative to the camera at 5 m/s, and
# without keys the player stays still.
#
# The runner calls the tests before its root enters the tree, so the scene's
# nodes are outside any tree and are driven by calling the player's own
# _physics_process once per simulated frame. Keys go through the project's
# InputMap as real key events.
extends RefCounted

const MAIN_SCENE := "res://scenes/main.tscn"
const MOVE_SPEED := 5.0  # m/s
const STEP := 1.0 / 60.0
const SECONDS := 1  # simulated seconds per key combination
const TOLERANCE := 0.001
const MOVE_KEYS := [KEY_W, KEY_A, KEY_S, KEY_D]


func test_wasd_moves_relative_to_camera() -> Variant:
	var scene := _instantiate()
	var result: Variant = _check_wasd(scene)
	_release_keys()
	scene.free()
	return result


func test_player_stays_still_without_keys() -> Variant:
	var scene := _instantiate()
	var result: Variant = _check_stays_still(scene)
	_release_keys()
	scene.free()
	return result


# With the view turned by the mouse, each key combination moves the player 5 m
# in one second, horizontally, in the direction the camera is facing.
func _check_wasd(scene: Node3D) -> Variant:
	var player := scene.get_node("Player") as Node3D
	var rig := scene.get_node("CameraRig") as Node3D
	var constants: Dictionary = (rig.get_script() as GDScript).get_script_constant_map()
	for view in [Vector2.ZERO, Vector2(314.0, 100000.0), Vector2(-157.0, 0.0), Vector2(628.0, -100000.0)]:
		_mouse(rig, view)
		rig._process(0.0)
		var pitch: float = rig.pitch_degrees
		if view.y > 0.0 and pitch != constants["MAX_PITCH_DEG"]:
			return "mouse %s: inclinacao esperada %s, veio %s" % [view, constants["MAX_PITCH_DEG"], pitch]
		if view.y < 0.0 and pitch != constants["MIN_PITCH_DEG"]:
			return "mouse %s: inclinacao esperada %s, veio %s" % [view, constants["MIN_PITCH_DEG"], pitch]
		var forward := -_camera_transform(scene).basis.z
		forward.y = 0.0
		forward = forward.normalized()
		var right := forward.cross(Vector3.UP)
		var cases := [
			[[KEY_W], forward],
			[[KEY_S], -forward],
			[[KEY_D], right],
			[[KEY_A], -right],
			[[KEY_W, KEY_D], (forward + right).normalized()],
		]
		for case in cases:
			var keys: Array = case[0]
			var direction: Vector3 = case[1]
			player.position = Vector3.ZERO
			for key in keys:
				_set_key(key, true)
			_step(player, int(SECONDS / STEP))
			for key in keys:
				_set_key(key, false)
			var expected := direction * MOVE_SPEED * SECONDS
			if (player.position - expected).length() > TOLERANCE:
				return "mouse %s, teclas %s: esperado %s, veio %s" % [view, keys, expected, player.position]
	return true


func _check_stays_still(scene: Node3D) -> Variant:
	var player := scene.get_node("Player") as Node3D
	var start := Vector3(3.0, 0.0, -2.0)
	player.position = start
	_step(player, 120)
	if player.position != start:
		return "sem tecla o jogador foi de %s para %s" % [start, player.position]

	_set_key(KEY_W, true)
	_step(player, 30)
	_set_key(KEY_W, false)
	var stopped := player.position
	_step(player, 120)
	if player.position != stopped:
		return "apos soltar a tecla o jogador foi de %s para %s" % [stopped, player.position]

	_set_key(KEY_W, true)
	_set_key(KEY_S, true)
	_step(player, 60)
	_set_key(KEY_W, false)
	_set_key(KEY_S, false)
	if player.position != stopped:
		return "com teclas opostas o jogador foi de %s para %s" % [stopped, player.position]
	return true


func _instantiate() -> Node3D:
	return (load(MAIN_SCENE) as PackedScene).instantiate() as Node3D


func _step(player: Node, frames: int) -> void:
	for i in frames:
		player._physics_process(STEP)


# Camera transform in the scene, which sits at the origin of the world.
func _camera_transform(scene: Node3D) -> Transform3D:
	var rig := scene.get_node("CameraRig") as Node3D
	return rig.transform * (rig.get_node("Camera") as Node3D).transform


func _set_key(keycode: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _mouse(rig: Node, relative: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.relative = relative
	rig._unhandled_input(motion)


func _release_keys() -> void:
	for key in MOVE_KEYS:
		_set_key(key, false)
