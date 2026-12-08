extends Node
# AUTOLOAD name: Music  (list AFTER GameState)
# 4 looping stems play together; louder dial = more layers fade in.
# Drop OGG/MP3/WAV files into assets/audio/ using the stem names, or one main track.

const STEM_BASES := [
    "res://assets/audio/stem_1",   # always on (ambient)
    "res://assets/audio/stem_2",   # dial >= 4 (drums)
    "res://assets/audio/stem_3",   # dial >= 7 (bass / guitar)
    "res://assets/audio/stem_4",   # dial >= 10 (full metal)
]
const MAIN_BASES := [
    "res://assets/audio/main",
    "res://assets/audio/soundtrack",
    "res://assets/audio/music",
]
const EXTENSIONS := [".ogg", ".mp3", ".wav", ".flac"]
const THRESHOLDS := [1, 4, 7, 10]

var players: Array[AudioStreamPlayer] = []
var started := false


func _ready() -> void:
    var loaded_stems := 0
    for base in STEM_BASES:
        var p := AudioStreamPlayer.new()
        var path := _find_audio(base)
        if path != "":
            var s = load(path)
            _configure_loop(s)
            p.stream = s
            loaded_stems += 1
        p.volume_db = -80.0
        add_child(p)
        players.append(p)
    # fallback: one looping main track if no adaptive stems are present
    if loaded_stems == 0:
        for base in MAIN_BASES:
            var main_path := _find_audio(base)
            if main_path == "":
                continue
            var single = load(main_path)
            _configure_loop(single)
            players[0].stream = single
            break
    GameState.dial_changed.connect(_on_dial)


func _find_audio(base: String) -> String:
    for ext in EXTENSIONS:
        var path: String = base + ext
        if ResourceLoader.exists(path):
            return path
    return ""


func _configure_loop(stream: AudioStream) -> void:
    if stream is AudioStreamWAV:
        stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
    elif stream.get("loop") != null:
        stream.set("loop", true)


func start() -> void:
    # call from a button press (browsers block audio before the first click)
    if started:
        return
    started = true
    for p in players:
        if p.stream:
            p.play()
    _on_dial(GameState.dial)


func _on_dial(value: int) -> void:
    for i in players.size():
        var target := 0.0 if value >= THRESHOLDS[i] else -80.0
        create_tween().tween_property(players[i], "volume_db", target, 0.4)
