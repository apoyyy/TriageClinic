class_name SegmentMeter
extends Control
## Meter kepercayaan bersegmen (ikon hati di kiri, tanda seru di kanan), seperti di mockup.

@export var segments: int = 10

var ratio: float = 1.0:
    set(v):
        ratio = clampf(v, 0.0, 1.0)
        queue_redraw()

const HEART := [".##.##.", "#######", "#######", ".#####.", "..###..", "...#...", "......."]
const BANG := [".#.", ".#.", ".#.", ".#.", ".#.", "...", ".#."]


func animate_to(target: float, dur: float = 0.45) -> void:
    var tw := create_tween()
    tw.tween_property(self, "ratio", clampf(target, 0.0, 1.0), dur)


func _draw_icon(pattern: Array, origin: Vector2, px: float, col: Color) -> void:
    for r in pattern.size():
        var row: String = pattern[r]
        for c in row.length():
            if row[c] == "#":
                draw_rect(Rect2(origin + Vector2(c, r) * px, Vector2(px, px)), col)


func _draw() -> void:
    var r := Rect2(Vector2.ZERO, size)
    draw_rect(Rect2(Vector2(4, 4), size), UIStyle.DARK_FOREST)          # bayangan keras
    draw_rect(r, UIStyle.DARK_FOREST)
    draw_rect(r.grow(-3), UIStyle.SAGE)
    draw_rect(r.grow(-6), UIStyle.DARK_FOREST)
    var icon_px := 3.0
    var left_w := 7.0 * icon_px + 12.0
    var right_w := 3.0 * icon_px + 12.0
    _draw_icon(HEART, Vector2(10, (size.y - 7.0 * icon_px) / 2.0), icon_px, UIStyle.PASTEL_MINT)
    _draw_icon(BANG, Vector2(size.x - right_w + 4, (size.y - 7.0 * icon_px) / 2.0), icon_px, UIStyle.PASTEL_MINT)
    var inner := Rect2(Vector2(left_w + 4, 12), Vector2(size.x - left_w - right_w - 8, size.y - 24))
    var gap := 3.0
    var seg_w := (inner.size.x - gap * (segments - 1)) / segments
    var lit := ceili(ratio * segments - 0.0001)
    var col := UIStyle.PALE_LIME
    if ratio < 0.25:
        col = UIStyle.RED
    elif ratio < 0.5:
        col = UIStyle.AMBER
    for i in segments:
        var sr := Rect2(inner.position + Vector2(i * (seg_w + gap), 0), Vector2(seg_w, inner.size.y))
        if i < lit:
            draw_rect(sr, col)
            draw_rect(Rect2(sr.position, Vector2(sr.size.x, 3)), col.lightened(0.35))
        else:
            draw_rect(sr, UIStyle.DARK_FOREST.lightened(0.12))
