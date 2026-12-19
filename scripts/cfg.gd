class_name Cfg
extends RefCounted
## Semua angka layout dan path aset ada di sini.
## Resolusi desain game: 1280 x 720 (sesuai mockup GAMEPLAY-TC.png).

const VIEW := Vector2(1280, 720)

# --- Area layar --------------------------------------------------------------
const WINDOW_AREA := Rect2(0, 0, 535, 505)            # jendela loket
const WINDOW_OPENING := Rect2(95, 100, 345, 370)      # bukaan jendela: pasien hanya terlihat di sini
const DESK_RECT := Rect2(0, 505, 735, 215)            # meja kayu
const ZOOM_AREA := Rect2(745, 10, 525, 560)           # area hijau untuk memperbesar dokumen

# --- Rak obat ------------------------------------------------------------------
const SHELF_OPEN_X := 568.0                            # posisi x saat terbuka
const SHELF_Y := 140.0
const SHELF_SIZE := Vector2(712, 401)
const SHELF_PEEK := 18.0                               # lebar tepi merah yang terlihat saat tertutup
const SHELF_HANDLE_W := 59.0
const SLOT_W := 85.0
const SLOT_X0 := 22.0                                  # x kompartemen pertama (relatif badan rak)
const SLOT_ROW_Y := [46.0, 222.0]                      # y atas kompartemen tiap baris
const SLOT_H := 122.0
const SLOT_COLS := 7

# --- HUD -----------------------------------------------------------------------
const METER_RECT := Rect2(1005, 30, 233, 53)
const DISPENSE_RECT := Rect2(830, 573, 325, 115)
const DENY_RECT := Rect2(1172, 575, 98, 50)
const REFER_RECT := Rect2(1172, 635, 98, 50)
const DAY_LABEL_RECT := Rect2(755, 14, 240, 72)

# --- Pasien dan bubble ----------------------------------------------------------
const BUBBLE_RECT := Rect2(250, 40, 280, 190)
const PATIENT_SCALE := 3.0                             # skala sprite pasien
const PATIENT_STAND_X := 190.0                         # x tengah pasien (koordinat layar)
const PATIENT_ENTER_TIME := 1.1
const PATIENT_LEAVE_TIME := 0.8
const TYPE_SPEED := 42.0                               # karakter per detik

# --- Dokumen di meja ---------------------------------------------------------
const DOC_ZOOM := 3.0                                  # skala saat diperbesar
const DESK_SLOTS := {
    "vitals": Vector2(30, 515),
    "history": Vector2(165, 515),
    "prescription": Vector2(325, 515),
    "book": Vector2(424, 550),
}
const BOOK_DESK_ZOOM := 1.0

# --- Path aset (ganti sesuai nama file aset buatanmu) ----------------------------
const PATH_WINDOW_BG := "res://Asset/window_bg.png"
const PATH_WINDOW_FRAME := "res://Asset/window_frame.png"
const PATH_COUNTER := "res://Asset/counter.png"
const PATH_SHELF_BODY := "res://Asset/shelf_body.png"
const PATH_DOC_HISTORY := "res://Asset/ui_doc_history.png"
const PATH_DOC_VITALS := "res://Asset/ui_doc_vitals.png"
const PATH_DOC_PRESC := "res://Asset/ui_doc_prescription.png"
const PATH_BOOK := "res://Asset/ui_book.png"
const PATH_GUIDE_FIRST := "res://Asset/guide_first.png"
const PATH_GUIDE_MID := "res://Asset/guide_mid.png"
const PATH_GUIDE_LAST := "res://Asset/guide_last.png"
const PATH_GUIDE_PAGE := "res://Asset/guide/guide_p%02d.png"        # halaman buku berupa gambar (opsional)
const PATH_PATIENT_STATIC := "res://Asset/pat_%s_front.png"          # potret diam (cadangan)
const PATH_PATIENT_SHEET := "res://Asset/patients/pat_%s_sheet.png"  # sprite sheet animasi
const PATH_ANIM_CONFIG := "res://data/anim_config.json"
const PATH_MENU_BG := "res://Asset/Background/Bg-1.jpeg"
const PATH_MENU_ANIM := [
    "res://Asset/Background/RS-1.png",
    "res://Asset/Background/RS-2.png",
    "res://Asset/Background/RS-3.png",
]
const PATH_BTN_DISPENSE := "res://Asset/btn_dispense.png"
const PATH_BTN_DENY := "res://Asset/btn_tolak.png"
const PATH_BTN_REFER := "res://Asset/btn_rujuk.png"
