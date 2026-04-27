extends CanvasLayer
class_name HUD

## Modular Rhythm Game - HUD Class
## Manages all UI elements: score, combo, health bar, song info
##
## EXPANSION GUIDE:
## - Add accuracy percentage display
## - Add grade/rank display (S, A, B, C, D, F)
## - Implement animated transitions between screens
## - Add special effects for full combo or high combos
## - Support for multiplayer by adding P2 scores

signal pause_requested
signal restart_requested

var score: int = 0
var combo: int = 0
var max_combo: int = 0
var health: float = 50.0  # 0-100 scale
var total_notes: int = 0
var notes_hit: int = 0

@onready var score_label: Label = $ScoreLabel
@onready var combo_label: Label = $ComboLabel
@onready var health_bar: ProgressBar = $HealthBar
@onready var song_info: Label = $SongInfo
@onready var rating_popup: Label = $RatingPopup
@onready var pause_menu: Panel = $PauseMenu

var rating_tween: Tween

func _ready() -> void:
	hide_pause_menu()
	update_ui()
	
func setup_hud(song_name: String, song_artist: String, total_note_count: int) -> void:
	"""Initialize HUD with song information"""
	total_notes = total_note_count
	song_info.text = "%s\n%s" % [song_name, song_artist]
	update_ui()

func update_score(points: int) -> void:
	"""Add points to score"""
	score += points
	update_ui()

func update_combo(new_combo: int) -> void:
	"""Update combo counter"""
	combo = new_combo
	if combo > max_combo:
		max_combo = combo
	update_ui()

func update_health(new_health: float) -> void:
	"""Update health bar (clamped 0-100)"""
	health = clamp(new_health, 0.0, 100.0)
	update_ui()
	
	# Visual feedback for low health
	if health < 20.0:
		health_bar.modulate = Color.RED
	else:
		health_bar.modulate = Color.WHITE

func show_rating(rating: String) -> void:
	"""Display hit rating popup (Perfect, Good, Bad, Miss)"""
	rating_popup.text = rating
	
	# Color code ratings
	match rating:
		"Perfect":
			rating_popup.modulate = Color("#00FFFF")
		"Good":
			rating_popup.modulate = Color("#00FF00")
		"Bad":
			rating_popup.modulate = Color("#FFFF00")
		"Miss":
			rating_popup.modulate = Color("#FF0000")
		_:
			rating_popup.modulate = Color.WHITE
	
	rating_popup.scale = Vector2(1.5, 1.5)
	rating_popup.modulate.a = 1.0
	
	# Cancel any existing tween
	if rating_tween and rating_tween.is_valid():
		rating_tween.kill()
	
	# Animate rating popup
	rating_tween = create_tween()
	rating_tween.tween_property(rating_popup, "scale", Vector2(1.0, 1.0), 0.1)
	rating_tween.tween_property(rating_popup, "position:y", rating_popup.position.y - 30, 0.1)
	rating_tween.tween_property(rating_popup, "modulate:a", 0.0, 0.3).set_delay(0.2)

func show_pause_menu() -> void:
	"""Display pause menu"""
	pause_menu.visible = true
	get_tree().paused = true

func hide_pause_menu() -> void:
	"""Hide pause menu"""
	pause_menu.visible = false
	get_tree().paused = false

func update_ui() -> void:
	"""Refresh all UI elements"""
	score_label.text = "Score: %d" % score
	combo_label.text = "Combo: %d" % combo if combo > 0 else ""
	health_bar.value = health
	
	# Update accuracy if we have data
	if total_notes > 0:
		var accuracy = (float(notes_hit) / float(total_notes)) * 100.0
		# Could add accuracy label here

func on_note_hit(rating: String) -> void:
	"""Called when a note is hit - updates score, combo, health"""
	notes_hit += 1
	
	match rating:
		"Perfect":
			update_score(300)
			show_rating("Perfect")
		"Good":
			update_score(100)
			show_rating("Good")
		"Bad":
			update_score(50)
			show_rating("Bad")
	
	update_combo(combo + 1)
	update_health(health + 2.0)  # Gain health on hit

func on_note_miss() -> void:
	"""Called when a note is missed"""
	update_combo(0)
	update_health(health - 4.0)  # Lose health on miss
	show_rating("Miss")
	
	# Check for fail condition
	if health <= 0.0:
		emit_signal("restart_requested")

func _input(event: InputEvent) -> void:
	"""Handle input for pause/restart"""
	if event.is_action_pressed("ui_cancel"):
		if get_tree().paused:
			hide_pause_menu()
		else:
			show_pause_menu()
	
	if event.is_action_pressed("accept") and get_tree().paused:
		emit_signal("restart_requested")
