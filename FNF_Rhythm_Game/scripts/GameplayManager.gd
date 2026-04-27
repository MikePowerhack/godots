extends Node2D
class_name GameplayManager

## Modular Rhythm Game - Gameplay Manager
## Core game logic: spawns notes, handles input, manages song playback
##
## EXPANSION GUIDE:
## - Add camera shake effects on hits
## - Implement song speed changes (BPM variations)
## - Add special events (lighting changes, character animations)
## - Support for multiplayer by tracking multiple players
## - Implement practice mode with slowdown

signal song_finished
signal player_failed

@export var song_data: SongData  ## Assign in scene or via code

var is_playing: bool = false
var song_time: float = 0.0  ## Current song time in seconds
var song_start_time: float = 0.0  ## When the song started (for sync)
var audio_stream_player: AudioStreamPlayer

# Lane management
var lanes: Array[NoteLane] = []
const LANE_POSITIONS := [200.0, 360.0, 520.0, 680.0]  # X positions for 4 lanes
const INPUT_ACTIONS := ["note_left", "note_down", "note_up", "note_right"]

# Scoring
var total_notes_spawned: int = 0
var notes_spawned: Dictionary = {}  # Track which notes have been spawned

@onready var hud: HUD = $HUD
@onready var lanes_container: Node2D = $LanesContainer

func _ready() -> void:
	setup_lanes()
	if song_data:
		load_song(song_data)
	else:
		print("WARNING: No song data assigned to GameplayManager!")

func _process(delta: float) -> void:
	if not is_playing:
		return
	
	# Update song time
	update_song_time()
	
	# Spawn notes that should appear soon
	spawn_due_notes()
	
	# Update all lanes
	for lane in lanes:
		lane.update_notes(song_time)
	
	# Check for song completion
	if audio_stream_player and not audio_stream_player.playing:
		if song_time >= get_song_duration():
			end_song()

func setup_lanes() -> void:
	"""Create and configure the 4 note lanes"""
	var lane_scene = preload("res://scenes/NoteLane.tscn")
	
	for i in range(4):
		var lane = lane_scene.instantiate()
		lane.lane_direction = i
		lane.lane_position_x = LANE_POSITIONS[i]
		lane.scroll_speed = song_data.scroll_speed if song_data else 5.0
		lane.hit_window_early = song_data.hit_window_early if song_data else 0.1
		lane.hit_window_late = song_data.hit_window_late if song_data else 0.15
		
		# Connect lane signals
		lane.note_hit_in_lane.connect(_on_lane_note_hit)
		lane.note_missed_in_lane.connect(_on_lane_note_missed)
		
		lanes_container.add_child(lane)
		lanes.append(lane)

func load_song(data: SongData) -> void:
	"""Load a song and prepare for gameplay"""
	song_data = data
	
	# Update lane settings from song data
	for lane in lanes:
		lane.scroll_speed = data.scroll_speed
		lane.hit_window_early = data.hit_window_early
		lane.hit_window_late = data.hit_window_late
	
	# Setup HUD
	if hud:
		hud.setup_hud(data.song_name, data.song_artist, data.note_chart.size())
	
	# Setup audio
	if data.music_file:
		if not audio_stream_player:
			audio_stream_player = AudioStreamPlayer.new()
			add_child(audio_stream_player)
		audio_stream_player.stream = data.music_file

func start_song() -> void:
	"""Begin song playback and note spawning"""
	if not song_data or not audio_stream_player:
		push_error("Cannot start song: missing song data or audio player")
		return
	
	song_time = 0.0
	is_playing = true
	notes_spawned.clear()
	total_notes_spawned = 0
	
	# Start audio playback
	audio_stream_player.play()
	song_start_time = Time.get_ticks_msec() / 1000.0
	
	print("Song started: ", song_data.song_name)

func update_song_time() -> void:
	"""Keep song_time synchronized with audio playback"""
	if audio_stream_player and audio_stream_player.playing:
		song_time = audio_stream_player.get_playback_position()
	else:
		# Fallback to manual timing if audio stops unexpectedly
		song_time = (Time.get_ticks_msec() / 1000.0) - song_start_time

func get_song_duration() -> float:
	"""Get the total duration of the song in seconds"""
	if audio_stream_player and audio_stream_player.stream:
		return audio_stream_player.stream.get_length()
	return 0.0

func spawn_due_notes() -> void:
	"""Spawn notes that are about to enter the screen"""
	if not song_data:
		return
	
	# Calculate when a note should spawn based on scroll speed
	# Notes spawn early enough to reach the receptor at the right time
	var spawn_ahead_time = 2.0  # Seconds before hit time to spawn
	
	for note_data in song_data.note_chart:
		var beat_time = float(note_data.x)
		var direction = note_data.y
		var hit_time_seconds = beats_to_seconds(beat_time)
		
		# Create unique key for this note
		var note_key = "%d_%d" % [int(beat_time * 1000), direction]
		
		# Skip if already spawned
		if notes_spawned.has(note_key):
			continue
		
		# Check if it's time to spawn
		if hit_time_seconds <= song_time + spawn_ahead_time:
			spawn_note(direction, hit_time_seconds)
			notes_spawned[note_key] = true
			total_notes_spawned += 1

func spawn_note(direction: int, hit_time: float) -> void:
	"""Spawn a single note in the specified lane"""
	if direction < 0 or direction >= lanes.size():
		return
	
	lanes[direction].spawn_note(hit_time)

func beats_to_seconds(beats: float) -> float:
	"""Convert beat time to seconds based on BPM"""
	if not song_data or song_data.song_bpm <= 0:
		return beats  # Fallback
	
	var seconds_per_beat = 60.0 / song_data.song_bpm
	return beats * seconds_per_beat

func seconds_to_beats(seconds: float) -> float:
	"""Convert seconds to beat time based on BPM"""
	if not song_data or song_data.song_bpm <= 0:
		return seconds  # Fallback
	
	var seconds_per_beat = 60.0 / song_data.song_bpm
	return seconds / seconds_per_beat

func _input(event: InputEvent) -> void:
	"""Handle player input for hitting notes"""
	if not is_playing:
		return
	
	for i in range(INPUT_ACTIONS.size()):
		if event.is_action_pressed(INPUT_ACTIONS[i]):
			handle_input_hit(i)
		
		# Update lane visual state
		if lanes.size() > i:
			var is_pressed = Input.is_action_pressed(INPUT_ACTIONS[i])
			lanes[i].set_pressed(is_pressed)

func handle_input_hit(direction: int) -> void:
	"""Process input hit for a specific direction"""
	if direction < 0 or direction >= lanes.size():
		return
	
	var rating = lanes[direction].check_hit(song_time)
	
	if rating != "":
		# Successful hit
		if hud:
			hud.on_note_hit(rating)
	else:
		# Pressed but no note - could add penalty here
		pass

func _on_lane_note_hit(direction: int, rating: String) -> void:
	"""Handle note hit signal from lane"""
	# Additional logic can be added here

func _on_lane_note_missed(direction: int) -> void:
	"""Handle note miss signal from lane"""
	if hud:
		hud.on_note_miss()
	
	# Check for failure
	if hud.health <= 0:
		player_failed.emit()

func end_song() -> void:
	"""Called when song completes"""
	is_playing = false
	song_finished.emit()
	print("Song finished! Score: ", hud.score if hud else 0)

func restart_song() -> void:
	"""Restart the current song"""
	# Clear all notes
	for lane in lanes:
		lane.clear_all_notes()
	
	# Reset HUD
	if hud:
		hud.score = 0
		hud.combo = 0
		hud.health = 50.0
		hud.notes_hit = 0
		hud.update_ui()
	
	# Restart audio
	if audio_stream_player:
		audio_stream_player.stop()
	
	# Start over
	start_song()

func pause_game() -> void:
	"""Pause the game"""
	is_playing = false
	if audio_stream_player:
		audio_stream_player.stream_paused = true
	get_tree().paused = true

func resume_game() -> void:
	"""Resume from pause"""
	get_tree().paused = false
	is_playing = true
	if audio_stream_player:
		audio_stream_player.stream_paused = false
	# Resync time
	if audio_stream_player:
		song_time = audio_stream_player.get_playback_position()
