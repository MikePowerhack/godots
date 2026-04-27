extends Node2D
class_name NoteLane

## Modular Rhythm Game - Note Lane Class
## Manages a single lane (direction) of notes and the receptor
##
## EXPANSION GUIDE:
## - Add lane-specific effects (glow on hit, particles)
## - Implement hold note receptors that change appearance when held
## - Add combo displays per lane
## - Support for multiple players by duplicating lanes

signal note_hit_in_lane(direction: int, rating: String)
signal note_missed_in_lane(direction: int)

const NOTE_COLORS := [
	Color("#FF0000"),  # Left - Red
	Color("#00FF00"),  # Down - Green  
	Color("#0000FF"),  # Up - Blue
	Color("#FFFF00")   # Right - Yellow
]

@export var lane_direction: int = 0  ## 0=Left, 1=Down, 2=Up, 3=Right
@export var lane_position_x: float = 0.0

var scroll_speed: float = 5.0
var hit_window_early: float = 0.1
var hit_window_late: float = 0.15

var active_notes: Array[Note] = []
var is_pressed: bool = false

@onready var receptor: ColorRect = $Receptor
@onready var receptor_arrow: Polygon2D = $Receptor/Arrow
@onready var notes_container: Node2D = $NotesContainer

func _ready() -> void:
	setup_lane()
	
func setup_lane() -> void:
	"""Configure lane position and receptor appearance"""
	position.x = lane_position_x
	
	if receptor:
		receptor.color = NOTE_COLORS[lane_direction] if lane_direction < NOTE_COLORS.size() else Color.WHITE
		receptor.modulate.a = 0.3  # Semi-transparent when idle
	
	if receptor_arrow:
		match lane_direction:
			0:  # Left
				receptor_arrow.rotation = deg_to_rad(-90)
			1:  # Down
				receptor_arrow.rotation = deg_to_rad(0)
			2:  # Up
				receptor_arrow.rotation = deg_to_rad(180)
			3:  # Right
				receptor_arrow.rotation = deg_to_rad(90)

func spawn_note(hit_time: float) -> Note:
	"""Create a new note in this lane at the specified hit time"""
	var note_scene = preload("res://scenes/Note.tscn")
	var note = note_scene.instantiate()
	
	note.direction = lane_direction
	note.hit_time = hit_time
	note.scroll_speed = scroll_speed
	note.target_y_position = 0.0  # Relative to this lane's position (receptor level)
	note.position.y = -500  # Start off-screen above
	
	# Connect signals
	note.note_hit.connect(_on_note_hit)
	note.note_missed.connect(_on_note_missed)
	
	notes_container.add_child(note)
	active_notes.append(note)
	
	return note

func check_hit(input_time: float) -> String:
	"""
	Check if any active note in this lane should be hit
	Returns rating string: "Perfect", "Good", "Bad", or "" for miss
	"""
	if active_notes.is_empty():
		return ""
	
	# Find the closest note to the hit time
	var best_note: Note = null
	var best_time_diff: float = INF
	
	for note in active_notes:
		if note.was_hit or not note.is_active:
			continue
		
		var time_diff = abs(note.hit_time - input_time)
		if time_diff < best_time_diff:
			best_time_diff = time_diff
			best_note = note
	
	if not best_note:
		return ""
	
	# Determine hit rating based on timing
	if best_time_diff <= hit_window_early * 0.5:
		best_note.hit_note()
		return "Perfect"
	elif best_time_diff <= hit_window_early:
		best_note.hit_note()
		return "Good"
	elif best_time_diff <= hit_window_late:
		best_note.hit_note()
		return "Bad"
	
	return ""

func set_pressed(pressed: bool) -> void:
	"""Update receptor visual state when key is pressed"""
	is_pressed = pressed
	
	if receptor:
		if pressed:
			receptor.modulate.a = 1.0
			receptor.scale = Vector2(1.1, 1.1)
		else:
			receptor.modulate.a = 0.3
			receptor.scale = Vector2(1.0, 1.0)

func update_notes(current_time: float) -> void:
	"""Update all active notes in this lane"""
	for note in active_notes:
		if note.is_active and not note.was_hit:
			note.update_position(current_time)
	
	# Clean up processed notes
	active_notes = active_notes.filter(func(n): return n.is_active and is_instance_valid(n))

func _on_note_hit(note: Note) -> void:
	"""Handle note hit event"""
	active_notes.erase(note)
	# Visual feedback on receptor
	var tween = create_tween()
	tween.tween_property(receptor, "scale", Vector2(1.3, 1.3), 0.05)
	tween.tween_property(receptor, "scale", Vector2(1.0, 1.0), 0.1)

func _on_note_missed(note: Note) -> void:
	"""Handle note miss event"""
	active_notes.erase(note)
	note_missed_in_lane.emit(lane_direction)
	# Visual feedback for miss
	receptor.modulate = Color.RED
	var tween = create_tween()
	tween.tween_property(receptor, "modulate", NOTE_COLORS[lane_direction], 0.2)

func clear_all_notes() -> void:
	"""Remove all notes from this lane (used for cleanup)"""
	for note in active_notes:
		if is_instance_valid(note):
			note.queue_free()
	active_notes.clear()
