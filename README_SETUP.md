# Health Clinic Triage (Godot 4.x)

Proyek ini mengikuti mockup `GAMEPLAY-TC.png`: loket jendela dengan pasien dan bubble teks berjalan, dokumen kecil di meja kayu yang diseret ke area hijau untuk diperbesar, rak obat yang meluncur dari kanan, lalu tombol DISPENSE (plus TOLAK dan RUJUK).

Dibuat dan diuji dengan Godot 4.6.1 (headless + render). Berjalan di 4.6 ke atas, termasuk 4.7.x.

## 1. Menjalankan
1. Buka Godot, **Import** `project.godot`, tunggu impor aset selesai.
2. Tekan **F5**. Scene utama: `res://scenes/main_menu.tscn` (Mulai langsung ke `clinic.tscn`).
3. Untuk menguji gameplay langsung: buka `clinic.tscn`, tekan **F6**.

## 2. Pengaturan Project (sudah ada di `project.godot`; cek bila kamu memakai project sendiri)
| Menu | Pengaturan | Nilai |
| --- | --- | --- |
| Application > Run | Main Scene | `res://scenes/main_menu.tscn` |
| Display > Window | Viewport Width / Height | `1280` / `720` |
| Display > Window > Stretch | Mode | `canvas_items` |
| Display > Window > Stretch | Aspect | `keep` |
| Rendering > Textures > Canvas Textures | Default Texture Filter | `Nearest` (wajib untuk pixel art) |
| Rendering > Renderer | Rendering Method | `gl_compatibility` (aman untuk export Web) |
| Globals > Autoload | `Game` | `res://scripts/game_state.gd` (Enable) |
| Globals > Autoload | `Sfx` | `res://scripts/sfx.gd` (Enable) |

Urutan autoload tidak penting, tetapi nama harus persis `Game` dan `Sfx`.

## 3. Struktur folder
```
Asset/            gambar, ikon obat (Asset/icons), potret placeholder, font (Asset/Fonts)
Asset/patients/   sprite sheet animasi pasien (pat_P01_sheet.png sudah ada; P02-P10 masih memakai potret placeholder)
Audio/            (opsional) sfx_*.ogg dan bgm_main.ogg
data/             patients.json, drugs.json, guidebook.json, anim_config.json
scenes/           main_menu.tscn, clinic.tscn
scripts/          semua kode
tests/            sim_test.gd (tes otomatis), shot.gd (tangkapan layar)
tools/            prepare_patient_sheet.py (merapikan sprite sheet mentah)
```

## 4. Peta kode
| File | Fungsi |
| --- | --- |
| `cfg.gd` | Semua koordinat layout dan path aset. Ubah di sini untuk menyesuaikan dengan artmu |
| `ui_style.gd` | Palet resmi, font, gaya tombol dan panel |
| `game_state.gd` (autoload `Game`) | Data, hari, kepercayaan, stok, dan aturan penilaian |
| `clinic.gd` | Orkestrasi gameplay, dokumen, HUD, overlay hasil dan laporan |
| `doc_item.gd` | Dokumen yang bisa diseret, membesar 3x di area hijau, teks muncul saat besar |
| `shelf_slider.gd` | Rak obat yang meluncur dari kanan |
| `speech_bubble.gd` | Bubble dengan teks berjalan (klik untuk melewati) |
| `patient_actor.gd` | Pasien masuk/keluar jendela, sprite sheet atau potret diam |
| `segment_meter.gd` | Meter kepercayaan bersegmen |
| `sfx.gd` (autoload `Sfx`) | Audio opsional, aman bila file tidak ada |

## 5. Memasang aset buatanmu
Semua path ada di `cfg.gd` (`PATH_*`). Selama file tidak ada, game memakai placeholder.

| Aset | Path default |
| --- | --- |
| Background jendela | `res://Asset/window_bg.png` (ukuran area jendela 535 x 505) |
| Bingkai jendela (depan pasien) | `res://Asset/window_frame.png` |
| Meja kayu | `res://Asset/counter.png` (seukuran layar 1280 x 720, transparan di luar meja) |
| Badan rak obat | `res://Asset/shelf_body.png` (652 x 395; posisi slot diatur di `Cfg.SLOT_*`) |
| Dokumen | `Asset/ui_doc_history.png`, `ui_doc_vitals.png`, `ui_doc_prescription.png`, `ui_book.png` |
| Halaman buku panduan | `res://Asset/guide/guide_p01.png` sampai `guide_p10.png` |
| Potret diam pasien | `res://Asset/pat_P01_front.png` ... `pat_P10_front.png` |
| Sprite sheet pasien | `res://Asset/patients/pat_P01_sheet.png` ... |
| Ikon obat | `res://Asset/icons/<id obat>.png` (32 x 32) |

**Sprite sheet pasien.** Letakkan di `Asset/patients/pat_P01_sheet.png`, dst. Format yang dipakai P01 (grid 4 kolom x 2 baris, tiap sel = satu pose):
kolom 0 = netral, 1 = mata tertutup (kedip), 2 = mulut sedikit terbuka, 3 = mulut terbuka lebar. Baris 1 (bawah) = menghadap depan (dipakai `idle` dan `talk`), baris 0 (atas) = sedikit menoleh (`idle_turn`, `talk_turn`, bebas dipakai nanti).

Sheet mentah dari generator biasanya terlalu besar dan tidak seragam. Ubah dengan alat bawaan:
```
python3 tools/prepare_patient_sheet.py sheet_mentah.png Asset/patients/pat_P02_sheet.png --cols 4 --rows 2 --height 230
```
Alat ini memotong sel, memangkas ruang kosong di atas, mengecilkan (area average), mengeraskan tepi alpha, dan mencetak `frame_size` hasilnya. Dasar tiap frame tetap rata di bawah supaya badan pasien duduk di ambang jendela.

Atur animasi di `data/anim_config.json` (`default`, atau `overrides` per ID). `frames` boleh angka N atau daftar indeks kolom, mis. `[0,0,0,0,0,0,1]` agar mata terbuka lama lalu berkedip, dan `[2,3,2,3,0,3]` untuk bicara. `scale` mengatur skala tampil (1.0 untuk sheet hasil alat di atas). Hanya `idle` yang wajib. Tanpa animasi `walk`, pasien masuk dengan goyang kecil.

**Posisi pasien.** Pasien hanya terlihat di dalam `Cfg.WINDOW_OPENING` (dipotong otomatis), sehingga bisa "berjalan dari luar jendela". Titik tengah berdiri: `Cfg.PATIENT_STAND_X`.

**Audio (opsional).** Taruh di `res://Audio/`: `sfx_click`, `sfx_paper`, `sfx_dispense`, `sfx_correct`, `sfx_partial`, `sfx_wrong`, `sfx_danger`, `sfx_dayend`, `sfx_blip`, `sfx_shelf`, `bgm_main` (ogg/wav/mp3).

## 6. Cara bermain (sesuai UI plan)
- Pasien berjalan masuk ke jendela, bubble mengetik keluhan dan "Tampak: ..." (gejala yang terlihat).
- Dokumen di meja: **seret ke area hijau** untuk memperbesar; seret kembali ke meja untuk menyimpan. Klik ganda juga bisa. Buku di meja diseret ke area hijau untuk membuka buku panduan.
- **Rak obat**: klik gagang merah di tepi kanan (atau tekan **S**). Klik kiri obat = pilih (maks. 2), klik kanan = info lengkap dan tautan sumber. Tombol `X` mengosongkan pilihan, tombol `i` mengubah klik kiri menjadi mode info.
- **DISPENSE** aktif hanya setelah ada obat terpilih. **TOLAK** dan **RUJUK** selalu aktif.
- Hasil: stempel BENAR / SEBAGIAN / SALAH / BERBAHAYA, perubahan kepercayaan, dan pelajaran.

**Pemetaan keputusan.** Data memakai empat keputusan (APPROVE, APPROVE_ALTERNATIVE, REFER, DENY). Di UI, APPROVE dan APPROVE_ALTERNATIVE digabung menjadi tombol DISPENSE; yang membedakan hanyalah obat yang dipilih (misalnya P06: obat pereda gejala benar, antibiotik salah). Aturannya ada di `Game.evaluate()`.

## 7. Menyetel isi game
- Kepercayaan awal, selisih per hasil, urutan pasien per hari: konstanta di atas `game_state.gd` (`START_TRUST`, `TRUST_DELTA`, `DAYS`).
- Data pasien dan jawaban benar: `data/patients.json` (`keputusan_benar`, `obat_benar_ids`, `danger_decisions`, `danger_drugs`, `riwayat_singkat`, `resep`).
- Obat dan stok: `data/drugs.json`. Stok diisi ulang tiap hari.
- Teks buku panduan: `data/guidebook.json`.

## 8. Export
- **Web**: Project > Export > Add > Web. Pasang Export Templates (Editor > Manage Export Templates). Gunakan renderer Compatibility (sudah). Untuk unggah ke itch.io, nonaktifkan Thread Support bila host tidak mendukung SharedArrayBuffer.
- **Windows**: Add > Windows Desktop, centang Embed PCK bila ingin satu file.
- Tombol KELUAR di menu otomatis disembunyikan pada build Web.

## 9. Tes otomatis
```
godot --headless --path . --import
godot --headless --path . -s res://tests/sim_test.gd
```
Tes memeriksa 24 aturan penilaian, loader sprite sheet, drag-zoom dokumen, rak obat, buku panduan, dan menjalankan seluruh 10 pasien selama 3 hari.

## 10. Bila kamu sudah punya `clinic.tscn` sendiri
Komponen dibuat mandiri sehingga bisa dipakai terpisah: `DocItem`, `ShelfSlider`, `SpeechBubble`, `PatientActor`, `SegmentMeter`. Cara cepat: salin folder `scripts`, `data`, dan autoload `Game`/`Sfx`, lalu ganti isi scene kamu dengan memanggil komponen itu dari `clinic.gd` (lihat `_build_scene()` untuk contoh pemasangan), atau cukup sesuaikan nilai `Cfg` dan path aset agar `clinic.tscn` bawaan memakai artmu.

## Catatan
- Potret, ikon, dan meja kayu di paket ini adalah **placeholder**; ganti dengan asetmu.
- Font: Special Elite (Apache 2.0), Agdasima dan Xanh Mono (SIL OFL). Lisensi ada di `Asset/Fonts/FONT_LICENSES.txt`.
- Game ini simulasi edukasi, bukan panduan medis. Validasi klinis akhir tetap perlu dicek ke sumber resmi.
