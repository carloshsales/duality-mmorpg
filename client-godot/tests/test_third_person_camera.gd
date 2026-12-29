# Third-person camera: follows the player, looks at him and clamps the pitch,
# while the yaw stays free.
#
# The runner calls the tests before its root enters the tree, so the scene's
# nodes are outside any tree and are driven by calling their own callbacks:
# _process once per frame and _unhandled_input per mouse motion.
extends RefCounted

const MAIN_SCENE := "res://scenes/main.tscn"
const STEP := 1.0 / 60.0
const TOLERANCE := 0.001
const MOVE_KEYS := [KEY_W, KEY_A, KEY_S, KEY_D]


func test_camera_follows_player() -> Variant:
	var scene := _instantiate()
	var result: Variant = _check_follows(scene)
	_release_keys()
	scene.free()
	return result


func test_camera_looks_at_player() -> Variant:
	var scene := _instantiate()
	var result: Variant = _check_looks_at_player(scene)
	scene.free()
	return result


func test_camera_rotates_with_mouse() -> Variant:
	var scene := _instantiate()
	var result: Variant = _check_rotates_with_mouse(scene)
	scene.free()
	return result


func test_camera_pitch_is_clamped() -> Variant:
	var scene := _instantiate()
	var result: Variant = _check_pitch_is_clamped(scene)
	scene.free()
	return result


# The player walks forward and the camera must move by the same displacement,
# whatever the direction the view is turned to.
func _check_follows(scene: Node3D) -> Variant:
	var player := scene.get_node("Player") as Node3D
	var rig := scene.get_node("CameraRig") as Node3D
	rig._process(0.0)
	for motion in [Vector2.ZERO, Vector2(400.0, 0.0)]:
		_mouse(rig, motion)
		var player_before := player.position
		var camera_before := _camera_transform(scene).origin
		_set_key(KEY_W, true)
		for i in 30:
			player._physics_process(STEP)
		_set_key(KEY_W, false)
		rig._process(0.0)
		var player_move := player.position - player_before
		var camera_move := _camera_transform(scene).origin - camera_before
		if player_move.length() < 1.0:
			return "o jogador nao andou no teste"
		if (camera_move - player_move).length() > TOLERANCE:
			return "com mouse %s a camera foi %s e o jogador foi %s" % [motion, camera_move, player_move]
	return true


# The camera's line of sight must cross the player's capsule, at every angle.
func _check_looks_at_player(scene: Node3D) -> Variant:
	var player := scene.get_node("Player") as Node3D
	var rig := scene.get_node("CameraRig") as Node3D
	var capsule_node := player.get_node("Mesh") as MeshInstance3D
	var capsule := capsule_node.mesh as CapsuleMesh
	var center := player.position + capsule_node.position
	for motion in [Vector2.ZERO, Vector2(200.0, 0.0), Vector2(-450.0, 120.0), Vector2(1000.0, -300.0)]:
		_mouse(rig, motion)
		var camera := _camera_transform(scene)
		var forward := -camera.basis.z
		var flat := Vector2(forward.x, forward.z)
		var to_axis := Vector2(center.x - camera.origin.x, center.z - camera.origin.z)
		var distance := to_axis.dot(flat) / flat.length_squared()
		var crossing := camera.origin + forward * distance
		var miss := Vector2(crossing.x - center.x, crossing.z - center.z).length()
		if distance <= 0.0 or miss > TOLERANCE or absf(crossing.y - center.y) > capsule.height / 2.0:
			return "com mouse %s a visada passa a %.3f m do eixo do jogador, a %.2f m do centro" % [
				motion, miss, crossing.y - center.y
			]
	return true


# Mouse right turns the view to the right and mouse down raises the camera.
func _check_rotates_with_mouse(scene: Node3D) -> Variant:
	var rig := scene.get_node("CameraRig") as Node3D
	rig._process(0.0)
	var before := _camera_transform(scene)
	var forward_before := _flat_forward(before)
	_mouse(rig, Vector2(100.0, 0.0))
	var turned := _camera_transform(scene)
	if _flat_forward(turned).dot(forward_before.cross(Vector3.UP)) <= 0.0:
		return "mouse para a direita nao girou a visao para a direita"
	_mouse(rig, Vector2(0.0, 100.0))
	if _camera_transform(scene).origin.y <= turned.origin.y:
		return "mouse para baixo nao subiu a camera"
	return true


func _check_pitch_is_clamped(scene: Node3D) -> Variant:
	var rig := scene.get_node("CameraRig") as Node3D
	var constants: Dictionary = (rig.get_script() as GDScript).get_script_constant_map()
	var min_pitch: float = constants["MIN_PITCH_DEG"]
	var max_pitch: float = constants["MAX_PITCH_DEG"]
	if min_pitch <= -90.0 or max_pitch >= 90.0 or min_pitch >= max_pitch:
		return "limites de inclinacao invalidos: %s a %s" % [min_pitch, max_pitch]

	_mouse(rig, Vector2(0.0, 100000.0))
	if not is_equal_approx(rig.pitch_degrees, max_pitch):
		return "mouse para baixo: inclinacao esperada %s, veio %s" % [max_pitch, rig.pitch_degrees]
	if _camera_transform(scene).origin.y <= rig.position.y:
		return "no limite superior a camera nao fica acima do jogador"
	_mouse(rig, Vector2(0.0, -100000.0))
	if not is_equal_approx(rig.pitch_degrees, min_pitch):
		return "mouse para cima: inclinacao esperada %s, veio %s" % [min_pitch, rig.pitch_degrees]
	if _camera_transform(scene).origin.y >= rig.position.y:
		return "no limite inferior a camera nao fica abaixo do jogador"
	if _camera_transform(scene).origin.y <= 0.0:
		return "no limite inferior a camera fica abaixo do terreno"

	var pitch_before: float = rig.pitch_degrees
	_mouse(rig, Vector2(0.0, 50.0))
	if rig.pitch_degrees <= pitch_before or rig.pitch_degrees > max_pitch:
		return "mouse para baixo dentro do limite: inclinacao veio %s" % rig.pitch_degrees

	var yaw_before: float = rig.yaw_degrees
	_mouse(rig, Vector2(1000.0, 0.0))
	if absf(rig.yaw_degrees - yaw_before) < 180.0:
		return "yaw limitado em %s; a rotacao horizontal deve ser livre" % rig.yaw_degrees
	return true


func _instantiate() -> Node3D:
	return (load(MAIN_SCENE) as PackedScene).instantiate() as Node3D


# Camera transform in the scene, which sits at the origin of the world.
func _camera_transform(scene: Node3D) -> Transform3D:
	var rig := scene.get_node("CameraRig") as Node3D
	return rig.transform * (rig.get_node("Camera") as Node3D).transform


# Horizontal direction the camera faces.
func _flat_forward(camera: Transform3D) -> Vector3:
	var forward := -camera.basis.z
	forward.y = 0.0
	return forward.normalized()


func _mouse(rig: Node, relative: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.relative = relative
	rig._unhandled_input(motion)


func _set_key(keycode: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _release_keys() -> void:
	for key in MOVE_KEYS:
		_set_key(key, false)
