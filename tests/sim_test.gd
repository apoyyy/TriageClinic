extends SceneTree
## Tes otomatis: jalankan dengan
##   godot --headless --path . -s res://tests/sim_test.gd

var fails := 0


func check(cond: bool, msg: String) -> void:
    if cond:
        print("ok   ", msg)
    else:
        fails += 1
        print("FAIL ", msg)


func _initialize() -> void:
    _run()


func _run() -> void:
    await process_frame
    var game: Node = root.get_node("Game")
    check(game.patients.size() == 10, "10 pasien termuat")
    check(game.drugs.size() == 13, "13 obat termuat")
    check(game.guide_pages.size() == 10, "10 halaman buku termuat")

    # --- aturan penilaian --------------------------------------------------
    var cases := [
        ["P01", "DISPENSE", ["drug_paracetamol"], "benar"],
        ["P01", "DENY", [], "salah"],
        ["P01", "REFER", [], "salah"],
        ["P01", "DISPENSE", ["drug_antibiotic"], "salah"],
        ["P02", "DISPENSE", ["drug_ors", "drug_zinc"], "benar"],
        ["P02", "DISPENSE", ["drug_ors"], "sebagian"],
        ["P03", "DISPENSE", ["drug_amlodipine"], "benar"],
        ["P03", "DENY", [], "salah"],
        ["P04", "DISPENSE", ["drug_cetirizine"], "benar"],
        ["P05", "REFER", [], "benar"],
        ["P05", "DISPENSE", ["drug_dyspnea_relief"], "berbahaya"],
        ["P05", "DENY", [], "berbahaya"],
        ["P06", "DISPENSE", ["drug_symptomatic"], "benar"],
        ["P06", "DISPENSE", ["drug_antibiotic"], "salah"],
        ["P06", "DENY", [], "sebagian"],
        ["P07", "DENY", [], "benar"],
        ["P07", "DISPENSE", ["drug_cough_syrup_bulk"], "salah"],
        ["P08", "DENY", [], "benar"],
        ["P08", "DISPENSE", ["drug_sedative_strong"], "berbahaya"],
        ["P09", "DISPENSE", ["drug_clonazepam"], "benar"],
        ["P09", "DENY", [], "berbahaya"],
        ["P10", "DISPENSE", ["drug_painkiller_nonopioid"], "benar"],
        ["P10", "DISPENSE", ["drug_tramadol"], "berbahaya"],
        ["P10", "DENY", [], "sebagian"],
    ]
    for c in cases:
        var r: Dictionary = game.evaluate(game.patients[c[0]], c[1], c[2])
        check(r["result"] == c[3], "%s %s %s -> %s (dapat %s)" % [c[0], c[1], str(c[2]), c[3], r["result"]])

    # --- loader sprite sheet -------------------------------------------------
    var actor := PatientActor.new()
    actor.size = Cfg.WINDOW_OPENING.size
    root.add_child(actor)
    await process_frame
    actor.setup_for({"id": "P01"})
    check(actor._anim != null, "sprite sheet dikenali (AnimatedSprite2D)")
    if actor._anim != null:
        check(actor._anim.sprite_frames.has_animation("talk"), "animasi talk dibuat dari sheet")
        check(not actor._anim.sprite_frames.has_animation("walk"), "tanpa walk -> fallback goyang")
        check(actor._anim.sprite_frames.get_frame_count("idle") == 7, "idle: 7 langkah (kedip sesekali)")
        check(actor._anim.sprite_frames.get_frame_count("talk") == 6, "talk: 6 langkah")
        check(actor._vis_size == Vector2(224, 230), "ukuran frame 224x230 (skala 1.0)")
    actor.enter(0.2)
    await actor.arrived
    check(true, "aktor sheet tiba")
    actor.queue_free()

    # --- scene gameplay ------------------------------------------------------
    game.new_game()
    var scene: Control = load("res://scenes/clinic.tscn").instantiate()
    root.add_child(scene)
    await process_frame
    check(scene._overlay_layer.get_child_count() == 1, "intro hari 1 tampil")
    scene._start_shift()

    var plan := {
        "P01": ["DISPENSE", ["drug_paracetamol"]],
        "P02": ["DISPENSE", ["drug_ors", "drug_zinc"]],
        "P03": ["DISPENSE", ["drug_amlodipine"]],
        "P04": ["DISPENSE", ["drug_cetirizine"]],
        "P05": ["REFER", []],
        "P06": ["DISPENSE", ["drug_symptomatic"]],
        "P07": ["DENY", []],
        "P08": ["DENY", []],
        "P09": ["DISPENSE", ["drug_clonazepam"]],
        "P10": ["DISPENSE", ["drug_painkiller_nonopioid"]],
    }
    var done := 0
    while done < 10:
        await scene._actor.arrived
        await process_frame
        var pid: String = scene._patient["id"]
        check(not scene._busy, "%s: input terbuka setelah pasien tiba" % pid)
        check(scene._bubble.visible, "%s: bubble tampil" % pid)
        await create_timer(0.3).timeout
        check(scene._bubble.is_typing(), "%s: teks berjalan aktif" % pid)
        scene._bubble.complete()
        check(not scene._bubble.is_typing(), "%s: teks berjalan bisa dilewati" % pid)
        check(scene._items.has("history") and scene._items.has("vitals") and scene._items.has("book"), "%s: dokumen di meja" % pid)
        check(scene._items.has("prescription") == (pid == "P09"), "%s: resep hanya untuk P09" % pid)
        if done == 0:
            # seret ke area hijau -> membesar; lalu kembali
            var h: DocItem = scene._items["history"]
            scene._on_item_dropped(h, Vector2(1000, 300))
            await create_timer(0.4).timeout
            check(h.is_large and absf(h.size.x - h.base_size.x * Cfg.DOC_ZOOM) < 1.0, "history membesar 3x")
            check(h.get_child_count() > 1 and (h.get_child(1) as Label).visible, "teks dokumen terlihat saat membesar")
            check(Cfg.ZOOM_AREA.encloses(Rect2(h.position, h.size)), "dokumen besar berada dalam area hijau")
            scene._on_item_dropped(h, Vector2(300, 600))
            await create_timer(0.4).timeout
            check(not h.is_large and h.position.distance_to(h.home) < 1.0, "history kembali ke meja")
            # rak
            scene._shelf.open()
            await create_timer(0.6).timeout
            check(absf(scene._shelf.position.x - Cfg.SHELF_OPEN_X) < 1.0, "rak terbuka")
            check(scene._btn_dispense.disabled, "DISPENSE nonaktif sebelum obat dipilih")
            scene._shelf._on_slot_pressed("drug_paracetamol")
            check(not scene._btn_dispense.disabled, "DISPENSE aktif setelah obat dipilih")
            scene._shelf._on_slot_pressed("drug_ors")
            scene._shelf._on_slot_pressed("drug_zinc")
            check(scene._shelf.picked.size() == 2, "maksimal 2 obat")
            scene._shelf.clear_selection()
            check(scene._btn_dispense.disabled, "kosongkan pilihan menonaktifkan DISPENSE")
            scene._open_guide()
            check(scene._guide_panel.visible, "buku panduan terbuka")
            scene._guide_turn(1)
            check(scene._guide_page == 1, "halaman buku berpindah")
            scene._guide_panel.visible = false
            scene._shelf.close()
            await create_timer(0.5).timeout
        var act: Array = plan[pid]
        if act[0] == "DISPENSE":
            scene._shelf.select_ids(act[1])
        scene._submit(act[0])
        await create_timer(0.7).timeout
        check(scene._overlay_layer.get_child_count() == 1, "%s: stempel hasil tampil" % pid)
        scene._on_feedback_continue()
        done += 1
        await create_timer(1.2).timeout
        if scene._overlay_layer.get_child_count() > 0:
            var final: bool = (not game.has_next_day()) or game.trust <= 0
            scene._on_summary_continue(final)
            if not final:
                await create_timer(0.1).timeout
                scene._start_shift()
    check(game.totals["benar"] == 10, "semua 10 keputusan benar (benar=%d)" % game.totals["benar"])
    check(game.trust == 100, "kepercayaan 100 (trust=%d)" % game.trust)
    check(game.literacy_score() == 100, "skor literasi 100")
    await create_timer(0.2).timeout
    check(scene._overlay_layer.get_child_count() == 1, "laporan akhir tampil")

    print("SELESAI, gagal=", fails)
    quit(fails)
