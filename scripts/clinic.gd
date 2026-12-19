extends Control
## Scene gameplay utama (layout mengikuti mockup GAMEPLAY-TC.png, 1280x720).
## Alur: pasien masuk -> bubble bicara -> pemain memeriksa dokumen (seret ke area hijau untuk
## memperbesar) -> buka rak obat, pilih obat -> DISPENSE / TOLAK / RUJUK -> stempel hasil -> pasien berikutnya.

const BRIEFINGS := [
	"Selamat bertugas, Dok. Hari ini kasus ringan. Dengarkan keluhan, periksa kartu riwayat dan tanda vital, lalu putuskan. Pasien yang sah harus dilayani.",
	"Hari ini ada kondisi yang butuh keputusan lebih tegas: kapan merujuk, dan permintaan obat yang tidak tepat. Perhatikan pola permintaan di kartu riwayat.",
	"Hari terakhir. Beberapa pasien berada di area abu-abu: pengaruh alkohol, resep yang valid, dan keluhan nyata yang datang bersama permintaan mencurigakan. Jangan menilai dari jenis obat saja.",
]
const FIRST_HINT := "Seret dokumen dari meja ke area hijau untuk memperbesar. Buka rak obat dengan menekan gagang merah di kanan."
const RESULT_NAMES := {"benar": "BENAR", "sebagian": "SEBAGIAN", "salah": "SALAH", "berbahaya": "BERBAHAYA!"}
const RESULT_SFX := {"benar": "correct", "sebagian": "partial", "salah": "wrong", "berbahaya": "danger"}

var _patient: Dictionary = {}
var _busy := true
var _flow := 0
var _picked: Array = []
var _items: Dictionary = {}

var _actor: PatientActor
var _bubble: SpeechBubble
var _shelf: ShelfSlider
var _meter: SegmentMeter
var _items_layer: Control
var _overlay_layer: Control
var _btn_dispense: Button
var _btn_deny: Button
var _btn_refer: Button
var _day_label: Label
var _zoom_hint: Label
var _guide_panel: Panel
var _guide_title: Label
var _guide_body: Control
var _guide_icon: TextureRect
var _guide_title_r: Label
var _guide_body_r: Control
var _guide_icon_r: TextureRect
var _guide_left_box: VBoxContainer
var _guide_right_box: VBoxContainer
var _guide_tex: TextureRect
var _guide_page := 0
var _has_guide_art := false
var _guide_btn_prev: Button
var _guide_btn_next: Button
var _guide_toc_btns: Array = []


func _ready() -> void:
	theme = UIStyle.build_theme()
	if Game.queue.is_empty():
		Game.new_game()
	_build_scene()
	Sfx.play_bgm()
	_show_day_intro()


# =====================================================================
# Membangun scene
# =====================================================================
func _build_scene() -> void:
	var green := ColorRect.new()
	green.color = UIStyle.PASTEL_MINT
	green.size = Cfg.VIEW
	green.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(green)
	_build_window()
	_build_counter()
	_items_layer = Control.new()
	_items_layer.size = Cfg.VIEW
	_items_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_items_layer)
	_build_hud()
	_shelf = ShelfSlider.new()
	add_child(_shelf)
	_shelf.selection_changed.connect(_on_selection_changed)
	_shelf.drug_info_requested.connect(_show_drug_info)
	_shelf.toggled_open.connect(func(_o: bool) -> void: _update_zoom_hint())
	_build_guide_panel()
	_overlay_layer = Control.new()
	_overlay_layer.size = Cfg.VIEW
	_overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay_layer)


func _tex_rect(path: String, rect: Rect2) -> TextureRect:
	var t := UIStyle.tex(path)
	if t == null:
		return null
	var tr := TextureRect.new()
	tr.texture = t
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.position = rect.position
	tr.size = rect.size
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _panel(parent: Node, rect: Rect2, fill: Color, border_w: int = 3, shadow: bool = false) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", UIStyle.box(fill, UIStyle.DARK_FOREST, border_w, shadow, 0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


func _build_window() -> void:
	var bg := _tex_rect(Cfg.PATH_WINDOW_BG, Cfg.WINDOW_AREA)
	if bg != null:
		add_child(bg)
	else:
		_panel(self, Cfg.WINDOW_AREA, UIStyle.PALE_LIME, 0)
		_panel(self, Cfg.WINDOW_OPENING, UIStyle.SAGE.lightened(0.25), 0)
	_actor = PatientActor.new()
	_actor.position = Cfg.WINDOW_OPENING.position
	_actor.size = Cfg.WINDOW_OPENING.size
	add_child(_actor)
	var fr := _tex_rect(Cfg.PATH_WINDOW_FRAME, Cfg.WINDOW_AREA)
	if fr != null:
		add_child(fr)
	else:
		_panel(self, Rect2(0, 0, 535, 100), UIStyle.SAGE)
		_panel(self, Rect2(0, 100, 95, 370), UIStyle.SAGE)
		_panel(self, Rect2(440, 100, 95, 370), UIStyle.SAGE)
		_panel(self, Rect2(0, 470, 535, 35), UIStyle.SAGE)
	_bubble = SpeechBubble.new()
	_bubble.position = Cfg.BUBBLE_RECT.position
	_bubble.size = Cfg.BUBBLE_RECT.size
	add_child(_bubble)
	_bubble.typing_started.connect(func() -> void: _actor.talk(true))
	_bubble.finished.connect(_on_bubble_finished)


func _build_counter() -> void:
	var t := _tex_rect(Cfg.PATH_COUNTER, Rect2(Vector2.ZERO, Cfg.VIEW))
	if t != null:
		add_child(t)
		return
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([Vector2(0, 505), Vector2(535, 505), Vector2(735, 690), Vector2(735, 720), Vector2(0, 720)])
	poly.color = UIStyle.WOOD
	add_child(poly)
	for y in [560, 615, 670]:
		var edge := 535.0 + (float(y) - 505.0) * 200.0 / 185.0
		var ln := Line2D.new()
		ln.points = PackedVector2Array([Vector2(0, y), Vector2(minf(edge, 735.0), y)])
		ln.width = 3.0
		ln.default_color = Color(UIStyle.DARK_FOREST, 0.35)
		add_child(ln)
	var top := Line2D.new()
	top.points = PackedVector2Array([Vector2(0, 505), Vector2(535, 505), Vector2(735, 690)])
	top.width = 5.0
	top.default_color = UIStyle.DARK_FOREST
	add_child(top)


func _build_hud() -> void:
	_day_label = UIStyle.make_label("", Cfg.DAY_LABEL_RECT, 24, UIStyle.FONT_HEADER, UIStyle.DARK_FOREST)
	add_child(_day_label)
	_meter = SegmentMeter.new()
	_meter.position = Cfg.METER_RECT.position
	_meter.size = Cfg.METER_RECT.size
	_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meter.ratio = float(Game.trust) / 100.0
	add_child(_meter)
	_zoom_hint = UIStyle.make_label(FIRST_HINT, Rect2(Cfg.ZOOM_AREA.position + Vector2(40, 190), Vector2(Cfg.ZOOM_AREA.size.x - 80, 140)),
		24, UIStyle.FONT_BODY, UIStyle.SAGE, HORIZONTAL_ALIGNMENT_CENTER, true)
	_zoom_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_zoom_hint.custom_minimum_size = Vector2(Cfg.ZOOM_AREA.size.x - 80, 140)
	add_child(_zoom_hint)
	_btn_dispense = Button.new()
	_btn_dispense.text = "DISPENSE"
	_btn_dispense.position = Cfg.DISPENSE_RECT.position
	_btn_dispense.size = Cfg.DISPENSE_RECT.size
	var dispense_tex := UIStyle.tex(Cfg.PATH_BTN_DISPENSE)
	if dispense_tex != null:
		UIStyle.style_texture_button(_btn_dispense, dispense_tex)
	else:
		UIStyle.style_button(_btn_dispense, UIStyle.SAGE, UIStyle.SAGE.lightened(0.15), UIStyle.DARK_FOREST, UIStyle.PALE_LIME, UIStyle.FONT_HEADER, 48, 5)
	_btn_dispense.pressed.connect(_submit.bind("DISPENSE"))
	add_child(_btn_dispense)
	_btn_deny = _small_action("TOLAK", Cfg.DENY_RECT, "Tolak permintaan pasien", Cfg.PATH_BTN_DENY)
	_btn_deny.pressed.connect(_submit.bind("DENY"))
	_btn_refer = _small_action("RUJUK", Cfg.REFER_RECT, "Rujuk pasien ke fasilitas yang lebih mampu", Cfg.PATH_BTN_REFER)
	_btn_refer.pressed.connect(_submit.bind("REFER"))
	_update_controls()


func _small_action(txt: String, rect: Rect2, tip: String, tex_path: String = "") -> Button:
	var b := Button.new()
	b.text = txt
	b.position = rect.position
	b.size = rect.size
	b.tooltip_text = tip
	var t := UIStyle.tex(tex_path) if tex_path != "" else null
	if t != null:
		UIStyle.style_texture_button(b, t)
	else:
		UIStyle.style_button(b, UIStyle.KRAFT_TAN, UIStyle.PALE_LIME, UIStyle.SAGE, UIStyle.DARK_FOREST, UIStyle.FONT_HEADER, 20, 3)
	add_child(b)
	return b


func _build_guide_panel() -> void:
	_guide_panel = Panel.new()
	_has_guide_art = UIStyle.tex(Cfg.PATH_GUIDE_FIRST) != null
	if _has_guide_art:
		_guide_panel.position = Vector2(630, 50)
		_guide_panel.size = Vector2(640, 480)
		_guide_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	else:
		_guide_panel.position = Cfg.ZOOM_AREA.position
		_guide_panel.size = Cfg.ZOOM_AREA.size
	_guide_panel.visible = false
	add_child(_guide_panel)
	_guide_tex = TextureRect.new()
	_guide_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_guide_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_guide_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _has_guide_art:
		_guide_tex.position = Vector2.ZERO
		_guide_tex.size = _guide_panel.size
	else:
		_guide_tex.position = Vector2(10, 10)
		_guide_tex.size = Cfg.ZOOM_AREA.size - Vector2(20, 70)
	_guide_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide_panel.add_child(_guide_tex)

	if _has_guide_art:
		var l_pair := _make_guide_page_box(Rect2(58, 86, 222, 324))
		_guide_left_box = l_pair[0]
		_guide_title = l_pair[1]
		_guide_icon = l_pair[2]
		_guide_body = l_pair[3]
		var r_pair := _make_guide_page_box(Rect2(360, 86, 222, 324))
		_guide_right_box = r_pair[0]
		_guide_title_r = r_pair[1]
		_guide_icon_r = r_pair[2]
		_guide_body_r = r_pair[3]

		var toc_rules := _guide_flat_btn(Rect2(375, 138, 160, 40), "Aturan Dasar")
		toc_rules.pressed.connect(func() -> void: _guide_jump(1))
		var toc_drugs := _guide_flat_btn(Rect2(375, 185, 150, 36), "Daftar Obat")
		toc_drugs.pressed.connect(func() -> void: _guide_jump(_guide_drug_start_spread()))
		_guide_toc_btns = [toc_rules, toc_drugs]

		var close := _guide_btn("X", Vector2(582, 20), Vector2(36, 32))
		close.pressed.connect(func() -> void: _guide_panel.visible = false; _update_zoom_hint())
		_guide_btn_prev = _guide_flat_btn(Rect2(25, 420, 65, 55), "Halaman sebelumnya")
		_guide_btn_prev.pressed.connect(_guide_turn.bind(-1))
		_guide_btn_next = _guide_flat_btn(Rect2(550, 420, 65, 55), "Halaman berikutnya")
		_guide_btn_next.pressed.connect(_guide_turn.bind(1))
	else:
		_guide_title = UIStyle.make_label("", Rect2(18, 14, Cfg.ZOOM_AREA.size.x - 90, 40), 28, UIStyle.FONT_HEADER)
		_guide_panel.add_child(_guide_title)
		_guide_body = UIStyle.make_label("", Rect2(18, 62, Cfg.ZOOM_AREA.size.x - 36, Cfg.ZOOM_AREA.size.y - 130), 22, UIStyle.FONT_BODY,
			UIStyle.DARK_FOREST, HORIZONTAL_ALIGNMENT_LEFT, true)
		_guide_panel.add_child(_guide_body)
		var close := _guide_btn("X", Vector2(Cfg.ZOOM_AREA.size.x - 58, 10), Vector2(44, 40))
		close.pressed.connect(func() -> void: _guide_panel.visible = false; _update_zoom_hint())
		var prev := _guide_btn("<", Vector2(18, Cfg.ZOOM_AREA.size.y - 58), Vector2(60, 44))
		prev.pressed.connect(_guide_turn.bind(-1))
		var nxt := _guide_btn(">", Vector2(Cfg.ZOOM_AREA.size.x - 78, Cfg.ZOOM_AREA.size.y - 58), Vector2(60, 44))
		nxt.pressed.connect(_guide_turn.bind(1))


func _make_guide_page_box(rect: Rect2) -> Array:
	var vb := VBoxContainer.new()
	vb.position = rect.position
	vb.size = rect.size
	vb.add_theme_constant_override("separation", 6)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide_panel.add_child(vb)

	var title := Label.new()
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_override("font", UIStyle.font(UIStyle.FONT_HEADER))
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", UIStyle.DARK_FOREST)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(title)

	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(72, 72)
	icon.visible = false
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(icon)

	var body := RichTextLabel.new()
	body.bbcode_enabled = false
	body.fit_content = false
	body.scroll_active = true
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_font_override("normal_font", UIStyle.font(UIStyle.FONT_BODY))
	body.add_theme_font_size_override("normal_font_size", 13)
	body.add_theme_color_override("default_color", UIStyle.DARK_FOREST)
	vb.add_child(body)
	return [vb, title, icon, body]


func _guide_flat_btn(rect: Rect2, tip: String) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.position = rect.position
	b.size = rect.size
	b.tooltip_text = tip
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", UIStyle.box(Color(UIStyle.PALE_LIME, 0.22), UIStyle.DARK_FOREST, 1, false, 0))
	b.add_theme_stylebox_override("pressed", UIStyle.box(Color(UIStyle.PALE_LIME, 0.4), UIStyle.DARK_FOREST, 1, false, 0))
	_guide_panel.add_child(b)
	return b


func _guide_entries() -> Array:
	var entries: Array = []
	var closing: Array = []
	for pg in Game.guide_pages:
		var j: String = pg.get("judul", "")
		if j.begins_with("OBAT YANG"):
			continue
		if j == "CATATAN PENUTUP":
			closing.append({"judul": j, "isi": pg.get("isi", ""), "ikon": ""})
		else:
			entries.append({"judul": j, "isi": pg.get("isi", ""), "ikon": ""})
	for id in Game.drug_order:
		var d: Dictionary = Game.drugs[id]
		entries.append({
			"judul": d["nama"],
			"ikon": d["ikon"],
			"isi": "[%s]\n\n%s\n\nCatatan:\n%s" % [d["kelompok"], d["fungsi"], d["catatan"]],
		})
	entries.append_array(closing)
	return entries


func _guide_drug_start_spread() -> int:
	var rule_count := 0
	for pg in Game.guide_pages:
		var j := str(pg.get("judul", ""))
		if not j.begins_with("OBAT YANG") and j != "CATATAN PENUTUP":
			rule_count += 1
	return 1 + (rule_count / 2)


func _guide_jump(spread: int) -> void:
	var entries := _guide_entries()
	var max_spread := ceili(float(entries.size()) / 2.0)
	_guide_page = clampi(spread, 0, max_spread)
	Sfx.play("paper")
	_render_guide()


func _guide_btn(txt: String, pos: Vector2, sz: Vector2) -> Button:
	var b := Button.new()
	b.text = txt
	b.position = pos
	b.size = sz
	_guide_panel.add_child(b)
	return b


func _open_guide() -> void:
	_guide_page = 0
	_guide_panel.visible = true
	_guide_panel.get_parent().move_child(_guide_panel, _guide_panel.get_parent().get_child_count() - 2)
	_render_guide()
	_update_zoom_hint()
	Sfx.play("paper")


func _guide_turn(dir: int) -> void:
	var n := _guide_entries().size() if _has_guide_art else Game.guide_pages.size()
	if n == 0:
		return
	var max_page := ceili(float(n) / 2.0) if _has_guide_art else n - 1
	_guide_page = clampi(_guide_page + dir, 0, max_page)
	Sfx.play("paper")
	_render_guide()


func _render_guide() -> void:
	if _has_guide_art:
		var entries := _guide_entries()
		var n := entries.size()
		if n == 0:
			return
		var max_spread := ceili(float(n) / 2.0)
		var is_toc := _guide_page == 0
		var is_last := _guide_page >= max_spread
		if is_toc:
			_guide_tex.texture = UIStyle.tex(Cfg.PATH_GUIDE_FIRST)
		elif is_last:
			_guide_tex.texture = UIStyle.tex(Cfg.PATH_GUIDE_LAST)
		else:
			_guide_tex.texture = UIStyle.tex(Cfg.PATH_GUIDE_MID)
		_guide_tex.visible = true
		for b in _guide_toc_btns:
			b.visible = is_toc
		_guide_btn_prev.visible = not is_toc
		_guide_btn_next.visible = not is_last
		_guide_left_box.visible = not is_toc
		_guide_right_box.visible = not is_toc
		if not is_toc:
			var li := (_guide_page - 1) * 2
			var ri := li + 1
			_fill_guide_side(_guide_title, _guide_icon, _guide_body as RichTextLabel, entries[li])
			if ri < n:
				_fill_guide_side(_guide_title_r, _guide_icon_r, _guide_body_r as RichTextLabel, entries[ri])
			else:
				_guide_title_r.text = ""
				_guide_icon_r.visible = false
				(_guide_body_r as RichTextLabel).text = ""
		return

	var n := Game.guide_pages.size()
	if n == 0:
		return

	var pg: Dictionary = Game.guide_pages[_guide_page]
	var img := UIStyle.tex(Cfg.PATH_GUIDE_PAGE % (_guide_page + 1))
	_guide_tex.texture = img
	_guide_tex.visible = img != null
	_guide_title.visible = img == null
	_guide_body.visible = img == null
	_guide_title.text = "%s  (%d/%d)" % [pg["judul"], _guide_page + 1, n]
	(_guide_body as Label).text = pg["isi"]


func _fill_guide_side(title_l: Label, icon_tr: TextureRect, body_rtl: RichTextLabel, entry: Dictionary) -> void:
	title_l.text = entry["judul"]
	var ikon_path: String = entry.get("ikon", "")
	var tex := UIStyle.tex(ikon_path) if ikon_path != "" else null
	icon_tr.texture = tex
	icon_tr.visible = tex != null
	body_rtl.text = entry["isi"]


# =====================================================================
# Alur pasien
# =====================================================================
func _show_day_intro() -> void:
	_busy = true
	_flow += 1
	_clear_items()
	var o := _make_overlay(false)
	var p := _overlay_panel(o, Rect2(290, 150, 700, 380))
	p.add_child(UIStyle.make_label("HARI %d" % (Game.day + 1), Rect2(30, 20, 640, 70), 56, UIStyle.FONT_HEADER))
	var text := UIStyle.make_label(BRIEFINGS[mini(Game.day, BRIEFINGS.size() - 1)], Rect2(30, 100, 640, 170), 26, UIStyle.FONT_BODY,
		UIStyle.DARK_FOREST, HORIZONTAL_ALIGNMENT_LEFT, true)
	p.add_child(text)
	var b := _overlay_button(p, "MULAI SHIFT", Rect2(400, 300, 270, 56))
	b.pressed.connect(_start_shift)
	_refresh_hud()


func _start_shift() -> void:
	_pop_overlay()
	_load_patient()


func _load_patient() -> void:
	_flow += 1
	var my_flow := _flow
	_patient = Game.current_patient()
	_picked.clear()
	_shelf.reset_for_new_patient()
	_shelf.close()
	_busy = true
	_bubble.hide_bubble()
	_guide_panel.visible = false
	_refresh_hud()
	_build_items()
	_update_controls()
	_actor.setup_for(_patient)
	_actor.enter()
	Sfx.play("paper")
	await _actor.arrived
	if my_flow != _flow:
		return
	var note := "Tampak: " + ", ".join(PackedStringArray(_patient["gejala"]))
	_bubble.say(_patient["keluhan_utama"], note)
	_busy = false
	_update_controls()


func _on_bubble_finished() -> void:
	_actor.talk(false)


func _clear_items() -> void:
	for k in _items:
		if is_instance_valid(_items[k]):
			_items[k].queue_free()
	_items.clear()


func _build_items() -> void:
	_clear_items()
	_make_item("vitals", Cfg.PATH_DOC_VITALS, Vector2(124, 96), 1.0, _fill_vitals)
	_make_item("history", Cfg.PATH_DOC_HISTORY, Vector2(154, 106), 1.0, _fill_history)
	if _patient.get("resep") != null:
		_make_item("prescription", Cfg.PATH_DOC_PRESC, Vector2(114, 154), 1.0, _fill_prescription)
	_make_item("book", Cfg.PATH_BOOK, Vector2(42, 28), Cfg.BOOK_DESK_ZOOM, Callable())
	_update_zoom_hint()


func _make_item(kind: String, tex_path: String, native: Vector2, home_zoom: float, filler: Callable) -> void:
	var it := DocItem.new()
	it.setup(kind, UIStyle.tex(tex_path), native)
	it.home_zoom = home_zoom
	it.zoom = home_zoom
	it.home = Cfg.DESK_SLOTS[kind]
	if filler.is_valid():
		filler.call(it)
	it.grabbed.connect(_on_item_grabbed)
	it.dropped.connect(_on_item_dropped)
	it.double_clicked.connect(_on_item_double_clicked)
	_items_layer.add_child(it)
	_items[kind] = it
	it.position = it.home + Vector2(0, 90)
	it.modulate.a = 0.0
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(it, "position", it.home, 0.35)
	tw.tween_property(it, "modulate:a", 1.0, 0.25)


func _fill_history(doc: DocItem) -> void:
	var H := UIStyle.FONT_HEADER
	var B := UIStyle.FONT_BODY
	var DF := UIStyle.DARK_FOREST
	doc.add_text("KARTU RIWAYAT", Rect2(80, 72, 356, 44), H, 26, UIStyle.PALE_LIME)
	doc.add_text(_patient["id"], Rect2(456, 72, 96, 44), UIStyle.FONT_MONO, 22, DF, HORIZONTAL_ALIGNMENT_CENTER)
	var xs := [72.0, 132.0, 312.0]
	var ws := [52.0, 172.0, 232.0]
	var heads := ["WAKTU", "TEMPAT", "CATATAN"]
	for c in 3:
		doc.add_text(heads[c], Rect2(xs[c], 140, ws[c], 26), H, 17, DF)
	var ys := [174.0, 222.0, 270.0, 314.0]
	var hs := [36.0, 36.0, 34.0, 36.0]
	var rows: Array = _patient["riwayat_singkat"]
	for r in mini(rows.size(), 4):
		var row: Dictionary = rows[r]
		var vals := [row["waktu"], row["tempat"], row["catatan"]]
		for c in 3:
			doc.add_text(str(vals[c]), Rect2(xs[c], ys[r], ws[c], hs[r]), B, 23, DF)


func _fill_vitals(doc: DocItem) -> void:
	var DF := UIStyle.DARK_FOREST
	doc.add_text("TANDA VITAL", Rect2(20, 16, 448, 44), UIStyle.FONT_HEADER, 24, UIStyle.PALE_LIME)
	var v: Dictionary = _patient["tanda_vital"]
	var td: Variant = v.get("tekanan_darah")
	var cells := [
		["SUHU", "%.1f °C" % float(v["suhu"]), Vector2(60, 84), Vector2(28, 132)],
		["TD", "--" if td == null else str(td), Vector2(300, 84), Vector2(268, 132)],
		["NADI", str(int(v["nadi"])), Vector2(60, 236), Vector2(28, 284)],
		["SpO2", "%d %%" % int(v["spo2"]), Vector2(300, 236), Vector2(268, 284)],
	]
	for c in cells:
		doc.add_text(c[0], Rect2(c[2], Vector2(164, 36)), UIStyle.FONT_HEADER, 16, DF)
		doc.add_text(c[1], Rect2(c[3], Vector2(192, 64)), UIStyle.FONT_MONO, 34, DF, HORIZONTAL_ALIGNMENT_CENTER)


func _fill_prescription(doc: DocItem) -> void:
	var r: Dictionary = _patient["resep"]
	var DF := UIStyle.DARK_FOREST
	doc.add_text(r["dokter"], Rect2(20, 18, 408, 32), UIStyle.FONT_HEADER, 22, UIStyle.PALE_LIME)
	doc.add_text(r["spesialis"], Rect2(20, 50, 408, 24), UIStyle.FONT_BODY, 18, UIStyle.PALE_LIME)
	doc.add_text("Pasien: " + r["pasien"], Rect2(24, 96, 408, 32), UIStyle.FONT_BODY, 20, DF)
	doc.add_text("Tgl: " + r["tanggal"], Rect2(24, 144, 408, 32), UIStyle.FONT_MONO, 18, DF)
	var obat: Array = r["obat"]
	for i in mini(obat.size(), 6):
		doc.add_text(str(obat[i]), Rect2(72, 220 + 40 * i, 352, 36), UIStyle.FONT_BODY, 22, DF)
	doc.add_text(r["ttd"], Rect2(24, 524, 208, 36), UIStyle.FONT_HEADER, 20, DF)
	doc.add_text(r["stempel"], Rect2(312, 508, 76, 36), UIStyle.FONT_MONO, 12, DF, HORIZONTAL_ALIGNMENT_CENTER)


# =====================================================================
# Seret dan perbesar
# =====================================================================
func _on_item_grabbed(_it: DocItem) -> void:
	Sfx.play("paper")


func _on_item_dropped(it: DocItem, mouse: Vector2) -> void:
	if it.kind == "book":
		if Cfg.ZOOM_AREA.has_point(mouse):
			_open_guide()
		_send_home(it)
		return
	if Cfg.ZOOM_AREA.has_point(mouse):
		_enlarge(it, mouse)
	else:
		_send_home(it)


func _on_item_double_clicked(it: DocItem) -> void:
	if it.kind == "book":
		_open_guide()
	elif it.is_large:
		_send_home(it)
	else:
		_enlarge(it, Cfg.ZOOM_AREA.get_center())


func _enlarge(it: DocItem, mouse: Vector2) -> void:
	it.is_large = true
	var sz := it.base_size * Cfg.DOC_ZOOM
	var pos := mouse - sz * 0.5
	var a := Cfg.ZOOM_AREA
	pos.x = clampf(pos.x, a.position.x, maxf(a.position.x, a.end.x - sz.x))
	pos.y = clampf(pos.y, a.position.y, maxf(a.position.y, a.end.y - sz.y))
	it.animate_to(pos, Cfg.DOC_ZOOM)
	_update_zoom_hint()


func _send_home(it: DocItem) -> void:
	it.is_large = false
	it.animate_to(it.home, it.home_zoom)
	await get_tree().create_timer(0.25).timeout
	_update_zoom_hint()


func _update_zoom_hint() -> void:
	var any_large := _guide_panel.visible
	for k in _items:
		if is_instance_valid(_items[k]) and _items[k].is_large:
			any_large = true
	_zoom_hint.visible = not any_large and not _shelf.is_open


# =====================================================================
# Pemilihan obat dan keputusan
# =====================================================================
func _on_selection_changed(p: Array) -> void:
	_picked = p
	_update_controls()


func _update_controls() -> void:
	if _btn_dispense == null:
		return
	_btn_dispense.disabled = _busy or _picked.is_empty()
	_btn_deny.disabled = _busy
	_btn_refer.disabled = _busy


func _refresh_hud() -> void:
	_day_label.text = "HARI %d/%d\nPASIEN %d/%d" % [Game.day + 1, Game.DAYS.size(), mini(Game.queue_pos + 1, Game.queue.size()), Game.queue.size()]
	_meter.animate_to(float(Game.trust) / 100.0)


func _submit(action: String) -> void:
	if _busy:
		return
	_busy = true
	_update_controls()
	_shelf.locked = true
	_shelf.close()
	_bubble.hide_bubble()
	var res := Game.submit(_patient, action, _picked)
	Sfx.play("dispense")
	_refresh_hud()
	await get_tree().create_timer(0.35).timeout
	_show_feedback(res)


func _on_feedback_continue() -> void:
	_pop_overlay()
	_flow += 1
	_actor.leave()
	await _actor.departed
	_clear_items()
	if Game.trust <= 0:
		_show_day_summary(true)
	elif Game.advance():
		_load_patient()
	else:
		_show_day_summary(false)


# =====================================================================
# Overlay
# =====================================================================
func _make_overlay(closable: bool) -> Control:
	var o := Control.new()
	o.size = Cfg.VIEW
	o.mouse_filter = Control.MOUSE_FILTER_STOP
	o.set_meta("closable", closable)
	var dim := ColorRect.new()
	dim.color = Color(UIStyle.DARK_FOREST, 0.72)
	dim.size = Cfg.VIEW
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	o.add_child(dim)
	_overlay_layer.add_child(o)
	return o


func _overlay_panel(o: Control, rect: Rect2) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	o.add_child(p)
	return p


func _overlay_button(parent: Control, txt: String, rect: Rect2) -> Button:
	var b := Button.new()
	b.text = txt
	b.position = rect.position
	b.size = rect.size
	b.add_theme_font_size_override("font_size", 26)
	parent.add_child(b)
	return b


func _pop_overlay() -> void:
	var n := _overlay_layer.get_child_count()
	if n > 0:
		var last := _overlay_layer.get_child(n - 1)
		_overlay_layer.remove_child(last)
		last.queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		var n := _overlay_layer.get_child_count()
		if n > 0 and _overlay_layer.get_child(n - 1).get_meta("closable", false):
			_pop_overlay()
		elif _guide_panel.visible:
			_guide_panel.visible = false
			_update_zoom_hint()
		elif _shelf.is_open:
			_shelf.close()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_S and not _busy:
		_shelf.toggle()


func _show_feedback(res: Dictionary) -> void:
	var result: String = res["result"]
	Sfx.play(RESULT_SFX[result])
	var col := {"benar": UIStyle.CLOVER, "sebagian": UIStyle.AMBER, "salah": UIStyle.RED, "berbahaya": UIStyle.RED}[result] as Color
	var txt_col := UIStyle.DARK_FOREST if result == "sebagian" else UIStyle.PALE_LIME
	var o := _make_overlay(false)
	var p := _overlay_panel(o, Rect2(240, 70, 800, 580))
	var stamp := Panel.new()
	stamp.position = Vector2(40, 40)
	stamp.size = Vector2(400, 100)
	stamp.add_theme_stylebox_override("panel", UIStyle.box(col, UIStyle.DARK_FOREST, 5, false, 0))
	stamp.pivot_offset = stamp.size * 0.5
	stamp.rotation_degrees = -4.0
	p.add_child(stamp)
	stamp.add_child(UIStyle.make_label(RESULT_NAMES[result], Rect2(Vector2.ZERO, stamp.size), 50, UIStyle.FONT_HEADER, txt_col, HORIZONTAL_ALIGNMENT_CENTER))
	stamp.scale = Vector2(1.7, 1.7)
	create_tween().tween_property(stamp, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var delta: int = res["delta"]
	p.add_child(UIStyle.make_label("KEPERCAYAAN %s%d" % ["+" if delta >= 0 else "", delta], Rect2(470, 56, 300, 60), 28, UIStyle.FONT_MONO,
		UIStyle.DARK_FOREST, HORIZONTAL_ALIGNMENT_CENTER))
	p.add_child(UIStyle.make_label(res["text"], Rect2(40, 170, 720, 170), 27, UIStyle.FONT_BODY, UIStyle.DARK_FOREST, HORIZONTAL_ALIGNMENT_LEFT, true))
	p.add_child(UIStyle.make_label("PELAJARAN", Rect2(40, 350, 300, 36), 24, UIStyle.FONT_HEADER))
	p.add_child(UIStyle.make_label(res["lesson"], Rect2(40, 390, 720, 110), 24, UIStyle.FONT_BODY, UIStyle.DARK_FOREST, HORIZONTAL_ALIGNMENT_LEFT, true))
	var b := _overlay_button(p, "LANJUT", Rect2(500, 506, 260, 56))
	b.pressed.connect(_on_feedback_continue)


func _show_day_summary(trust_out: bool) -> void:
	Sfx.play("dayend")
	var o := _make_overlay(false)
	var p := _overlay_panel(o, Rect2(240, 60, 800, 600))
	var title := "HARI %d SELESAI" % (Game.day + 1)
	if trust_out:
		title = "KLINIK DITUTUP SEMENTARA"
	p.add_child(UIStyle.make_label(title, Rect2(30, 20, 740, 64), 44, UIStyle.FONT_HEADER))
	var t: Dictionary = Game.day_tally
	var lines := "BENAR       %d\nSEBAGIAN    %d\nSALAH       %d\nBERBAHAYA   %d\n\nKEPERCAYAAN %d / 100" % [t["benar"], t["sebagian"], t["salah"], t["berbahaya"], Game.trust]
	p.add_child(UIStyle.make_label(lines, Rect2(30, 100, 740, 220), 30, UIStyle.FONT_MONO, UIStyle.DARK_FOREST, HORIZONTAL_ALIGNMENT_LEFT, true))
	if trust_out:
		p.add_child(UIStyle.make_label("Warga kehilangan kepercayaan pada klinik ini. Pelajari catatan di bawah dan coba lagi.", Rect2(30, 330, 740, 70), 24,
			UIStyle.FONT_BODY, UIStyle.RED, HORIZONTAL_ALIGNMENT_LEFT, true))
	p.add_child(UIStyle.make_label("YANG PERLU DIINGAT", Rect2(30, 400, 400, 36), 22, UIStyle.FONT_HEADER))
	p.add_child(UIStyle.make_label(Game.day_lesson(), Rect2(30, 438, 740, 90), 24, UIStyle.FONT_BODY, UIStyle.DARK_FOREST, HORIZONTAL_ALIGNMENT_LEFT, true))
	var final := trust_out or not Game.has_next_day()
	var b := _overlay_button(p, "LIHAT LAPORAN" if final else "LANJUT KE HARI %d" % (Game.day + 2), Rect2(440, 530, 330, 56))
	b.pressed.connect(_on_summary_continue.bind(final))


func _on_summary_continue(final: bool) -> void:
	_pop_overlay()
	if final:
		_show_report()
	else:
		Game.start_next_day()
		_show_day_intro()


func _show_report() -> void:
	var o := _make_overlay(false)
	var p := _overlay_panel(o, Rect2(240, 50, 800, 620))
	p.add_child(UIStyle.make_label("LAPORAN AKHIR", Rect2(30, 20, 740, 64), 48, UIStyle.FONT_HEADER))
	var t: Dictionary = Game.totals
	var score := Game.literacy_score()
	var lines := "BENAR       %d\nSEBAGIAN    %d\nSALAH       %d\nBERBAHAYA   %d\n\nKEPERCAYAAN %d / 100\nSKOR LITERASI KESEHATAN  %d" % [t["benar"], t["sebagian"], t["salah"], t["berbahaya"], Game.trust, score]
	p.add_child(UIStyle.make_label(lines, Rect2(30, 100, 740, 240), 28, UIStyle.FONT_MONO, UIStyle.DARK_FOREST, HORIZONTAL_ALIGNMENT_LEFT, true))
	var verdict := "Klinik ini kembali dipercaya warga. Keputusan Anda cermat dan tidak menghakimi."
	if Game.trust <= 0:
		verdict = "Klinik ditutup sementara. Baca lagi buku panduan, lalu coba kembali."
	elif score < 60:
		verdict = "Klinik bertahan, tetapi masih banyak keputusan yang perlu diperbaiki. Perhatikan riwayat dan tanda vital."
	elif score < 85:
		verdict = "Cukup baik. Beberapa kasus abu-abu masih perlu dicermati."
	p.add_child(UIStyle.make_label(verdict, Rect2(30, 350, 740, 120), 26, UIStyle.FONT_BODY, UIStyle.DARK_FOREST, HORIZONTAL_ALIGNMENT_LEFT, true))
	p.add_child(UIStyle.make_label("Game ini adalah simulasi edukasi, bukan panduan medis.", Rect2(30, 478, 740, 36), 20, UIStyle.FONT_BODY, UIStyle.SAGE))
	var again := _overlay_button(p, "MAIN LAGI", Rect2(30, 530, 280, 56))
	again.pressed.connect(func() -> void:
		Game.new_game()
		get_tree().reload_current_scene())
	var menu := _overlay_button(p, "MENU UTAMA", Rect2(490, 530, 280, 56))
	menu.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))


func _show_drug_info(id: String) -> void:
	var d: Dictionary = Game.drugs[id]
	var o := _make_overlay(true)
	var p := _overlay_panel(o, Rect2(340, 120, 600, 480))
	p.add_child(UIStyle.make_label(d["nama"], Rect2(30, 20, 540, 56), 40, UIStyle.FONT_HEADER))
	p.add_child(UIStyle.make_label(d["kelompok"], Rect2(30, 76, 540, 30), 20, UIStyle.FONT_MONO, UIStyle.SAGE))
	p.add_child(UIStyle.make_label("FUNGSI", Rect2(30, 120, 300, 30), 20, UIStyle.FONT_HEADER))
	p.add_child(UIStyle.make_label(d["fungsi"], Rect2(30, 150, 540, 80), 24, UIStyle.FONT_BODY, UIStyle.DARK_FOREST, HORIZONTAL_ALIGNMENT_LEFT, true))
	p.add_child(UIStyle.make_label("CATATAN", Rect2(30, 236, 300, 30), 20, UIStyle.FONT_HEADER))
	p.add_child(UIStyle.make_label(d["catatan"], Rect2(30, 266, 540, 100), 24, UIStyle.FONT_BODY, UIStyle.DARK_FOREST, HORIZONTAL_ALIGNMENT_LEFT, true))
	var url: String = d["url"]
	if url != "":
		var src := _overlay_button(p, "BUKA SUMBER", Rect2(30, 400, 240, 48))
		src.pressed.connect(func() -> void: OS.shell_open(url))
	else:
		p.add_child(UIStyle.make_label("Sumber belum ditambahkan.", Rect2(30, 404, 300, 40), 20, UIStyle.FONT_BODY, UIStyle.SAGE))
	var close := _overlay_button(p, "TUTUP", Rect2(380, 400, 190, 48))
	close.pressed.connect(_pop_overlay)
