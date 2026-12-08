extends Node
# AUTOLOAD name: Music  (list AFTER GameState)
# 4 looping stems play together; louder dial = more layers fade in.
# Export 4 OGG files of the SAME length/tempo from your DAW.

const STEMS := [
    "res://assets/audio/stem_1.ogg",   # always on (ambient)
    "res://assets/audio/stem_2.ogg",   # dial >= 4 (drums)
    "res://assets/audio/stem_3.ogg",   # dial >= 7 (bass / guitar)
    "res://assets/audio/stem_4.ogg",   # dial >= 10 (full metal)
]
const SINGLE_TRACK := "res://assets/audio/main.ogg"
const THRESHOLDS := [1, 4, 7, 10]

var players: Array[AudioStreamPlayer] = []
var started := false


func _ready() -> void:
    var loaded_stems := 0
    for path in STEMS:
        var p := AudioStreamPlayer.new()
        if ResourceLoader.exists(path):
            var s = load(path)
            if "loop" in s:
                s.loop = true
            p.stream = s
            loaded_stems += 1
        p.volume_db = -80.0
        add_child(p)
        players.append(p)
    # fallback: one looping main track if no adaptive stems are present
    if loaded_stems == 0 and ResourceLoader.exists(SINGLE_TRACK):
        var single = load(SINGLE_TRACK)
        if "loop" in single:
            single.loop = true
        players[0].stream = single
    GameState.dial_changed.connect(_on_dial)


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
