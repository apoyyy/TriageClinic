class_name PatientActor
extends Control
## Pasien di balik jendela: masuk dari luar, idle/talk, lalu pergi.
## Memakai sprite sheet bila ada (res://Asset/patients/pat_<ID>_sheet.png),
## kalau tidak memakai potret diam dengan animasi goyang sederhana.

signal arrived
signal departed

var _node: CanvasItem            # TextureRect (diam) atau AnimatedSprite2D (sheet)
var _anim: AnimatedSprite2D
var _vis_size := Vector2(96, 96)
var _move_tween: Tween
var _bob_tween: Tween
var _stand_x := 0.0              # x tengah di koordinat lokal


func _ready() -> void:
    clip_contents = true
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _stand_x = Cfg.PATIENT_STAND_X - Cfg.WINDOW_OPENING.position.x


func setup_for(p: Dictionary) -> void:
    _stop_tweens()
    if _node != null:
        _node.queue_free()
        _node = null
        _anim = null
    var pid: String = p["id"]
    var sheet := UIStyle.tex(Cfg.PATH_PATIENT_SHEET % pid)
    if sheet != null and _build_from_sheet(sheet, pid):
        pass
    else:
        _build_static(pid)
    _set_x(size.x + _vis_size.x * 0.5 + 40.0)


func _build_static(pid: String) -> void:
    var t := UIStyle.tex(Cfg.PATH_PATIENT_STATIC % pid)
    var tr := TextureRect.new()
    tr.texture = t
    tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    tr.stretch_mode = TextureRect.STRETCH_SCALE
    tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var s := t.get_size() if t != null else Vector2(96, 96)
    _vis_size = s * Cfg.PATIENT_SCALE
    tr.size = _vis_size
    add_child(tr)
    _node = tr


func _anim_config(pid: String) -> Dictionary:
    var txt := FileAccess.get_file_as_string(Cfg.PATH_ANIM_CONFIG)
    var cfg: Variant = JSON.parse_string(txt) if txt != "" else null
    var base := {"frame_size": [96, 96], "anims": {"idle": {"row": 0, "frames": 4, "fps": 4, "loop": true}}}
    if cfg == null:
        return base
    var out: Dictionary = cfg.get("default", base)
    var ov: Dictionary = cfg.get("overrides", {})
    if ov.has(pid):
        out = ov[pid]
    return out


func _build_from_sheet(sheet: Texture2D, pid: String) -> bool:
    var cfg := _anim_config(pid)
    var fs: Array = cfg.get("frame_size", [96, 96])
    var fw := int(fs[0])
    var fh := int(fs[1])
    var scale_f := float(cfg.get("scale", Cfg.PATIENT_SCALE))
    var sf := SpriteFrames.new()
    if sf.has_animation("default"):
        sf.remove_animation("default")
    var anims: Dictionary = cfg.get("anims", {})
    var atlas_cache: Dictionary = {}
    var made := 0
    for an in anims:
        var a: Dictionary = anims[an]
        var row := int(a.get("row", 0))
        # "frames": angka N (kolom 0..N-1) atau daftar indeks kolom, mis. [0,0,0,1] untuk menahan frame
        var seq: Array = []
        var fr: Variant = a.get("frames", 1)
        if fr is Array:
            for v in fr:
                seq.append(int(v))
        else:
            for i in int(fr):
                seq.append(i)
        sf.add_animation(an)
        sf.set_animation_speed(an, float(a.get("fps", 6)))
        sf.set_animation_loop(an, bool(a.get("loop", true)))
        var added := 0
        for col in seq:
            var region := Rect2(col * fw, row * fh, fw, fh)
            if region.position.x < 0 or region.end.x > sheet.get_width() or region.end.y > sheet.get_height():
                continue
            var key := "%d_%d" % [row, col]
            if not atlas_cache.has(key):
                var at := AtlasTexture.new()
                at.atlas = sheet
                at.region = region
                atlas_cache[key] = at
            sf.add_frame(an, atlas_cache[key])
            added += 1
        if added == 0:
            sf.remove_animation(an)
        else:
            made += 1
    if made == 0 or not sf.has_animation("idle"):
        return false
    var spr := AnimatedSprite2D.new()
    spr.sprite_frames = sf
    spr.centered = false
    spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    spr.scale = Vector2.ONE * scale_f
    _vis_size = Vector2(fw, fh) * scale_f
    add_child(spr)
    _node = spr
    _anim = spr
    spr.play("idle")
    return true


func _set_x(x_center: float) -> void:
    if _node == null:
        return
    _node.position = Vector2(x_center - _vis_size.x * 0.5, _node.position.y)


func _place_feet() -> void:
    if _node != null:
        _node.position.y = size.y - _vis_size.y


func _play(anim_name: String) -> void:
    if _anim == null:
        return
    var n := anim_name if _anim.sprite_frames.has_animation(anim_name) else "idle"
    if _anim.animation != n or not _anim.is_playing():
        _anim.play(n)


func _bob(on: bool, amount: float = 5.0, period: float = 0.22) -> void:
    if _bob_tween != null:
        _bob_tween.kill()
    if _node == null:
        return
    _place_feet()
    if not on:
        return
    if _anim != null and _anim.sprite_frames.has_animation("walk"):
        return
    var base := size.y - _vis_size.y
    _bob_tween = create_tween().set_loops()
    _bob_tween.tween_property(_node, "position:y", base - amount, period)
    _bob_tween.tween_property(_node, "position:y", base, period)


func _stop_tweens() -> void:
    if _move_tween != null:
        _move_tween.kill()
    if _bob_tween != null:
        _bob_tween.kill()


func enter(dur: float = Cfg.PATIENT_ENTER_TIME) -> void:
    if _node == null:
        arrived.emit()
        return
    _place_feet()
    _play("walk")
    _bob(true)
    _stop_move()
    _move_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    _move_tween.tween_method(_set_x, size.x + _vis_size.x * 0.5 + 40.0, _stand_x, dur)
    _move_tween.tween_callback(_on_arrived)


func _stop_move() -> void:
    if _move_tween != null:
        _move_tween.kill()


func _on_arrived() -> void:
    _bob(false)
    _play("idle")
    arrived.emit()


func talk(on: bool) -> void:
    _play("talk" if on else "idle")


func leave(dur: float = Cfg.PATIENT_LEAVE_TIME) -> void:
    if _node == null:
        departed.emit()
        return
    _play("walk")
    _bob(true)
    _stop_move()
    _move_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
    _move_tween.tween_method(_set_x, _stand_x, -_vis_size.x * 0.5 - 40.0, dur)
    _move_tween.tween_callback(_on_departed)


func _on_departed() -> void:
    _bob(false)
    departed.emit()
