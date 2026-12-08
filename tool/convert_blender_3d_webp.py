"""Convert Blender 3D RGBA PNG renders to optimized transparent WebPs + build 3x3 QA preview sheet."""
import os
import shutil
from PIL import Image, ImageDraw, ImageFont

TMP_DIR = r"D:\important\kissadan_ogren\tool\_tmp_blender_3d"
OUT_DIR = r"D:\important\kissadan_ogren\assets\images\3d"
PREVIEW_PATH = r"D:\important\kissadan_ogren\media_kit\03_play_store_varliklari\01_BLENDER_3D_ONIZLEME.png"

ASSETS = [
    ("tasbih_bead_1", 512, True, "Tesbih 1 · Adaçayı Yeşimi"),
    ("tasbih_bead_2", 512, True, "Tesbih 2 · Gece Mavisi"),
    ("tasbih_bead_3", 512, True, "Tesbih 3 · Oltu Siyahı"),
    ("tasbih_bead_4", 512, True, "Tesbih 4 · Doğal Sedir"),
    ("quran_level_1", 512, True, "Mushaf 1 · Kapalı"),
    ("quran_level_2", 512, True, "Mushaf 2 · Aralanan"),
    ("quran_level_3", 512, True, "Mushaf 3 · Rahlede Yarı Açık"),
    ("quran_level_4", 512, True, "Mushaf 4 · Tam Açık"),
    ("qibla_dial", 768, False, "Kıble 3D Kadran (İğnesiz)"),
]


def trim_and_pad(img: Image.Image, target_size: int, pad_ratio: float = 0.08) -> Image.Image:
    bbox = img.getbbox()
    if not bbox:
        return img.resize((target_size, target_size), Image.LANCZOS)
    cropped = img.crop(bbox)
    cw, ch = cropped.size
    inner = int(target_size * (1.0 - 2.0 * pad_ratio))
    scale = min(inner / cw, inner / ch)
    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))
    resized = cropped.resize((nw, nh), Image.LANCZOS)
    canvas = Image.new("RGBA", (target_size, target_size), (0, 0, 0, 0))
    canvas.paste(resized, ((target_size - nw) // 2, (target_size - nh) // 2), resized)
    return canvas


def make_checker(w: int, h: int, sq: int = 16, c1=(232, 236, 234), c2=(212, 220, 218)) -> Image.Image:
    bg = Image.new("RGB", (w, h), c1)
    draw = ImageDraw.Draw(bg)
    for y in range(0, h, sq):
        for x in range(0, w, sq):
            if ((x // sq) + (y // sq)) % 2 == 1:
                draw.rectangle([x, y, x + sq - 1, y + sq - 1], fill=c2)
    return bg


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(os.path.dirname(PREVIEW_PATH), exist_ok=True)

    cell = 340
    header_h = 44
    gap = 18
    sheet_w = gap + 3 * (cell + gap)
    sheet_h = 72 + gap + 3 * (cell + header_h + gap)
    sheet = Image.new("RGB", (sheet_w, sheet_h), (24, 34, 36))
    draw = ImageDraw.Draw(sheet)

    try:
        font_title = ImageFont.truetype(r"C:\Windows\Fonts\segoeui.ttf", 26)
        font_lbl = ImageFont.truetype(r"C:\Windows\Fonts\segoeui.ttf", 16)
    except Exception:
        font_title = ImageFont.load_default()
        font_lbl = ImageFont.load_default()

    draw.text(
        (gap, 20),
        "Kıssadan Öğren v2.0 — Blender 5.3 Cycles 3D WebP Stüdyo Varlıkları (9/9)",
        fill=(232, 240, 237),
        font=font_title,
    )

    report = []
    for idx, (stem, size, should_trim, label) in enumerate(ASSETS):
        src = os.path.join(TMP_DIR, f"{stem}.png")
        dst = os.path.join(OUT_DIR, f"{stem}.webp")
        if os.path.exists(src):
            img = Image.open(src).convert("RGBA")
            if should_trim:
                img = trim_and_pad(img, size, pad_ratio=0.07)
            elif img.size != (size, size):
                img = img.resize((size, size), Image.LANCZOS)

            corners = [
                img.getpixel((2, 2))[3],
                img.getpixel((size - 3, 2))[3],
                img.getpixel((2, size - 3))[3],
                img.getpixel((size - 3, size - 3))[3],
            ]
            if any(a > 5 for a in corners):
                raise RuntimeError(f"{stem} does not have transparent corners: {corners}")

            q = 88
            while q >= 72:
                img.save(dst, "WEBP", quality=q, method=6)
                kb = os.path.getsize(dst) / 1024.0
                if kb <= 145.0:
                    break
                q -= 4
            print(f"[OK] {stem}.webp ({size}x{size}, {kb:.1f} KB, q={q}, corners={corners})")
        elif os.path.exists(dst):
            img = Image.open(dst).convert("RGBA")
            kb = os.path.getsize(dst) / 1024.0
            q = 88
            print(f"[KEPT] {stem}.webp ({img.size[0]}x{img.size[1]}, {kb:.1f} KB)")
        else:
            raise FileNotFoundError(f"Missing render: {src}")

        kb = os.path.getsize(dst) / 1024.0
        report.append((stem, size, kb, q))

        # Place on QA preview sheet (dark checker for light/translucent & light checker for dark)
        r = idx // 3
        c = idx % 3
        x0 = gap + c * (cell + gap)
        y0 = 72 + gap + r * (cell + header_h + gap)
        is_dark_tile = stem in ("qibla_dial", "quran_level_4")
        checker = make_checker(
            cell,
            cell,
            sq=17,
            c1=(38, 52, 54) if is_dark_tile else (234, 238, 236),
            c2=(30, 42, 44) if is_dark_tile else (216, 224, 221),
        )
        thumb = img.resize((cell - 20, cell - 20), Image.LANCZOS)
        checker.paste(thumb, (10, 10), thumb)
        sheet.paste(checker, (x0, y0))
        draw.rectangle([x0, y0 + cell, x0 + cell, y0 + cell + header_h], fill=(32, 46, 48))
        draw.text((x0 + 10, y0 + cell + 11), f"{label} ({kb:.1f} KB)", fill=(224, 236, 233), font=font_lbl)

    sheet.save(PREVIEW_PATH, "PNG")
    print(f"[OK] QA sheet saved: {PREVIEW_PATH}")

    # Clean up temporary PNG renders
    shutil.rmtree(TMP_DIR, ignore_errors=True)
    print(f"[OK] Cleaned temp dir: {TMP_DIR}")


if __name__ == "__main__":
    main()
