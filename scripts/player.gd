extends CharacterBody2D
class_name PlayerController

# Simple top-down movement with a soft boundary clamp for the small map.
@export var move_speed := 170.0
@export var play_area := Rect2(48.0, 48.0, 1504.0, 804.0)

var controls_locked := false


func _physics_process(_delta: float) -> void:
	if controls_locked:
		velocity = Vector2.ZERO
	else:
		var move_vector := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		velocity = move_vector * move_speed

	move_and_slide()
	global_position = global_position.clamp(play_area.position, play_area.end)
	z_index = int(global_position.y)


func set_controls_locked(value: bool) -> void:
	controls_locked = value
