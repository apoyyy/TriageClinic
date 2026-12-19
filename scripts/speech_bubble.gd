class_name SpeechBubble
extends Control
## Bubble chat dengan teks berjalan (typewriter). Klik bubble untuk melewati animasi.

signal typing_started
signal finished

var _label: RichTextLabel
var _typing := false
var _pos := 0.0
var _total := 0
var _last_blip := 0


func _ready() -> void:
    visible = false
    mouse_filter = Control.MOUSE_FILTER_STOP
    pivot_offset = Vector2(40, size.y + 34)
    _label = RichTextLabel.new()
    _label.bbcode_enabled = true
    _label.scroll_active = false
    _label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _label.position = Vector2(20, 14)
    _label.size = size - Vector2(40, 30)
    var f := UIStyle.font(UIStyle.FONT_BODY)
    _label.add_theme_font_override("normal_font", f)
    _label.add_theme_font_override("italics_font", f)
    _label.add_theme_font_size_override("normal_font_size", 21)
    _label.add_theme_font_size_override("italics_font_size", 19)
    _label.add_theme_color_override("default_color", UIStyle.DARK_FOREST)
    add_child(_label)


static func _esc(t: String) -> String:
    return t.replace("[", "[lb]")


func say(speech: String, note: String = "") -> void:
    var bb := "[color=#1F3A2B]%s[/color]" % _esc(speech)
    if note != "":
        bb += "\n\n[color=#4F6B3C][i]%s[/i][/color]" % _esc(note)
    _label.text = bb
    _label.visible_characters = 0
    _total = _label.get_total_character_count()
    _pos = 0.0
    _last_blip = 0
    _typing = true
    visible = true
    scale = Vector2(0.85, 0.85)
    create_tween().tween_property(self, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    typing_started.emit()


func hide_bubble() -> void:
    _typing = false
    visible = false


func is_typing() -> bool:
    return _typing


func complete() -> void:
    if not _typing:
        return
    _typing = false
    _label.visible_characters = -1
    finished.emit()


func _process(delta: float) -> void:
    if not _typing:
        return
    _pos += Cfg.TYPE_SPEED * delta
    var n := int(_pos)
    if n >= _total:
        complete()
        return
    _label.visible_characters = n
    if n - _last_blip >= 2:
        _last_blip = n
        Sfx.play("blip")


func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        complete()
        accept_event()


func _body(offset: Vector2) -> PackedVector2Array:
    var w := size.x
    var h := size.y
    var c := 8.0
    var pts := PackedVector2Array([
        Vector2(c, 0), Vector2(w - c, 0), Vector2(w, c), Vector2(w, h - c), Vector2(w - c, h),
        Vector2(86, h), Vector2(34, h + 34), Vector2(48, h), Vector2(c, h), Vector2(0, h - c), Vector2(0, c)])
    for i in pts.size():
        pts[i] += offset
    return pts


func _draw() -> void:
    draw_colored_polygon(_body(Vector2(4, 4)), UIStyle.DARK_FOREST)
    draw_colored_polygon(_body(Vector2.ZERO), UIStyle.PALE_LIME)
    var line := _body(Vector2.ZERO)
    line.append(line[0])
    draw_polyline(line, UIStyle.DARK_FOREST, 3.0)
