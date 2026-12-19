extends Control

var halaman_cara: Array[Dictionary] = [
	{
		"judul": "HARI PERTAMA",
		"isi": "Klinik umum kecil, pukul 07.45. Antrean sudah mengular di luar.\n\nKamu administrator baru di sini. Para pasien akan memanggilmu [b]\"Dok\"[/b], padahal dokter jaga sedang menangani pasien lain. Keputusan awal ada di tanganmu."
	},
	{
		"judul": "MEJA KERJAMU",
		"isi": "[b]Jendela layanan[/b] (kiri atas): pasien dan keluhannya.\n[b]Meja kayu[/b] (kiri bawah): [b]Kartu Riwayat[/b], [b]Panel Tanda Vital[/b], [b]Lembar Resep[/b], dan [b]Buku Panduan[/b]. Seret dokumen ke [b]area hijau[/b] di kanan (atau klik ganda) untuk memperbesar.\n\n[b]Kanan[/b]: [b]Rak Obat[/b] (klik gagang merah atau tekan [b]S[/b]) dan [b]Meter Kepercayaan[/b] di kanan atas."
	},
	{
		"judul": "KEPUTUSAN & TOMBOL",
		"isi": "[b]DISPENSE[/b]: pilih obat di rak (maks. 2), lalu tekan [b]DISPENSE[/b]—baik untuk permintaan yang sah maupun pemberian obat alternatif.\n[b]RUJUK[/b]: kondisi gawat atau di luar kemampuan klinik.\n[b]TOLAK[/b]: permintaan mengarah ke penyalahgunaan tanpa keluhan nyata."
	},
	{
		"judul": "CARI PETUNJUK",
		"isi": "Bandingkan keluhan dengan tanda vital. Apakah gejalanya sungguh terlihat saat diperiksa?\n\nTelusuri Kartu Riwayat: apakah ada pola permintaan yang sama berulang di beberapa tempat?\n\nJika ragu, seret [b]Buku Panduan[/b] ke area hijau, atau klik kanan obat di rak (bisa juga pakai tombol [b]i[/b]) untuk melihat fungsinya."
	},
	{
		"judul": "HASIL KEPUTUSAN",
		"isi": "Setiap keputusan mendapat stempel dan umpan balik:\n\n[b]BENAR[/b]: tepat.\n[b]SEBAGIAN[/b]: sebagian benar, ada yang bisa diperbaiki.\n[b]SALAH[/b]: keliru.\n[b]BERBAHAYA[/b]: keputusan yang bisa mengancam keselamatan pasien.\n\nStempel memengaruhi meter Kepercayaan. Baca penjelasannya, karena di sanalah kamu belajar."
	},
	{
		"judul": "INGAT",
		"isi": "Menolak pasien yang sah bisa membahayakan nyawa. Menyetujui permintaan yang keliru juga sama bahayanya.\n\nJangan menilai dari jenis obatnya saja. Resep valid dan riwayat konsisten membedakan terapi sah dari penyalahgunaan.\n\nPasien tetap manusia. Saat menolak, selalu arahkan mereka ke konseling atau bantuan yang tepat.\n\n[i]Game ini simulasi edukasi. Tidak menampilkan dosis dan bukan pengganti nasihat tenaga kesehatan.[/i]"
	}
]

var hal := 0
var _bg_anim_rect: TextureRect
var _bg_frames: Array[Texture2D] = []
var _bg_frame_idx := 0

@onready var panel_cara: Control = $PanelCara
@onready var judul_hal: Label = $PanelCara/Kotak/Isi/JudulHalaman
@onready var teks_cerita: RichTextLabel = $PanelCara/Kotak/Isi/TeksCerita
@onready var label_hal: Label = $PanelCara/Kotak/Isi/Nav/Halaman
@onready var btn_prev: Button = $PanelCara/Kotak/Isi/Nav/BtnPrev
@onready var btn_next: Button = $PanelCara/Kotak/Isi/Nav/BtnNext
@onready var btn_tutup: Button = $PanelCara/Kotak/Isi/Nav/BtnTutup

func _ready() -> void:
	if has_node("IconMenu"):
		$IconMenu.speed_scale = 6.0
		$IconMenu.play("default")
	elif not has_node("Background"):
		_build_background()
	$MenuBox/BtnMulai.pressed.connect(_on_mulai)
	$MenuBox/BtnCara.pressed.connect(_on_cara)
	$MenuBox/BtnKeluar.pressed.connect(_on_keluar)

	btn_prev.pressed.connect(func(): _pindah_halaman(-1))
	btn_next.pressed.connect(func(): _pindah_halaman(1))
	btn_tutup.pressed.connect(_tutup_cara)

	panel_cara.hide()

	# efek sorot kursor pada tombol menu
	for tombol in $MenuBox.get_children():
		tombol.mouse_entered.connect(func(): tombol.modulate = Color(1.2, 1.2, 1.2))
		tombol.mouse_exited.connect(func(): tombol.modulate = Color(1, 1, 1))

func _on_mulai() -> void:
	get_tree().change_scene_to_file("res://scenes/clinic.tscn")

func _on_cara() -> void:
	hal = 0
	_tampilkan_halaman()
	panel_cara.show()

func _on_keluar() -> void:
	get_tree().quit()

func _pindah_halaman(arah: int) -> void:
	hal = clampi(hal + arah, 0, halaman_cara.size() - 1)
	_tampilkan_halaman()

func _tampilkan_halaman() -> void:
	var data := halaman_cara[hal]
	judul_hal.text = data["judul"]
	teks_cerita.text = data["isi"]
	label_hal.text = "%d/%d" % [hal + 1, halaman_cara.size()]
	btn_prev.disabled = (hal == 0)
	btn_next.disabled = (hal == halaman_cara.size() - 1)

func _tutup_cara() -> void:
	panel_cara.hide()

func _unhandled_input(event: InputEvent) -> void:
	if panel_cara.visible and event.is_action_pressed("ui_cancel"):
		_tutup_cara()


func _build_background() -> void:
	var layer_idx := 0
	var bg_tex := UIStyle.tex(Cfg.PATH_MENU_BG)
	if bg_tex != null:
		var tr := TextureRect.new()
		tr.texture = bg_tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.size = Cfg.VIEW
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
		move_child(tr, layer_idx)
		layer_idx += 1

	for p in Cfg.PATH_MENU_ANIM:
		var t := UIStyle.tex(p)
		if t != null:
			_bg_frames.append(t)
	if not _bg_frames.is_empty():
		_bg_anim_rect = TextureRect.new()
		_bg_anim_rect.texture = _bg_frames[0]
		_bg_anim_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_bg_anim_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_bg_anim_rect.size = Cfg.VIEW
		_bg_anim_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_bg_anim_rect)
		move_child(_bg_anim_rect, layer_idx)
		if _bg_frames.size() > 1:
			var timer := Timer.new()
			timer.wait_time = 0.35
			timer.autostart = true
			timer.timeout.connect(_next_bg_frame)
			add_child(timer)


func _next_bg_frame() -> void:
	if _bg_anim_rect == null or _bg_frames.is_empty():
		return
	_bg_frame_idx = (_bg_frame_idx + 1) % _bg_frames.size()
	_bg_anim_rect.texture = _bg_frames[_bg_frame_idx]
