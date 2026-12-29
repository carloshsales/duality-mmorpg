# Temporary view-side movement: WASD moves the player relative to the camera.
# It does not collide with anything. When the sim exists, this node sends
# commands through the adapter instead and its position comes from the sim.
extends Node3D

const MOVE_SPEED := 5.0  # m/s

@export var camera_rig: NodePath


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var rig := get_node(camera_rig) as Node3D
	var direction := Basis(Vector3.UP, rig.rotation.y) * Vector3(input.x, 0.0, input.y)
	position += direction * MOVE_SPEED * delta
