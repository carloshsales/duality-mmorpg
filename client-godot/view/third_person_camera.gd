# Third-person camera rig: orbits the target with free mouse rotation, follows
# it every frame and always looks at it. The pitch is clamped so the camera
# never flips over nor goes under the ground.
#
# The Camera3D child sits at the rig origin plus its distance on local +Z, so
# the rig origin is the point the camera looks at. The rig and its target are
# siblings under the scene root, so their positions share the same space.
extends Node3D

const MOUSE_SENSITIVITY := 0.005  # radians per pixel of mouse motion
const MIN_PITCH_DEG := -10.0
const MAX_PITCH_DEG := 75.0
const TARGET_HEIGHT := 1.5  # meters above the target origin

# Positive pitch puts the camera above the target, looking down at it.
@export var target: NodePath
@export var yaw_degrees := 0.0
@export var pitch_degrees := 20.0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_transform()


func _process(_delta: float) -> void:
	_update_transform()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_rotate_view(event.relative)


# Orbits the view by a mouse motion in pixels.
func _rotate_view(relative: Vector2) -> void:
	yaw_degrees -= rad_to_deg(relative.x * MOUSE_SENSITIVITY)
	pitch_degrees = clamp(
		pitch_degrees + rad_to_deg(relative.y * MOUSE_SENSITIVITY),
		MIN_PITCH_DEG,
		MAX_PITCH_DEG
	)
	_update_transform()


func _update_transform() -> void:
	position = get_node(target).position + Vector3.UP * TARGET_HEIGHT
	rotation = Vector3(-deg_to_rad(pitch_degrees), deg_to_rad(yaw_degrees), 0.0)
