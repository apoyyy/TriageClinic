extends SceneTree
## Tangkapan layar untuk pemeriksaan visual: godot --path . -s res://tests/shot.gd (butuh display)

func _snap(name: String) -> void:
    await process_frame
    await process_frame
    var img := root.get_viewport().get_texture().get_image()
    img.save_png("/home/claude/shots/%s.png" % name)
    print("saved ", name, " ", img.get_size())


func _initialize() -> void:
    _run()


func _run() -> void:
    await process_frame
    var game: Node = root.get_node("Game")
    game.new_game()
    var scene: Control = load("res://scenes/clinic.tscn").instantiate()
    root.add_child(scene)
    await create_timer(0.3).timeout
    await _snap("1_intro")
    scene._start_shift()
    await create_timer(0.5).timeout
    await _snap("2_walking")
    await scene._actor.arrived
    await create_timer(1.2).timeout
    await _snap("3_typing")
    scene._bubble.complete()
    await create_timer(0.5).timeout
    await _snap("4_desk")
    scene._on_item_dropped(scene._items["history"], Vector2(1000, 220))
    scene._on_item_dropped(scene._items["vitals"], Vector2(1080, 480))
    await create_timer(0.5).timeout
    await _snap("5_zoom")
    scene._shelf.open()
    await create_timer(0.7).timeout
    scene._shelf.select_ids(["drug_paracetamol"])
    await _snap("6_shelf")
    scene._shelf.close()
    scene._open_guide()
    await create_timer(0.5).timeout
    await _snap("7_guide")
    scene._guide_panel.visible = false
    scene._shelf.select_ids(["drug_paracetamol"])
    scene._submit("DISPENSE")
    await create_timer(0.8).timeout
    await _snap("8_feedback")
    quit(0)
