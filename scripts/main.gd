extends Node2D

const MAP_RECT := Rect2(0.0, 0.0, 1600.0, 900.0)
const REQUIRED_MEMORIES := 5

const HOUSE_TEX := preload("res://assets/placeholders/house.svg")
const TREE_TEX := preload("res://assets/placeholders/tree.svg")
const MAILBOX_TEX := preload("res://assets/placeholders/mailbox.svg")
const SWING_TEX := preload("res://assets/placeholders/swing.svg")
const STONES_TEX := preload("res://assets/placeholders/stones.svg")
const GATE_TEX := preload("res://assets/placeholders/gate.svg")
const MARKER_TEX := preload("res://assets/placeholders/marker.svg")
const WINDOW_TEX := preload("res://assets/placeholders/window.svg")

@onready var world_root: Node2D = $World
@onready var obstacles_root: Node2D = $Obstacles
@onready var interactables_root: Node2D = $Interactables
@onready var player: PlayerController = $Player
@onready var prompt_label: Label = $CanvasLayer/PromptLabel
@onready var hint_label: Label = $CanvasLayer/HintLabel
@onready var dialogue_panel: PanelContainer = $CanvasLayer/DialoguePanel
@onready var speaker_label: Label = $CanvasLayer/DialoguePanel/DialogueMargin/DialogueVBox/SpeakerLabel
@onready var dialogue_label: Label = $CanvasLayer/DialoguePanel/DialogueMargin/DialogueVBox/DialogueLabel

var interactables: Array[Interactable] = []
var active_target: Interactable
var current_lines: Array[String] = []
var current_line_index := 0
var current_speaker := "Narrator"
var pending_side_effect := ""
var memory_hits: Dictionary = {}
var reveal_unlocked := false
var truth_revealed := false
var ending_complete := false


func _ready() -> void:
	_ensure_input_actions()
	player.play_area = MAP_RECT.grow(-40.0)

	_build_world()
	_show_sequence(_load_lines("res://data/dialogue/opening.json", "lines"), "Narrator")
	hint_label.text = "Walk with WASD or the arrow keys. Press E to inspect and Space to try speaking."


func _process(_delta: float) -> void:
	if dialogue_panel.visible:
		prompt_label.text = ""
		return

	active_target = _find_target()
	if active_target == null:
		prompt_label.text = "[E] inspect    [Space] speak"
		return

	prompt_label.text = "%s\n[E] inspect    [Space] speak" % active_target.prompt_name


func _unhandled_input(event: InputEvent) -> void:
	if dialogue_panel.visible:
		if event.is_action_pressed("inspect") or event.is_action_pressed("speak"):
			_advance_sequence()
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("inspect"):
		_attempt_interaction("inspect")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("speak"):
		_attempt_interaction("speak")
		get_viewport().set_input_as_handled()


func _attempt_interaction(mode: String) -> void:
	var speaker := "Narrator"
	var lines: Array[String] = []
	var side_effect := ""

	if active_target == null:
		var empty_dialogue := _load_json("res://data/dialogue/empty_air.json")
		lines = _select_lines(empty_dialogue, mode)
	else:
		var dialogue := active_target.get_dialogue()
		speaker = str(dialogue.get("speaker", "Narrator"))
		lines = _select_lines(dialogue, mode)

		if mode == "inspect":
			lines.append_array(_register_memory(active_target))
			if active_target.interaction_id == "front_door" and reveal_unlocked and not truth_revealed:
				side_effect = "truth_reveal"
		elif mode == "speak" and active_target.interaction_id == "river_stones" and truth_revealed and not ending_complete:
			side_effect = "ending_complete"

	if lines.is_empty():
		lines = ["Nothing settles into words."]

	_show_sequence(lines, speaker, side_effect)


func _show_sequence(lines: Array[String], speaker: String, side_effect: String = "") -> void:
	current_lines = lines
	current_line_index = 0
	current_speaker = speaker
	pending_side_effect = side_effect

	if current_lines.is_empty():
		return

	speaker_label.text = current_speaker
	dialogue_label.text = current_lines[current_line_index]
	dialogue_panel.visible = true
	player.set_controls_locked(true)


func _advance_sequence() -> void:
	current_line_index += 1
	if current_line_index >= current_lines.size():
		dialogue_panel.visible = false
		player.set_controls_locked(false)
		dialogue_label.text = ""
		current_lines.clear()
		_apply_side_effect()
		return

	dialogue_label.text = current_lines[current_line_index]


func _apply_side_effect() -> void:
	if pending_side_effect == "truth_reveal":
		truth_revealed = true
		hint_label.text = "The river feels nearer than the house now."
	elif pending_side_effect == "ending_complete":
		ending_complete = true
		hint_label.text = "The walk is finished. You can linger, but the story has already turned."

	pending_side_effect = ""


func _register_memory(target: Interactable) -> Array[String]:
	if target.memory_tag.is_empty() or memory_hits.has(target.memory_tag):
		return []

	memory_hits[target.memory_tag] = true

	if memory_hits.size() >= REQUIRED_MEMORIES and not reveal_unlocked:
		reveal_unlocked = true
		hint_label.text = "Something at the front door is ready to answer."
		return _load_lines("res://data/dialogue/reveal_hint.json", "lines")

	return []


func _select_lines(dialogue: Dictionary, mode: String) -> Array[String]:
	var keys := PackedStringArray()
	if truth_revealed:
		keys.append("%s_after_truth" % mode)
	if reveal_unlocked:
		keys.append("%s_after_memories" % mode)
	keys.append(mode)

	for key in keys:
		if dialogue.has(key):
			return _to_string_array(dialogue[key])

	return []


func _find_target() -> Interactable:
	var best_target: Interactable
	var best_distance := INF

	for item in interactables:
		if not is_instance_valid(item):
			continue
		if not item.is_in_range(player.global_position):
			continue

		var distance := item.global_position.distance_to(player.global_position)
		if distance < best_distance:
			best_distance = distance
			best_target = item

	return best_target


func _build_world() -> void:
	world_root.y_sort_enabled = true
	interactables_root.y_sort_enabled = true

	_build_ground()
	_build_obstacles()
	_build_landmarks()
	_build_interactables()


func _build_ground() -> void:
	_add_polygon(world_root, [
		Vector2(0, 0),
		Vector2(1600, 0),
		Vector2(1600, 900),
		Vector2(0, 900)
	], Color(0.678, 0.741, 0.655, 1.0), -20)

	_add_polygon(world_root, [
		Vector2(0, 0),
		Vector2(1600, 0),
		Vector2(1600, 150),
		Vector2(0, 150)
	], Color(0.475, 0.463, 0.431, 1.0), -10)

	_add_polygon(world_root, [
		Vector2(0, 0),
		Vector2(284, 0),
		Vector2(338, 112),
		Vector2(350, 228),
		Vector2(322, 382),
		Vector2(366, 552),
		Vector2(344, 900),
		Vector2(0, 900)
	], Color(0.396, 0.588, 0.686, 1.0), -12)

	_add_polygon(world_root, [
		Vector2(278, 0),
		Vector2(314, 0),
		Vector2(370, 112),
		Vector2(381, 228),
		Vector2(350, 382),
		Vector2(394, 552),
		Vector2(374, 900),
		Vector2(332, 900),
		Vector2(354, 552),
		Vector2(310, 382),
		Vector2(340, 228),
		Vector2(326, 112)
	], Color(0.706, 0.843, 0.859, 0.42), -11)

	_add_polygon(world_root, [
		Vector2(940, 150),
		Vector2(1110, 150),
		Vector2(1222, 404),
		Vector2(1080, 612),
		Vector2(944, 612),
		Vector2(850, 404)
	], Color(0.824, 0.792, 0.671, 0.6), -8)

	_add_polygon(world_root, [
		Vector2(1064, 150),
		Vector2(1164, 150),
		Vector2(1218, 492),
		Vector2(1124, 612),
		Vector2(1038, 612),
		Vector2(994, 492)
	], Color(0.612, 0.541, 0.451, 0.5), -7)
	_add_line(world_root, Vector2(0, 146), Vector2(1600, 146), Color(0.321, 0.317, 0.302, 0.55), 4.0, -6)
	_add_line(world_root, Vector2(0, 154), Vector2(1600, 154), Color(0.752, 0.733, 0.682, 0.4), 2.0, -6)

	for x in [460.0, 612.0, 760.0, 908.0, 1460.0]:
		_add_tree(Vector2(x, 190), Vector2(1.0, 1.0))

	_add_tree(Vector2(1392, 304), Vector2(1.1, 1.1))
	_add_tree(Vector2(1318, 686), Vector2(1.25, 1.25))
	_add_tree(Vector2(1188, 716), Vector2(0.95, 0.95))
	_add_tree(Vector2(1018, 694), Vector2(0.88, 0.88))
	_add_tree(Vector2(486, 744), Vector2(0.88, 0.88))
	_add_tree(Vector2(554, 646), Vector2(0.78, 0.78))


func _build_obstacles() -> void:
	_add_obstacle(Rect2(0, 0, 328, 900))
	_add_obstacle(Rect2(1020, 250, 338, 226))


func _build_landmarks() -> void:
	var house := Sprite2D.new()
	house.texture = HOUSE_TEX
	house.position = Vector2(1194, 364)
	house.scale = Vector2(1.28, 1.28)
	house.z_index = 360
	world_root.add_child(house)

	_add_sprite(world_root, GATE_TEX, Vector2(984, 252), Vector2(1.0, 1.0), 250)
	_add_sprite(world_root, SWING_TEX, Vector2(1304, 642), Vector2(1.12, 1.12), 642)
	_add_sprite(world_root, MAILBOX_TEX, Vector2(1108, 170), Vector2(1.0, 1.0), 170)
	_add_sprite(world_root, STONES_TEX, Vector2(348, 542), Vector2(1.18, 1.18), 541)
	_add_sprite(world_root, WINDOW_TEX, Vector2(1362, 386), Vector2(0.92, 0.92), 386)


func _build_interactables() -> void:
	interactables = []

	var specs := [
		{
			"id": "river_stones",
			"prompt": "Stepping Stones",
			"file": "res://data/dialogue/river_stones.json",
			"position": Vector2(348, 542),
			"radius": 112.0,
			"memory": "stones",
			"texture": STONES_TEX,
			"scale": Vector2(1.18, 1.18),
			"offset": Vector2.ZERO
		},
		{
			"id": "river_reeds",
			"prompt": "River Reeds",
			"file": "res://data/dialogue/river_reeds.json",
			"position": Vector2(402, 734),
			"radius": 96.0,
			"memory": "",
			"texture": MARKER_TEX,
			"scale": Vector2(0.8, 0.8),
			"offset": Vector2(0, -4)
		},
		{
			"id": "road_bend",
			"prompt": "Road Bend",
			"file": "res://data/dialogue/road_bend.json",
			"position": Vector2(642, 124),
			"radius": 96.0,
			"memory": "road",
			"texture": MARKER_TEX,
			"scale": Vector2(0.76, 0.76),
			"offset": Vector2.ZERO
		},
		{
			"id": "mailbox",
			"prompt": "Mailbox",
			"file": "res://data/dialogue/mailbox.json",
			"position": Vector2(1108, 174),
			"radius": 90.0,
			"memory": "mailbox",
			"texture": MAILBOX_TEX,
			"scale": Vector2(1.0, 1.0),
			"offset": Vector2.ZERO
		},
		{
			"id": "gate",
			"prompt": "Gate",
			"file": "res://data/dialogue/gate.json",
			"position": Vector2(988, 258),
			"radius": 90.0,
			"memory": "",
			"texture": GATE_TEX,
			"scale": Vector2(1.0, 1.0),
			"offset": Vector2.ZERO
		},
		{
			"id": "fig_tree",
			"prompt": "Fig Tree",
			"file": "res://data/dialogue/fig_tree.json",
			"position": Vector2(1390, 304),
			"radius": 104.0,
			"memory": "tree",
			"texture": TREE_TEX,
			"scale": Vector2(0.9, 0.9),
			"offset": Vector2(0, -46)
		},
		{
			"id": "swing",
			"prompt": "Swing Frame",
			"file": "res://data/dialogue/swing.json",
			"position": Vector2(1304, 642),
			"radius": 108.0,
			"memory": "swing",
			"texture": SWING_TEX,
			"scale": Vector2(1.1, 1.1),
			"offset": Vector2.ZERO
		},
		{
			"id": "window",
			"prompt": "Bedroom Window",
			"file": "res://data/dialogue/window.json",
			"position": Vector2(1362, 386),
			"radius": 96.0,
			"memory": "window",
			"texture": WINDOW_TEX,
			"scale": Vector2(0.88, 0.88),
			"offset": Vector2.ZERO
		},
		{
			"id": "front_door",
			"prompt": "Front Door",
			"file": "res://data/dialogue/front_door.json",
			"position": Vector2(1188, 474),
			"radius": 96.0,
			"memory": "",
			"texture": HOUSE_TEX,
			"scale": Vector2(0.32, 0.32),
			"offset": Vector2(0, -12)
		}
	]

	for spec in specs:
		var item := Interactable.new()
		item.interaction_id = spec["id"]
		item.prompt_name = spec["prompt"]
		item.dialogue_file = spec["file"]
		item.position = spec["position"]
		item.interaction_radius = spec["radius"]
		item.memory_tag = spec["memory"]
		item.placeholder_texture = spec["texture"]
		item.sprite_scale = spec["scale"]
		item.sprite_offset = spec["offset"]
		item.z_index = int(item.position.y)
		interactables_root.add_child(item)
		interactables.append(item)


func _add_polygon(parent: Node, points: Array, color: Color, z_value: int = 0) -> void:
	var polygon := Polygon2D.new()
	polygon.polygon = PackedVector2Array(points)
	polygon.color = color
	polygon.z_index = z_value
	parent.add_child(polygon)


func _add_line(parent: Node, start: Vector2, finish: Vector2, color: Color, width: float, z_value: int = 0) -> void:
	var line := Line2D.new()
	line.default_color = color
	line.width = width
	line.points = PackedVector2Array([start, finish])
	line.z_index = z_value
	parent.add_child(line)


func _add_tree(position: Vector2, scale_value: Vector2) -> void:
	_add_sprite(world_root, TREE_TEX, position, scale_value, int(position.y))


func _add_sprite(parent: Node, texture: Texture2D, position: Vector2, scale_value: Vector2, z_value: int) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.position = position
	sprite.scale = scale_value
	sprite.z_index = z_value
	parent.add_child(sprite)


func _add_obstacle(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.position + (rect.size / 2.0)

	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collision.shape = shape

	body.add_child(collision)
	obstacles_root.add_child(body)


func _ensure_input_actions() -> void:
	_ensure_action("move_left", [Key.A, Key.LEFT])
	_ensure_action("move_right", [Key.D, Key.RIGHT])
	_ensure_action("move_up", [Key.W, Key.UP])
	_ensure_action("move_down", [Key.S, Key.DOWN])
	_ensure_action("inspect", [Key.E, Key.ENTER])
	_ensure_action("speak", [Key.SPACE])


func _ensure_action(action: String, keycodes: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)

	if not InputMap.action_get_events(action).is_empty():
		return

	for keycode in keycodes:
		var event := InputEventKey.new()
		event.physical_keycode = keycode
		InputMap.action_add_event(action, event)


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}

	var parsed := JSON.parse_string(file.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed

	return {}


func _load_lines(path: String, key: String) -> Array[String]:
	var data := _load_json(path)
	if not data.has(key):
		return []
	return _to_string_array(data[key])


func _to_string_array(value: Variant) -> Array[String]:
	var lines: Array[String] = []

	if value is Array:
		for entry in value:
			lines.append(str(entry))
	elif value != null:
		lines.append(str(value))

	return lines
