#!/usr/bin/env python3
"""Ubah sprite sheet mentah (grid, latar transparan) menjadi sheet siap pakai untuk game.

Contoh:
    python3 tools/prepare_patient_sheet.py P01_SitiRahayu_sheet.png Asset/patients/pat_P01_sheet.png --cols 4 --rows 2 --height 230

Yang dilakukan:
  1. Memotong sheet menjadi sel-sel sama besar (lebar sheet / cols, tinggi sheet / rows).
  2. Memangkas ruang kosong di atas (sama untuk semua frame) dan menjaga dasar frame tetap di dasar sel,
     sehingga badan pasien duduk rata di ambang jendela.
  3. Mengecilkan ke tinggi --height piksel (area average), lalu mengeraskan tepi alpha agar tidak ada halo.
  4. Menyusun ulang menjadi satu sheet rapi dengan ukuran frame yang sama untuk semua frame.
Hasilnya dicetak: frame_size untuk dimasukkan ke data/anim_config.json.
"""
import argparse
from PIL import Image
import numpy as np


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("dst")
    ap.add_argument("--cols", type=int, required=True)
    ap.add_argument("--rows", type=int, required=True)
    ap.add_argument("--height", type=int, default=230, help="tinggi frame akhir (piksel)")
    ap.add_argument("--margin", type=int, default=4, help="ruang di atas konten (piksel sumber)")
    ap.add_argument("--alpha-threshold", type=int, default=128)
    a = ap.parse_args()

    im = Image.open(a.src).convert("RGBA")
    arr = np.array(im)
    W, H = im.size
    cw, ch = W // a.cols, H // a.rows

    # bersihkan alpha dan warna di bawah piksel transparan
    solid = arr[:, :, 3] >= a.alpha_threshold
    arr[:, :, 3] = np.where(solid, 255, 0)
    arr[~solid] = [0, 0, 0, 0]
    im = Image.fromarray(arr)

    top = ch
    for r in range(a.rows):
        for c in range(a.cols):
            cell = np.array(im.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch)))[:, :, 3] > 0
            ys = np.where(cell.any(axis=1))[0]
            if len(ys):
                top = min(top, int(ys[0]))
    top = max(0, top - a.margin)
    crop_h = ch - top
    factor = a.height / crop_h
    fw = round(cw * factor)
    fh = a.height

    out = Image.new("RGBA", (fw * a.cols, fh * a.rows), (0, 0, 0, 0))
    for r in range(a.rows):
        for c in range(a.cols):
            cell = im.crop((c * cw, r * ch + top, (c + 1) * cw, (r + 1) * ch))
            small = cell.resize((fw, fh), Image.BOX)
            sa = np.array(small)
            sol = sa[:, :, 3] >= 128
            sa[:, :, 3] = np.where(sol, 255, 0)
            sa[~sol] = [0, 0, 0, 0]
            out.paste(Image.fromarray(sa), (c * fw, r * fh))
    out.save(a.dst)
    print(f"sumber {W}x{H}, sel {cw}x{ch}, pangkas atas {top}px")
    print(f"hasil  {out.size[0]}x{out.size[1]}, frame_size = [{fw}, {fh}], {a.cols} kolom x {a.rows} baris")


if __name__ == "__main__":
    main()
