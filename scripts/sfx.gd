extends Node
## Autoload "Sfx": memainkan SFX bila file-nya ada. Letakkan di res://Audio/
## Nama file (ogg/wav/mp3): sfx_click, sfx_paper, sfx_dispense, sfx_correct, sfx_partial,
## sfx_wrong, sfx_danger, sfx_dayend, sfx_blip, sfx_shelf, bgm_main

const NAMES := ["click", "paper", "dispense", "correct", "partial", "wrong", "danger", "dayend", "blip", "shelf"]
const EXTS := [".ogg", ".wav", ".mp3"]

var _players: Dictionary = {}
var _bgm: AudioStreamPlayer


func _ready() -> void:
    for n in NAMES:
        var s := _find("res://Audio/sfx_%s" % n)
        if s != null:
            var p := AudioStreamPlayer.new()
            p.stream = s
            add_child(p)
            _players[n] = p
    var b := _find("res://Audio/bgm_main")
    if b != null:
        _bgm = AudioStreamPlayer.new()
        _bgm.stream = b
        _bgm.volume_db = -8.0
        add_child(_bgm)


func _find(base: String) -> AudioStream:
    for e in EXTS:
        if ResourceLoader.exists(base + e):
            return load(base + e) as AudioStream
    return null


func play(n: String) -> void:
    if _players.has(n):
        (_players[n] as AudioStreamPlayer).play()


func play_bgm() -> void:
    if _bgm != null and not _bgm.playing:
        _bgm.play()
