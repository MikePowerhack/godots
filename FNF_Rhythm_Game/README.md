# Modular Rhythm Game (Godot 4.6)

A Friday Night Funkin'-inspired rhythm game built in Godot 4.6 with a modular, extensible architecture.

## Features

- **Modular Design**: Separate components for notes, lanes, HUD, and gameplay management
- **Custom Songs**: Easy to create new songs with the SongData resource
- **Scoring System**: Perfect/Good/Bad ratings with combo and health mechanics
- **Visual Feedback**: Animated receptors, rating popups, and hit effects
- **Pause/Restart**: Full pause menu and song restart functionality

## Controls

- **Left Arrow**: Left lane (Red)
- **Down Arrow**: Down lane (Green)
- **Up Arrow**: Up lane (Blue)
- **Right Arrow**: Right lane (Yellow)
- **ESC**: Pause/Resume
- **Enter**: Restart (when paused or after song ends)

## Project Structure

```
FNF_Rhythm_Game/
├── project.godot              # Godot project configuration
├── scenes/                    # Scene files (.tscn)
│   ├── Main.tscn             # Main entry scene
│   ├── GameplayManager.tscn  # Gameplay manager scene
│   ├── HUD.tscn              # UI/HUD scene
│   ├── NoteLane.tscn         # Single lane scene
│   └── Note.tscn             # Note prefab
├── scripts/                   # GDScript files
│   ├── Main.gd               # Main scene controller
│   ├── GameplayManager.gd    # Core gameplay logic
│   ├── HUD.gd                # UI management
│   ├── NoteLane.gd           # Lane behavior
│   ├── Note.gd               # Note behavior
│   └── SongData.gd           # Song data resource
└── songs/                     # Song folders
    └── test_song/
        ├── music.wav         # Background music
        └── test_song_data.tres  # Song configuration
```

## Creating Custom Songs

1. **Add Music**: Place your audio file (WAV/OGG) in `songs/your_song_name/`

2. **Create Song Data**: 
   - Right-click in FileSystem → Create New → Resource
   - Select `SongData` class
   - Save as `your_song_data.tres`

3. **Configure Song**:
   - Set `song_name`, `song_artist`, `song_bpm`
   - Assign `music_file` to your audio
   - Adjust `scroll_speed`, `hit_window_early`, `hit_window_late`

4. **Create Note Chart**:
   - Edit `note_chart` array with `[beat_time, direction]` pairs
   - Directions: 0=Left, 1=Down, 2=Up, 3=Right
   - Beat times are based on BPM (e.g., at 120 BPM, beat 4 = 2 seconds)

5. **Update Main Scene**:
   - Open `scenes/Main.tscn`
   - Select GameplayManager node
   - Change `song_data` to your new song resource

## Expansion Guide

Each script includes detailed comments with expansion ideas:

### SongData.gd
- Add BPM changes over time
- Support for character sprites/animations
- Special events (camera shakes, lighting)

### Note.gd
- Hold notes (long notes that must be held)
- Mine notes (notes to avoid)
- Visual effects (particles, glow)

### NoteLane.gd
- Lane-specific visual effects
- Combo displays per lane
- Multiplayer support (P2 lanes)

### HUD.gd
- Accuracy percentage display
- Grade/rank system (S, A, B, C, D, F)
- Full combo animations

### GameplayManager.gd
- Camera shake on hits
- Dynamic BPM changes
- Practice mode with slowdown
- Multiplayer scoring

### Main.gd
- Song selection menu
- Character selection
- Difficulty settings
- High score saving

## How to Play

1. Open project in Godot 4.6+
2. Press F5 to run
3. Wait for countdown, then hit notes when they reach the receptors
4. Maintain your health above 0 to complete the song

## Tips for Success

- **Timing**: Hit notes when the arrow overlaps with the receptor
- **Rhythm**: Follow the music beat (120 BPM = 2 beats per second)
- **Health**: Perfect hits restore more health than Good/Bad hits
- **Combo**: Maintaining combos doesn't affect scoring yet (future feature!)

## Technical Details

- **Engine**: Godot 4.6+
- **Language**: GDScript
- **Resolution**: 1280x720 (scalable)
- **Input**: Keyboard arrows (configurable in project settings)
- **Audio**: WAV/OGG supported

## License

This is a demo/educational project. Feel free to use and modify for your own projects!
