extends Node2D
class_name Note

## Modular Rhythm Game - Note Class
## Represents a single note that travels down the lane
##
## EXPANSION GUIDE:
## - Add visual effects (glow, particles) in _draw() or via child nodes
## - Add hold note support by tracking duration and adding a body
## - Implement different note types (mine notes, bomb notes) by adding a type property
## - Add animations for hitting/missing

signal note_hit(note: Note)
signal note_missed(note: Note)

const NOTE_COLORS := [
	Color("#FF0000"),  # Left - Red
	Color("#00FF00"),  # Down - Green  
	Color("#0000FF"),  # Up - Blue
	Color("#FFFF00")   # Right - Yellow
]

var direction: int = 0  ## 0=Left, 1=Down, 2=Up, 3=Right
var hit_time: float = 0.0  ## The exact time (in seconds) this note should be hit
var was_hit: bool = false
var is_active: bool = true

@onready var sprite: ColorRect = $Sprite
@onready var arrow: Polygon2D = $Sprite/Arrow

var scroll_speed: float = 5.0  ## Will be set by parent
var target_y_position: float = 100.0  ## Y position where note should be hit

func _ready() -> void:
	# Set up visual appearance based on direction
	setup_visuals()
	
func setup_visuals() -> void:
	"""Configure the note's appearance based on its direction"""
	if sprite:
		sprite.color = NOTE_COLORS[direction] if direction < NOTE_COLORS.size() else Color.WHITE
	
	if arrow:
		# Rotate arrow based on direction
		match direction:
			0:  # Left
				arrow.rotation = deg_to_rad(-90)
			1:  # Down
				arrow.rotation = deg_to_rad(0)
			2:  # Up
				arrow.rotation = deg_to_rad(180)
			3:  # Right
				arrow.rotation = deg_to_rad(90)

func update_position(current_time: float) -> void:
	"""
	Update note position based on current song time
	Called every frame by the gameplay manager
	"""
	if not is_active or was_hit:
		return
	
	# Calculate how far the note should be from the target
	var time_until_hit = hit_time - current_time
	var distance_from_target = time_until_hit * scroll_speed * 100.0  # Scale for pixels
	
	position.y = target_y_position - distance_from_target
	
	# Check if note has been missed (gone past the hit window)
	if time_until_hit < -hit_window_late:
		miss_note()

func hit_note() -> void:
	"""Called when player successfully hits this note"""
	if was_hit or not is_active:
		return
	
	was_hit = true
	is_active = false
	note_hit.emit(self)
	
	# Visual feedback
	modulate.a = 0.5
	scale = Vector2(1.2, 1.2)
	
	# Start fade out animation
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.1)
	tween.tween_callback(queue_free)

func miss_note() -> void:
	"""Called when note is missed (goes off screen without being hit)"""
	if was_hit or not is_active:
		return
	
	was_hit = true
	is_active = false
	note_missed.emit(self)
	
	# Visual feedback for miss
	modulate = Color.RED
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)

func _draw() -> void:
	"""Optional: Add custom drawing effects here"""
	pass
