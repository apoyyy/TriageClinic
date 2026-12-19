class_name DocItem
extends Control
## Dokumen/benda di meja: bisa diseret, dan membesar saat dijatuhkan di area hijau.
## Teks hanya terlihat setelah diperbesar (zoom >= TEXT_MIN_ZOOM).
## Koordinat teks diberikan dalam "koordinat x4" (gambar native dikali 4).

signal grabbed(item: DocItem)
signal dropped(item: DocItem, mouse_pos: Vector2)
signal double_clicked(item: DocItem)

const TEXT_MIN_ZOOM := 2.0

var kind: String = ""
var base_size: Vector2 = Vector2(64, 64)     # ukuran tekstur native
var home: Vector2 = Vector2.ZERO
var home_zoom: float = 1.0
var is_large: bool = false

var zoom: float = 1.0:
    set(v):
        zoom = v
        _relayout()

var _art: Control
var _specs: Array = []
var _dragging := false
var _grab := Vector2.ZERO
var _tween: Tween


func setup(kind_: String, texture: Texture2D, native_size: Vector2, fallback_color: Color = UIStyle.KRAFT_TAN) -> void:
    kind = kind_
    name = "Doc_%s" % kind_
    if texture != null:
        base_size = texture.get_size()
        var tr := TextureRect.new()
        tr.texture = texture
        tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        tr.stretch_mode = TextureRect.STRETCH_SCALE
        tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        _art = tr
    else:
        base_size = native_size
        var p := Panel.new()
        p.add_theme_stylebox_override("panel", UIStyle.box(fallback_color, UIStyle.DARK_FOREST, 2, true, 0))
        _art = p
    _art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_art)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _relayout()


func add_text(text: String, rect_x4: Rect2, font_path: String, px: int, color: Color,
        align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
    var l := UIStyle.make_label(text, rect_x4, px, font_path, color, align)
    add_child(l)
    _specs.append({"node": l, "rect": rect_x4, "px": px})
    _relayout()
    return l


func _relayout() -> void:
    if _art == null:
        return
    size = base_size * zoom
    custom_minimum_size = size
    _art.position = Vector2.ZERO
    _art.size = size
    var k := zoom / 4.0
    for s in _specs:
        var l: Label = s["node"]
        var r: Rect2 = s["rect"]
        l.position = r.position * k
        l.size = r.size * k
        l.add_theme_font_size_override("font_size", maxi(8, roundi(float(s["px"]) * k)))
        l.visible = zoom >= TEXT_MIN_ZOOM


func animate_to(pos: Vector2, target_zoom: float, dur: float = 0.22) -> void:
    if _tween != null:
        _tween.kill()
    _tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    _tween.tween_property(self, "position", pos, dur)
    _tween.tween_property(self, "zoom", target_zoom, dur)


func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            if event.double_click:
                double_clicked.emit(self)
                return
            if _tween != null:
                _tween.kill()
            _dragging = true
            _grab = get_global_mouse_position() - global_position
            var par := get_parent()
            if par != null:
                par.move_child(self, par.get_child_count() - 1)
            grabbed.emit(self)
            accept_event()
        elif _dragging:
            _dragging = false
            dropped.emit(self, get_global_mouse_position())
            accept_event()
    elif event is InputEventMouseMotion and _dragging:
        var mouse := get_global_mouse_position()
        if kind != "book" and (Cfg.DESK_RECT.has_point(mouse) or mouse.x < Cfg.ZOOM_AREA.position.x):
            if not is_equal_approx(zoom, home_zoom):
                var ratio := home_zoom / zoom
                zoom = home_zoom
                _grab *= ratio
                is_large = false
        global_position = mouse - _grab
