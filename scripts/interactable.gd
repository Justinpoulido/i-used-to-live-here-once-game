extends Node2D
class_name Interactable

@export var interaction_id := ""
@export var prompt_name := "Object"
@export_file("*.json") var dialogue_file := ""
@export var interaction_radius := 92.0
@export var memory_tag := ""
@export var placeholder_texture: Texture2D
@export var sprite_scale := Vector2.ONE
@export var sprite_offset := Vector2.ZERO

var _dialogue_cache: Dictionary = {}


func _ready() -> void:
	add_to_group("interactables")

	if placeholder_texture != null:
		var sprite := Sprite2D.new()
		sprite.texture = placeholder_texture
		sprite.position = sprite_offset
		sprite.scale = sprite_scale
		sprite.centered = true
		add_child(sprite)


func is_in_range(point: Vector2) -> bool:
	return global_position.distance_to(point) <= interaction_radius


func get_dialogue() -> Dictionary:
	if not _dialogue_cache.is_empty():
		return _dialogue_cache

	if dialogue_file.is_empty() or not FileAccess.file_exists(dialogue_file):
		return {}

	var file := FileAccess.open(dialogue_file, FileAccess.READ)
	if file == null:
		return {}

	var parsed := JSON.parse_string(file.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		_dialogue_cache = parsed

	return _dialogue_cache

