extends Node2D

## Modular Rhythm Game - Main Scene Controller
## Entry point for the game, manages song selection and results display
##
## EXPANSION GUIDE:
## - Add a song selection menu before starting gameplay
## - Implement character selection with different stats
## - Add difficulty settings (Easy, Normal, Hard)
## - Create a main menu with options (Settings, Credits, etc.)
## - Save high scores to file

@onready var gameplay_manager: GameplayManager = $GameplayManager
@onready var results_screen: CanvasLayer = $ResultsScreen
@onready var final_score_label: Label = $ResultsScreen/FinalScore
@onready var max_combo_label: Label = $ResultsScreen/MaxCombo
@onready var accuracy_label: Label = $ResultsScreen/Accuracy

var song_completed: bool = false

func _ready() -> void:
	# Connect to gameplay signals
	if gameplay_manager:
		gameplay_manager.song_finished.connect(_on_song_finished)
		gameplay_manager.player_failed.connect(_on_player_failed)
	
	# Start the game after a short delay
	await get_tree().create_timer(0.5).timeout
	start_game()

func start_game() -> void:
	"""Initialize and start the gameplay"""
	print("Starting game...")
	if gameplay_manager:
		gameplay_manager.start_song()

func _on_song_finished() -> void:
	"""Called when song completes successfully"""
	song_completed = true
	show_results()

func _on_player_failed() -> void:
	"""Called when player fails (health reaches 0)"""
	song_completed = false
	show_results()

func show_results() -> void:
	"""Display the results screen with stats"""
	results_screen.visible = true
	
	if gameplay_manager and gameplay_manager.hud:
		var hud = gameplay_manager.hud
		
		final_score_label.text = "Score: %d" % hud.score
		max_combo_label.text = "Max Combo: %d" % hud.max_combo
		
		# Calculate accuracy
		var total_notes = hud.total_notes
		var notes_hit = hud.notes_hit
		var accuracy = 0.0
		if total_notes > 0:
			accuracy = (float(notes_hit) / float(total_notes)) * 100.0
		
		accuracy_label.text = "Accuracy: %.1f%%" % accuracy
		
		# Update result text based on success/failure
		var results_label = $ResultsScreen/ResultsLabel
		if song_completed:
			results_label.text = "SONG COMPLETE!"
			results_label.modulate = Color("#00FFFF")
		else:
			results_label.text = "FAILED"
			results_label.modulate = Color("#FF0000")

func _input(event: InputEvent) -> void:
	"""Handle input for restarting after song ends"""
	if results_screen.visible:
		if event.is_action_pressed("accept"):
			restart_game()

func restart_game() -> void:
	"""Restart the current song"""
	results_screen.visible = false
	song_completed = false
	
	if gameplay_manager:
		gameplay_manager.restart_song()
