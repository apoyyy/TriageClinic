class_name ShelfSlider
extends Control
## Rak obat yang meluncur dari kanan. Klik gagang merah untuk membuka/menutup.
## Klik kiri obat = pilih/batal (maks. 2). Klik kanan obat = info. Tombol merah atas:
## [X] kosongkan pilihan, [i] mode info (klik kiri membuka info).

signal selection_changed(picked: Array)
signal drug_info_requested(id: String)
signal toggled_open(is_open: bool)

var is_open := false
var picked: Array = []
var info_mode := false
var locked := false              # true saat keputusan sedang diproses

var _body: Control
var _has_art := false
var _slots: Dictionary = {}      # id -> {btn, icon, mark, stock, plate}
var _btn_info: Button
var _controls: Array = []     # tombol kecil gagang; hanya terlihat saat rak terbuka
var _move_tween: Tween


func _ready() -> void:
    size = Cfg.SHELF_SIZE
    position = Vector2(Cfg.VIEW.x - Cfg.SHELF_PEEK, Cfg.SHELF_Y)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _build_body()
    _build_handle()
    refresh()


func _build_handle() -> void:
    if _has_art:
        var h := Button.new()
        h.flat = true
        h.focus_mode = Control.FOCUS_NONE
        h.position = Vector2.ZERO
        h.size = Vector2(Cfg.SHELF_HANDLE_W, size.y)
        h.pressed.connect(toggle)
        add_child(h)
        var grip := Button.new()
        grip.flat = true
        grip.focus_mode = Control.FOCUS_NONE
        grip.position = Vector2(10, 125)
        grip.size = Vector2(36, 155)
        grip.tooltip_text = "Buka / tutup rak obat"
        grip.pressed.connect(toggle)
        add_child(grip)
        _controls.append(grip)
        var clr := _small_btn("", Vector2(12, 40), "Kosongkan pilihan", true)
        clr.pressed.connect(clear_selection)
        _btn_info = _small_btn("", Vector2(12, 80), "Mode info: klik obat untuk membaca penjelasannya", true)
        _btn_info.toggle_mode = true
        _btn_info.toggled.connect(func(on: bool) -> void:
            info_mode = on
            _btn_info.modulate = Color(1.0, 1.0, 0.7) if on else Color.WHITE)
        var up := _small_btn("", Vector2(12, 300), "", true)
        var dn := _small_btn("", Vector2(12, 340), "", true)
        up.disabled = true
        dn.disabled = true
        for c in _controls:
            c.visible = false
        return

    var h := Button.new()
    h.position = Vector2.ZERO
    h.size = Vector2(Cfg.SHELF_HANDLE_W, size.y)
    h.add_theme_stylebox_override("normal", UIStyle.box(UIStyle.RED, UIStyle.DARK_FOREST, 3, false, 0))
    h.add_theme_stylebox_override("hover", UIStyle.box(UIStyle.RED.lightened(0.12), UIStyle.DARK_FOREST, 3, false, 0))
    h.add_theme_stylebox_override("pressed", UIStyle.box(UIStyle.RED.darkened(0.12), UIStyle.DARK_FOREST, 3, false, 0))
    h.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    h.pressed.connect(toggle)
    add_child(h)
    var grip := Button.new()
    grip.text = "S\nH\nE\nL\nF"
    grip.position = Vector2(12, 120)
    grip.size = Vector2(33, 140)
    UIStyle.style_button(grip, Color("8A9690"), Color("A4AFA9"), Color("6F7A74"), UIStyle.DARK_FOREST, UIStyle.FONT_HEADER, 14, 2)
    grip.pressed.connect(toggle)
    add_child(grip)
    _controls.append(grip)
    var clr := _small_btn("X", Vector2(12, 40), "Kosongkan pilihan")
    clr.pressed.connect(clear_selection)
    _btn_info = _small_btn("i", Vector2(12, 78), "Mode info: klik obat untuk membaca penjelasannya")
    _btn_info.toggle_mode = true
    _btn_info.toggled.connect(func(on: bool) -> void: info_mode = on)
    var up := _small_btn("^", Vector2(12, 290), "")
    var dn := _small_btn("v", Vector2(12, 330), "")
    up.disabled = true
    dn.disabled = true
    for c in _controls:
        c.visible = false


func _small_btn(txt: String, pos: Vector2, tip: String, transparent: bool = false) -> Button:
    var b := Button.new()
    b.text = txt
    b.position = pos
    b.size = Vector2(33, 33)
    b.tooltip_text = tip
    if transparent:
        b.flat = true
        b.focus_mode = Control.FOCUS_NONE
        b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
        b.add_theme_stylebox_override("hover", UIStyle.box(Color(UIStyle.PALE_LIME, 0.25), UIStyle.PALE_LIME, 1, false, 0))
        b.add_theme_stylebox_override("pressed", UIStyle.box(Color(UIStyle.PALE_LIME, 0.45), UIStyle.PALE_LIME, 1, false, 0))
    else:
        UIStyle.style_button(b, UIStyle.KRAFT_TAN, UIStyle.PALE_LIME, UIStyle.SAGE, UIStyle.DARK_FOREST, UIStyle.FONT_HEADER, 18, 2)
    add_child(b)
    _controls.append(b)
    return b


func _build_body() -> void:
    var art := UIStyle.tex(Cfg.PATH_SHELF_BODY)
    _has_art = art != null
    if _has_art:
        var tr := TextureRect.new()
        tr.texture = art
        tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        tr.stretch_mode = TextureRect.STRETCH_SCALE
        tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        tr.size = size
        tr.mouse_filter = Control.MOUSE_FILTER_STOP
        add_child(tr)
    _body = Control.new()
    _body.position = Vector2(Cfg.SHELF_HANDLE_W, 0)
    _body.size = Vector2(size.x - Cfg.SHELF_HANDLE_W, size.y)
    _body.mouse_filter = Control.MOUSE_FILTER_IGNORE if _has_art else Control.MOUSE_FILTER_STOP
    add_child(_body)
    if not _has_art:
        _build_fallback_body()
    var ids: Array = Game.drug_order
    for i in ids.size():
        _build_slot(ids[i], i)


func _build_fallback_body() -> void:
    var frame := Panel.new()
    frame.size = _body.size
    frame.add_theme_stylebox_override("panel", UIStyle.box(UIStyle.SAGE, UIStyle.DARK_FOREST, 4, true, 0))
    frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _body.add_child(frame)
    for row in 2:
        var ry: float = Cfg.SLOT_ROW_Y[row]
        var inner := ColorRect.new()
        inner.color = UIStyle.DARK_FOREST.lightened(0.16)
        inner.position = Vector2(Cfg.SLOT_X0 - 4, ry)
        inner.size = Vector2(Cfg.SLOT_W * Cfg.SLOT_COLS + 8, Cfg.SLOT_H)
        inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _body.add_child(inner)
        var floor_r := ColorRect.new()
        floor_r.color = UIStyle.KRAFT_TAN
        floor_r.position = Vector2(Cfg.SLOT_X0 - 4, ry + Cfg.SLOT_H - 8)
        floor_r.size = Vector2(Cfg.SLOT_W * Cfg.SLOT_COLS + 8, 8)
        floor_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _body.add_child(floor_r)
        for c in Cfg.SLOT_COLS + 1:
            var d := ColorRect.new()
            d.color = UIStyle.KRAFT_TAN.darkened(0.15)
            d.position = Vector2(Cfg.SLOT_X0 - 4 + c * Cfg.SLOT_W, ry)
            d.size = Vector2(8, Cfg.SLOT_H)
            d.mouse_filter = Control.MOUSE_FILTER_IGNORE
            _body.add_child(d)


func _slot_origin(i: int) -> Vector2:
    var row := i / Cfg.SLOT_COLS
    var col := i % Cfg.SLOT_COLS
    return Vector2(Cfg.SLOT_X0 + col * Cfg.SLOT_W, Cfg.SLOT_ROW_Y[row])


func _build_slot(id: String, i: int) -> void:
    var d: Dictionary = Game.drugs[id]
    var o := _slot_origin(i)
    var hl := ColorRect.new()
    hl.color = Color(UIStyle.PALE_LIME, 0.28)
    hl.position = o + Vector2(4, 0)
    hl.size = Vector2(Cfg.SLOT_W - 8, Cfg.SLOT_H - 8)
    hl.visible = false
    hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _body.add_child(hl)
    var icon := TextureRect.new()
    icon.texture = UIStyle.tex(d["ikon"])
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_SCALE
    icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    icon.size = Vector2(64, 64)
    icon.position = o + Vector2((Cfg.SLOT_W - 64) / 2.0, Cfg.SLOT_H - 64 - 10)
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _body.add_child(icon)
    var stock := UIStyle.make_label("", Rect2(o + Vector2(6, 4), Vector2(Cfg.SLOT_W - 14, 20)), 14, UIStyle.FONT_MONO,
        UIStyle.PALE_LIME, HORIZONTAL_ALIGNMENT_RIGHT)
    _body.add_child(stock)
    if not _has_art:
        var plate := Panel.new()
        plate.position = o + Vector2(4, Cfg.SLOT_H + 3)
        plate.size = Vector2(Cfg.SLOT_W - 8, 26)
        plate.add_theme_stylebox_override("panel", UIStyle.box(UIStyle.KRAFT_TAN, UIStyle.DARK_FOREST, 2, false, 0))
        plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _body.add_child(plate)
        var name_l := UIStyle.make_label(d["nama_pendek"], Rect2(Vector2.ZERO, plate.size), 13, UIStyle.FONT_BODY_BOLD,
            UIStyle.DARK_FOREST, HORIZONTAL_ALIGNMENT_CENTER)
        plate.add_child(name_l)
    var btn := Button.new()
    btn.flat = true
    btn.position = o
    btn.size = Vector2(Cfg.SLOT_W, Cfg.SLOT_H + 30)
    btn.tooltip_text = "%s\n%s\n(Klik kanan: info lengkap)" % [d["nama"], d["fungsi"]]
    btn.focus_mode = Control.FOCUS_NONE
    btn.pressed.connect(_on_slot_pressed.bind(id))
    btn.gui_input.connect(_on_slot_input.bind(id))
    _body.add_child(btn)
    _slots[id] = {"btn": btn, "icon": icon, "mark": hl, "stock": stock, "base_y": icon.position.y}


func _on_slot_input(event: InputEvent, id: String) -> void:
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
        drug_info_requested.emit(id)


func _on_slot_pressed(id: String) -> void:
    if info_mode:
        drug_info_requested.emit(id)
        return
    if locked:
        return
    if id in picked:
        picked.erase(id)
    else:
        if int(Game.stock.get(id, 0)) <= 0:
            return
        if picked.size() >= Game.MAX_DRUGS:
            return
        picked.append(id)
    Sfx.play("click")
    refresh()
    selection_changed.emit(picked.duplicate())


func select_ids(ids: Array) -> void:
    picked = ids.duplicate()
    refresh()
    selection_changed.emit(picked.duplicate())


func clear_selection() -> void:
    if picked.is_empty():
        return
    picked.clear()
    refresh()
    selection_changed.emit(picked.duplicate())


func refresh() -> void:
    for id in _slots:
        var s: Dictionary = _slots[id]
        var sel: bool = id in picked
        var left: int = int(Game.stock.get(id, 0))
        (s["mark"] as ColorRect).visible = sel
        var icon: TextureRect = s["icon"]
        icon.position.y = float(s["base_y"]) - (10.0 if sel else 0.0)
        icon.modulate = Color(0.5, 0.5, 0.5) if left <= 0 else Color.WHITE
        (s["stock"] as Label).text = ("x%d" % left) if left > 0 else "HABIS"


func reset_for_new_patient() -> void:
    picked.clear()
    locked = false
    refresh()


func toggle() -> void:
    if is_open:
        close()
    else:
        open()


func _slide(to_x: float) -> void:
    if _move_tween != null:
        _move_tween.kill()
    _move_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    _move_tween.tween_property(self, "position:x", to_x, 0.38)


func open() -> void:
    if is_open:
        return
    is_open = true
    Sfx.play("shelf")
    for c in _controls:
        c.visible = true
    refresh()
    _slide(Cfg.SHELF_OPEN_X)
    toggled_open.emit(true)


func close() -> void:
    if not is_open:
        return
    is_open = false
    Sfx.play("shelf")
    _slide(Cfg.VIEW.x - Cfg.SHELF_PEEK)
    get_tree().create_timer(0.4).timeout.connect(func() -> void:
        if not is_open:
            for c in _controls:
                c.visible = false)
    toggled_open.emit(false)
