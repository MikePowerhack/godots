extends Resource
class_name SongData

## Modular Rhythm Game - Song Data Resource
## This resource defines all the data needed for a song/level
## 
## EXPANSION GUIDE:
## - Add new properties here to extend song data (e.g., difficulty, BPM changes)
## - You can add events, camera movements, or special effects triggers
## - Consider adding character spritesheets paths for different songs

@export_group("Song Information")
@export var song_name: String = "Test Song"
@export var song_artist: String = "Unknown Artist"
@export var song_bpm: float = 120.0  ## Base beats per minute

@export_group("Audio Files")
@export var music_file: AudioStream  ## Main background music
@export var hit_sounds: Array[AudioStream] = []  ## Optional hit sounds per direction

@export_group("Note Chart")
## Array of note data: [time_in_beats, direction_index]
## Direction: 0=Left, 1=Down, 2=Up, 3=Right
@export var note_chart: Array[Vector2i] = []

@export_group("Gameplay Settings")
@export var scroll_speed: float = 5.0  ## Notes per second scroll speed
@export var hit_window_early: float = 0.1  ## Seconds before hit point
@export var hit_window_late: float = 0.15  ## Seconds after hit point
@export var health_per_note: float = 1.0  ## Health gained per hit
@export var health_drain_per_miss: float = 2.0  ## Health lost per miss

## Helper function to get notes at a specific beat time
func get_notes_at_beat(beat_time: float, tolerance: float = 0.01) -> Array[int]:
	var result: Array[int] = []
	for note in note_chart:
		var note_beat = note.x + (note.y * 0.001)  # Encode direction in fractional part
		if abs(note_beat - beat_time) < tolerance:
			result.append(int(note.y))
	return result

## Get all notes sorted by time
func get_sorted_notes() -> Array[Vector2i]:
	return note_chart.duplicate()
