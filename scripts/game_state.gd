extends Node
## Autoload "Game": data, state permainan, dan aturan penilaian.

signal trust_changed(value: int)

const PATIENTS_PATH := "res://data/patients.json"
const DRUGS_PATH := "res://data/drugs.json"
const GUIDE_PATH := "res://data/guidebook.json"

const ACTIONS := ["DISPENSE", "DENY", "REFER"]
const MAX_DRUGS := 2
const START_TRUST := 70
const TRUST_DELTA := {"benar": 4, "sebagian": -2, "salah": -10, "berbahaya": -25}
const DAYS := [["P01", "P02", "P03", "P04"], ["P05", "P06", "P07"], ["P08", "P09", "P10"]]

var patients: Dictionary = {}
var drugs: Dictionary = {}
var drug_order: Array = []
var guide_pages: Array = []

var day: int = 0
var queue: Array = []
var queue_pos: int = 0
var trust: int = START_TRUST
var stock: Dictionary = {}
var stock_start: int = 1
var totals: Dictionary = {}
var day_tally: Dictionary = {}
var day_lessons: Array = []


func _ready() -> void:
    _load_data()
    new_game()


func _load_json(path: String) -> Variant:
    var txt := FileAccess.get_file_as_string(path)
    if txt == "":
        push_error("Gagal membaca %s" % path)
        return null
    return JSON.parse_string(txt)


func _load_data() -> void:
    var pj: Variant = _load_json(PATIENTS_PATH)
    if pj != null:
        for p in pj["patients"]:
            patients[p["id"]] = p
    var dj: Variant = _load_json(DRUGS_PATH)
    if dj != null:
        for d in dj["drugs"]:
            drugs[d["id"]] = d
            drug_order.append(d["id"])
    var gj: Variant = _load_json(GUIDE_PATH)
    if gj != null:
        guide_pages = gj["pages"]


func _zero_tally() -> Dictionary:
    return {"benar": 0, "sebagian": 0, "salah": 0, "berbahaya": 0}


func new_game() -> void:
    day = 0
    trust = START_TRUST
    totals = _zero_tally()
    _start_day_state()


func _start_day_state() -> void:
    queue = DAYS[day].duplicate()
    queue_pos = 0
    day_tally = _zero_tally()
    day_lessons.clear()
    stock.clear()
    stock_start = 0
    for id in drug_order:
        stock[id] = int(drugs[id]["stok_awal"])
        stock_start += int(stock[id])
    stock_start = maxi(stock_start, 1)


func has_next_day() -> bool:
    return day + 1 < DAYS.size()


func start_next_day() -> void:
    day += 1
    _start_day_state()


func current_patient() -> Dictionary:
    return patients[queue[queue_pos]]


func advance() -> bool:
    queue_pos += 1
    return queue_pos < queue.size()


func patients_left() -> int:
    return queue.size() - queue_pos


func stock_total() -> int:
    var s := 0
    for id in stock:
        s += int(stock[id])
    return s


func stock_ratio() -> float:
    return float(stock_total()) / float(stock_start)


func literacy_score() -> int:
    var n := 0
    for k in totals:
        n += int(totals[k])
    if n == 0:
        return 0
    return roundi(100.0 * (float(totals["benar"]) + 0.5 * float(totals["sebagian"])) / float(n))


func day_lesson() -> String:
    for l in day_lessons:
        if l["result"] != "benar":
            return l["lesson"]
    if day_lessons.size() > 0:
        return day_lessons[0]["lesson"]
    return ""


# ---------------------------------------------------------------------------
# Penilaian
# action: "DISPENSE" (beri obat), "DENY" (tolak), "REFER" (rujuk)
# DISPENSE dianggap sebagai keputusan APPROVE / APPROVE_ALTERNATIVE sesuai kasus;
# yang menentukan benar atau salah adalah obat yang dipilih.
# ---------------------------------------------------------------------------
func evaluate(p: Dictionary, action: String, picked: Array) -> Dictionary:
    var correct_dec: String = p["keputusan_benar"]
    var correct_drugs: Array = p["obat_benar_ids"]
    var danger_dec: Array = p.get("danger_decisions", [])
    var danger_drugs: Array = p.get("danger_drugs", [])

    var dec := action
    if action == "DISPENSE":
        dec = correct_dec if correct_dec in ["APPROVE", "APPROVE_ALTERNATIVE"] else "APPROVE"
    var drugs_given: Array = picked if action == "DISPENSE" else []

    var result := "salah"
    var dangerous := dec in danger_dec
    for d in drugs_given:
        if d in danger_drugs:
            dangerous = true

    if dangerous:
        result = "berbahaya"
    elif dec == correct_dec:
        result = _score_drugs(correct_drugs, drugs_given)
    elif correct_dec == "APPROVE_ALTERNATIVE" and dec == "DENY":
        result = "sebagian"

    var text := ""
    match result:
        "benar":
            text = p["umpan_balik_benar"]
        "sebagian":
            if dec == correct_dec:
                text = "Keputusan sudah tepat, tetapi pilihan obat belum lengkap atau belum sesuai. Periksa lagi rak obat dan buku panduan."
            else:
                text = p["umpan_balik_salah"]
        _:
            text = p["umpan_balik_salah"]
    return {"result": result, "text": text, "lesson": p["catatan_edukasi"]}


func _score_drugs(correct: Array, given: Array) -> String:
    if correct.is_empty():
        return "benar" if given.is_empty() else "sebagian"
    var hit := 0
    for c in correct:
        if c in given:
            hit += 1
    var extra := 0
    for g in given:
        if not (g in correct):
            extra += 1
    if hit == correct.size() and extra == 0:
        return "benar"
    if hit > 0:
        return "sebagian"
    return "salah"


func submit(p: Dictionary, action: String, picked: Array) -> Dictionary:
    var out := evaluate(p, action, picked)
    var res: String = out["result"]
    var delta: int = TRUST_DELTA[res]
    trust = clampi(trust + delta, 0, 100)
    totals[res] = int(totals[res]) + 1
    day_tally[res] = int(day_tally[res]) + 1
    if action == "DISPENSE":
        for id in picked:
            stock[id] = maxi(0, int(stock.get(id, 0)) - 1)
    day_lessons.append({"id": p["id"], "result": res, "lesson": p["catatan_edukasi"]})
    out["delta"] = delta
    trust_changed.emit(trust)
    return out
