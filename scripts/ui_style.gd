class_name UIStyle
extends RefCounted
## Palet resmi, font, dan helper gaya UI.

const DARK_FOREST := Color("1F3A2B")
const SAGE := Color("728C5A")
const PALE_LIME := Color("EAF1B1")
const PASTEL_MINT := Color("A3C9A8")
const KRAFT_TAN := Color("D9C9A3")
const CLOVER := Color("4C9A5B")
const AMBER := Color("E5A93C")
const RED := Color("B23A34")
const WOOD := Color("9A6E43")   # hanya untuk placeholder meja kayu

const FONT_HEADER := "res://Asset/Fonts/SpecialElite-Regular.ttf"
const FONT_BODY := "res://Asset/Fonts/VT323-Regular.ttf"
const FONT_BODY_BOLD := "res://Asset/Fonts/VT323-Regular.ttf"
const FONT_MONO := "res://Asset/Fonts/XanhMono-Regular.ttf"

static var _font_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}


static func font(path: String) -> Font:
    if _font_cache.has(path):
        return _font_cache[path]
    var f: Font = null
    if ResourceLoader.exists(path):
        f = load(path) as Font
    if f == null:
        f = ThemeDB.fallback_font
    _font_cache[path] = f
    return f


static func tex(path: String) -> Texture2D:
    if _tex_cache.has(path):
        return _tex_cache[path]
    var t: Texture2D = null
    if ResourceLoader.exists(path):
        t = load(path) as Texture2D
    _tex_cache[path] = t
    return t


static func box(bg: Color, border: Color = DARK_FOREST, border_w: int = 2, shadow: bool = false, margin: int = 8) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = bg
    s.border_color = border
    s.set_border_width_all(border_w)
    s.set_corner_radius_all(0)
    s.anti_aliasing = false
    if shadow:
        s.shadow_color = DARK_FOREST
        s.shadow_offset = Vector2(4, 4)
        s.shadow_size = 1
    s.set_content_margin_all(margin)
    return s


static func make_label(text: String, rect: Rect2, size: int = 24, font_path: String = FONT_BODY,
        color: Color = DARK_FOREST, align: int = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = false) -> Label:
    var l := Label.new()
    # Urutan penting: wrap/clip diatur dulu agar ukuran minimum tidak memaksa label melebar.
    if wrap:
        l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    else:
        l.clip_text = true
    l.add_theme_font_override("font", font(font_path))
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
    l.horizontal_alignment = align as HorizontalAlignment
    l.vertical_alignment = VERTICAL_ALIGNMENT_TOP if wrap else VERTICAL_ALIGNMENT_CENTER
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    l.custom_minimum_size = Vector2(rect.size.x, 0.0) if wrap else Vector2.ZERO
    l.text = text
    l.position = rect.position
    l.size = rect.size
    return l


static func style_button(b: Button, fill: Color, hover: Color, pressed: Color, text_color: Color,
        font_path: String = FONT_HEADER, size: int = 24, border_w: int = 3) -> void:
    b.add_theme_stylebox_override("normal", box(fill, DARK_FOREST, border_w, true, 6))
    b.add_theme_stylebox_override("hover", box(hover, DARK_FOREST, border_w, true, 6))
    b.add_theme_stylebox_override("pressed", box(pressed, DARK_FOREST, border_w, false, 6))
    b.add_theme_stylebox_override("disabled", box(fill.darkened(0.25), SAGE, border_w, false, 6))
    b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    b.add_theme_font_override("font", font(font_path))
    b.add_theme_font_size_override("font_size", size)
    b.add_theme_color_override("font_color", text_color)
    b.add_theme_color_override("font_hover_color", text_color)
    b.add_theme_color_override("font_pressed_color", text_color)
    b.add_theme_color_override("font_disabled_color", text_color.darkened(0.45))


static func style_texture_button(b: Button, t: Texture2D) -> void:
    b.text = ""
    b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    for state in [["normal", Color.WHITE], ["hover", Color(1.12, 1.12, 1.12)], ["pressed", Color(0.82, 0.82, 0.82)], ["disabled", Color(0.55, 0.55, 0.55, 0.85)]]:
        var sb := StyleBoxTexture.new()
        sb.texture = t
        sb.modulate_color = state[1]
        b.add_theme_stylebox_override(state[0], sb)
    b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


static func build_theme() -> Theme:
    var t := Theme.new()
    t.default_font = font(FONT_BODY)
    t.default_font_size = 22
    t.set_color("font_color", "Label", DARK_FOREST)
    t.set_font("font", "Label", font(FONT_BODY))
    t.set_stylebox("normal", "Button", box(KRAFT_TAN, DARK_FOREST, 2, true))
    t.set_stylebox("hover", "Button", box(PALE_LIME, DARK_FOREST, 2, true))
    t.set_stylebox("pressed", "Button", box(SAGE, DARK_FOREST, 2, false))
    t.set_stylebox("hover_pressed", "Button", box(SAGE, DARK_FOREST, 2, false))
    t.set_stylebox("disabled", "Button", box(PASTEL_MINT, SAGE, 2, false))
    t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
    t.set_font("font", "Button", font(FONT_HEADER))
    t.set_font_size("font_size", "Button", 22)
    t.set_color("font_color", "Button", DARK_FOREST)
    t.set_color("font_hover_color", "Button", DARK_FOREST)
    t.set_color("font_pressed_color", "Button", PALE_LIME)
    t.set_color("font_hover_pressed_color", "Button", PALE_LIME)
    t.set_color("font_disabled_color", "Button", SAGE)
    t.set_stylebox("panel", "Panel", box(KRAFT_TAN, DARK_FOREST, 2, true, 12))
    t.set_stylebox("panel", "TooltipPanel", box(PALE_LIME, DARK_FOREST, 2, false, 6))
    t.set_color("font_color", "TooltipLabel", DARK_FOREST)
    t.set_font("font", "TooltipLabel", font(FONT_BODY))
    t.set_font_size("font_size", "TooltipLabel", 18)
    return t
