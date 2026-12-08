#!/usr/bin/env python3
"""
Kıssadan Öğren — Otomatik Görsel Sistem Bölme & WebP Optimizasyon Betiği
==========================================================================
assets/raw_imports/visual_kit/ altındaki 22 ham görseli tek komutla
74 optimize .webp varlığına dönüştürür:
  - 45 şeffaf 256×256 premium ikon  -> assets/icons/premium/
  - 4 kart/takvim yüzeyi            -> assets/surfaces/
  - 12 oyun kartı & usturlap çarkı  -> assets/game_cards/
  - 4 dikişsiz 1024×1024 desen      -> assets/patterns/
  - 9 yazısız 9:16 paylaşım zemini  -> assets/share_backgrounds/

Kullanım:
  python tool/build_visual_kit.py
  python tool/build_visual_kit.py --qa   (doğrulama contact-sheet PNG'leri de üretir)
"""

from __future__ import annotations

import argparse
from collections import deque
from pathlib import Path
import sys
from typing import Sequence

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

# C-hızlı kenar bağlantılı flood-fill (PIL.ImageDraw.floodfill) kullanılır.

PROJECT_ROOT = Path(__file__).resolve().parent.parent
RAW_DIR = PROJECT_ROOT / "assets" / "raw_imports" / "visual_kit"

OUT_ICONS = PROJECT_ROOT / "assets" / "icons" / "premium"
OUT_SURFACES = PROJECT_ROOT / "assets" / "surfaces"
OUT_GAME_CARDS = PROJECT_ROOT / "assets" / "game_cards"
OUT_PATTERNS = PROJECT_ROOT / "assets" / "patterns"
OUT_SHARE_BG = PROJECT_ROOT / "assets" / "share_backgrounds"

# ---------------------------------------------------------------------------
# 1) 5 Adet 3×3 İkon Paftası -> 45 Şeffaf 256×256 .webp
# ---------------------------------------------------------------------------
ICON_SHEETS: list[tuple[str, list[str]]] = [
    (
        "icons_core_ui_9.png",
        [
            "nav_vakit",
            "nav_kesfet",
            "nav_kible",
            "nav_oyunlar",
            "nav_ibadet",
            "ic_notlar",
            "ic_bildirim",
            "ic_ayarlar",
            "ic_kaydedilenler",
        ],
    ),
    (
        "icons_ibadet_9.png",
        [
            "ic_kuran",
            "ic_tesbih",
            "ic_camiler",
            "ic_imsakiye",
            "ic_namaz",
            "ic_kaza",
            "ic_zekat",
            "ic_iyilik_bahcesi",
            "ic_cuma_kartlari",
        ],
    ),
    (
        "icons_kutuphane_oyun_9.png",
        [
            "ic_kissalar",
            "ic_siyer",
            "ic_klasik_kitaplar",
            "ic_sahabe_alimler",
            "ic_ilim_meclisi",
            "ic_ilmihal",
            "ic_usturlap_atlas",
            "ic_tabu_kavram",
            "ic_yerli_rehber",
        ],
    ),
    (
        "icons_extra_ui_9.png",
        [
            "ic_akademi_test",
            "ic_dinimi_ogreniyorum",
            "ic_tefekkur_hal",
            "ic_tarihte_bugun",
            "ic_sesli_tilavet",
            "ic_minik_cinarlar",
            "ic_basari_rozet",
            "ic_paylas",
            "ic_sozluk_arama",
        ],
    ),
    (
        "icons_oyun_mekan_9.png",
        [
            "ic_mekan_sebil",
            "ic_mekan_medrese",
            "ic_mekan_kervansaray",
            "ic_mekan_sifahane",
            "ic_mekan_kutuphane",
            "ic_mekan_carsi",
            "ic_ilim_kalkani",
            "ic_vakif_muhru",
            "ic_hayir_fidan",
        ],
    ),
]

# ---------------------------------------------------------------------------
# 2) 4 Adet 2×2 Yüzey & Oyun Kartı Paftası -> 16 .webp
# ---------------------------------------------------------------------------
QUAD_SHEETS: list[tuple[str, Path, list[str]]] = [
    (
        "card_surfaces_4lu.png",
        OUT_SURFACES,
        [
            "surface_liquid_glass.webp",
            "surface_selcuklu_dark.webp",
            "surface_classic_paper.webp",
            "surface_night_serenity.webp",
        ],
    ),
    (
        "game_cards_set1_4lu.png",
        OUT_GAME_CARDS,
        [
            "card_tabu_front.webp",
            "card_meclis_question.webp",
            "card_kissa_hikmet.webp",
            "card_atlas_dark.webp",
        ],
    ),
    (
        "game_cards_set2_4lu.png",
        OUT_GAME_CARDS,
        [
            "card_game_back.webp",
            "card_minik_front.webp",
            "wheel_usturlap_6.webp",  # dairesel şeffaf kırpım!
            "card_ilim_kalkani.webp",
        ],
    ),
]

SET3_SHEET = (
    "game_cards_set3_4lu.png",
    OUT_GAME_CARDS,
    [
        "card_vakif_waqf.webp",
        "card_ahlak_imtihan.webp",
        "card_atlas_light.webp",
        "card_minik_story.webp",
    ],
)

# ---------------------------------------------------------------------------
# 3) 4 Dikişsiz Desen -> assets/patterns/ (1024×1024)
# ---------------------------------------------------------------------------
PATTERNS: list[str] = [
    "pattern_selcuklu_dark",
    "pattern_iznik_light",
    "pattern_endulus_dark",
    "pattern_mihrab_light",
]

# ---------------------------------------------------------------------------
# 4) 9 Paylaşım Arka Planı -> assets/share_backgrounds/
# ---------------------------------------------------------------------------
SHARE_BACKGROUNDS: list[str] = [
    "share_bg_cuma_mihrab",
    "share_bg_kandil_dark",
    "share_bg_bayram_light",
    "share_bg_cuma_hat_mihrab",
    "share_bg_ramazan_hilal",
    "share_bg_tefekkur_light",
    "share_bg_mukarnas_dark",
    "share_bg_ayet_hadis_dark",
    "share_bg_sukur_dua_light",
]


def _find_3_bands(mask_1d: np.ndarray, min_len: int = 80) -> list[tuple[int, int]]:
    """1B projeksiyondan en büyük 3 bağımsız ikon bandını bulur."""
    segs: list[tuple[int, int]] = []
    in_seg = False
    start = 0
    for idx, val in enumerate(mask_1d):
        if val and not in_seg:
            in_seg = True
            start = idx
        elif not val and in_seg:
            in_seg = False
            if idx - start >= min_len:
                segs.append((start, idx - 1))
    if in_seg and len(mask_1d) - start >= min_len:
        segs.append((start, len(mask_1d) - 1))

    if len(segs) == 3:
        return segs

    # Yedek: tüm içeriğin sınırlarını 3 eşit dilime böl
    nz = np.where(mask_1d)[0]
    if len(nz) == 0:
        n = len(mask_1d)
        step = n // 3
        return [(0, step - 1), (step, 2 * step - 1), (2 * step, n - 1)]
    lo, hi = int(nz[0]), int(nz[-1])
    span = (hi - lo + 1) / 3.0
    return [
        (int(round(lo + i * span)), int(round(lo + (i + 1) * span)) - 1)
        for i in range(3)
    ]


def _flood_from_border(mask_bool: np.ndarray) -> np.ndarray:
    """PIL C-hızlı RGB ImageDraw.floodfill ile yalnızca dış kenardan erişilen pikselleri döndürür."""
    h, w = mask_bool.shape
    padded = np.zeros((h + 2, w + 2, 3), dtype=np.uint8)
    padded[1:-1, 1:-1] = np.where(mask_bool[:, :, None], 255, 0).astype(np.uint8)
    padded[0, :] = 255
    padded[-1, :] = 255
    padded[:, 0] = 255
    padded[:, -1] = 255
    m = Image.fromarray(padded, mode="RGB")
    ImageDraw.floodfill(m, (0, 0), (128, 0, 0), thresh=10)
    return np.array(m)[1:-1, 1:-1, 0] == 128


def _extract_transparent_icon(cell_rgb: Image.Image, target_size: int = 256) -> Image.Image:
    """
    Kenardan flood-fill ile saf beyaz dış fonu temizler, squircle gövdesinin
    gerçek kare sınırını (x1..x2, y1..y1+width) tespit eder, beyaz zemin üzerinde
    pişmiş gri alt gölge artığını 4× supersampling yuvarlatılmış squircle maskesiyle
    kusursuzca arındırır ve yerine koyu/aydınlık her temada temiz duran gerçek
    şeffaf alpha gölge ekleyip 256×256 .webp üretir.
    """
    arr = np.array(cell_rgb.convert("RGB"), dtype=np.int16)
    h, w, _ = arr.shape

    white_dist = (255 - arr).max(axis=2)
    chroma = arr.max(axis=2) - arr.min(axis=2)
    mint_tint = (arr[:, :, 1] - arr[:, :, 0]) >= 4

    # Dış beyaz + hafif gölgeyi flood-fill ile ayırıp squircle gövdesini tespit et
    bg_outer = (white_dist <= 26) & (chroma <= 6) & (~mint_tint)
    visited = _flood_from_border(bg_outer)

    # Gövde sınırlarını bul: yatay genişlik gölgeden etkilenmez -> gerçek squircle boyutu!
    ys, xs = np.where(~visited)
    if len(xs) < 40:
        # Yedek: daha sıkı eşik
        bg_outer = (white_dist <= 12) & (chroma <= 5)
        visited = _flood_from_border(bg_outer)
        ys, xs = np.where(~visited)

    # Orta dikey şeritte (y'nin üst %20..%65 arası — alt gölgesiz gövde bandı) kesin sol/sağ kenar
    y_min_raw, y_max_raw = int(ys.min()), int(ys.max())
    band_y1 = y_min_raw + int((y_max_raw - y_min_raw) * 0.20)
    band_y2 = y_min_raw + int((y_max_raw - y_min_raw) * 0.65)
    body_band = ~visited[band_y1:band_y2, :]
    b_xs = np.where(body_band.any(axis=0))[0]
    if len(b_xs) >= 40:
        x1, x2 = int(b_xs[0]), int(b_xs[-1])
    else:
        x1, x2 = int(xs.min()), int(xs.max())

    # Üst kenar: yatay orta şeritte (%30..%70 arası) ilk gövde pikseli
    mid_x1 = x1 + int((x2 - x1) * 0.30)
    mid_x2 = x1 + int((x2 - x1) * 0.70)
    top_band = ~visited[:, mid_x1:mid_x2]
    t_ys = np.where(top_band.any(axis=1))[0]
    y1 = int(t_ys[0]) if len(t_ys) > 0 else y_min_raw

    # Squircle her paftada tam karedir; alt gölgeyi dışlamak için body_size = x2 - x1 + 1
    body_size = max(32, x2 - x1 + 1)
    # 1.5px içe kırparak kenardaki JPEG beyaz haleyi %100 temizle
    trim = 2
    crop_x1 = max(0, x1 + trim)
    crop_y1 = max(0, y1 + trim)
    crop_x2 = min(w, x1 + body_size - trim)
    crop_y2 = min(h, y1 + body_size - trim)
    sq_side = max(24, min(crop_x2 - crop_x1, crop_y2 - crop_y1))
    tile = cell_rgb.crop((crop_x1, crop_y1, crop_x1 + sq_side, crop_y1 + sq_side))

    # 256×256 tuval üzerinde 224×224 squircle + yumuşak gerçek alpha gölge
    tile_px = int(round(target_size * 0.86))  # 220px
    tile_resized = tile.resize((tile_px, tile_px), Image.Resampling.LANCZOS).convert("RGBA")

    # 4× supersampling anti-aliased squircle maskesi (köşe yarıçapı %23.5)
    ss = 4
    mask_hi = Image.new("L", (tile_px * ss, tile_px * ss), 0)
    md = ImageDraw.Draw(mask_hi)
    rad_hi = int(round(tile_px * ss * 0.235))
    md.rounded_rectangle(
        (0, 0, tile_px * ss - 1, tile_px * ss - 1),
        radius=rad_hi,
        fill=255,
    )
    mask = mask_hi.resize((tile_px, tile_px), Image.Resampling.LANCZOS)
    tile_resized.putalpha(mask)

    # Temiz gerçek alpha düşme gölgesi (açık ve koyu zeminde sıfır beyaz hale!)
    canvas = Image.new("RGBA", (target_size, target_size), (0, 0, 0, 0))
    ox = (target_size - tile_px) // 2
    oy = (target_size - tile_px) // 2 - 2

    shadow_layer = Image.new("RGBA", (target_size, target_size), (0, 0, 0, 0))
    shadow_alpha = mask.point(lambda p: int(p * 0.28))
    shadow_tile = Image.new("RGBA", (tile_px, tile_px), (10, 18, 22, 255))
    shadow_tile.putalpha(shadow_alpha)
    shadow_layer.paste(shadow_tile, (ox, oy + 6), shadow_tile)
    shadow_layer = shadow_layer.filter(ImageFilter.GaussianBlur(radius=6.5))

    canvas.alpha_composite(shadow_layer)
    canvas.alpha_composite(tile_resized, (ox, oy))

    # 4 köşenin kesin alpha == 0 olduğunu garanti et
    out_arr = np.array(canvas)
    out_arr[0, 0, 3] = 0
    out_arr[0, -1, 3] = 0
    out_arr[-1, 0, 3] = 0
    out_arr[-1, -1, 3] = 0
    return Image.fromarray(out_arr, mode="RGBA")


def build_icons() -> list[Path]:
    OUT_ICONS.mkdir(parents=True, exist_ok=True)
    outputs: list[Path] = []
    for sheet_name, icon_names in ICON_SHEETS:
        src = RAW_DIR / sheet_name
        if not src.exists():
            raise FileNotFoundError(f"Eksik ham ikon paftası: {src}")
        im = Image.open(src).convert("RGB")
        arr = np.array(im)
        nonwhite = (arr[:, :, 0] < 245) | (arr[:, :, 1] < 245) | (arr[:, :, 2] < 245)
        x_bands = _find_3_bands(nonwhite.any(axis=0))
        y_bands = _find_3_bands(nonwhite.any(axis=1))

        idx = 0
        for r, (y1, y2) in enumerate(y_bands):
            for c, (x1, x2) in enumerate(x_bands):
                name = icon_names[idx]
                idx += 1
                # Komşu ikona değmeden +10px güvenli marj ekle
                pad = 10
                bx1 = max(0, x1 - pad)
                by1 = max(0, y1 - pad)
                bx2 = min(im.width, x2 + 1 + pad)
                by2 = min(im.height, y2 + 1 + pad)
                cell = im.crop((bx1, by1, bx2, by2))
                icon_rgba = _extract_transparent_icon(cell, target_size=256)
                out_path = OUT_ICONS / f"{name}.webp"
                icon_rgba.save(out_path, "WEBP", quality=92, method=4)
                outputs.append(out_path)
        print(f"  [OK] {sheet_name} -> 9 ikon ({len(x_bands)}x{len(y_bands)})")
    return outputs


def _extract_circular_wheel(quad_rgb: Image.Image, target_size: int = 512) -> Image.Image:
    """
    game_cards_set2_4lu.png sol-alt hücresindeki 6 dilimli Usturlap Adım Çarkı'nı
    kusursuz dairesel şeffaf alpha kırpımı ile çıkarır (alpha == 0 köşeler).
    """
    arr = np.array(quad_rgb.convert("RGB"), dtype=np.int16)
    bg = arr[8, 8]
    diff = np.abs(arr - bg).max(axis=2) > 22
    ys, xs = np.where(diff)
    x1, y1, x2, y2 = int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())
    cx = (x1 + x2) / 2.0
    cy = (y1 + y2) / 2.0
    radius = min(x2 - x1, y2 - y1) / 2.0 - 1.0  # koyu dış hale kırpımı

    # 4x supersampling anti-aliased dairesel maske
    w, h = quad_rgb.size
    yy, xx = np.ogrid[:h, :w]
    dist = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
    alpha = np.clip((radius - dist) * 1.4 + 0.5, 0.0, 1.0) * 255.0

    rgba = np.dstack([arr.astype(np.uint8), alpha.astype(np.uint8)])
    full = Image.fromarray(rgba, mode="RGBA")

    pad = int(round(radius * 0.05))
    side = int(round((radius + pad) * 2.0))
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    ox = int(round(side / 2.0 - cx))
    oy = int(round(side / 2.0 - cy))
    canvas.paste(full, (ox, oy))
    out = canvas.resize((target_size, target_size), Image.Resampling.LANCZOS)

    out_arr = np.array(out)
    out_arr[0, 0, 3] = 0
    out_arr[0, -1, 3] = 0
    out_arr[-1, 0, 3] = 0
    out_arr[-1, -1, 3] = 0
    return Image.fromarray(out_arr, mode="RGBA")


def build_surfaces_and_game_cards() -> list[Path]:
    OUT_SURFACES.mkdir(parents=True, exist_ok=True)
    OUT_GAME_CARDS.mkdir(parents=True, exist_ok=True)
    outputs: list[Path] = []

    for sheet_name, out_dir, names in QUAD_SHEETS:
        src = RAW_DIR / sheet_name
        if not src.exists():
            raise FileNotFoundError(f"Eksik ham yüzey paftası: {src}")
        im = Image.open(src).convert("RGB")
        hw, hh = im.width // 2, im.height // 2
        # Ortadaki 3px sınır çizgisi/sızıntıyı temizlemek için 4px güvenli içe kırpma
        inset = 4
        quads = [
            (0, 0, hw - inset, hh - inset),
            (hw + inset, 0, im.width, hh - inset),
            (0, hh + inset, hw - inset, im.height),
            (hw + inset, hh + inset, im.width, im.height),
        ]
        for box, out_name in zip(quads, names):
            crop = im.crop(box)
            out_path = out_dir / out_name
            if out_name == "wheel_usturlap_6.webp":
                # Usturlap çarkı için tam 512×512 kareden dairesel şeffaf kırpım
                raw_bl = im.crop((0, hh, hw, im.height))
                wheel = _extract_circular_wheel(raw_bl, target_size=512)
                wheel.save(out_path, "WEBP", quality=92, method=4)
            else:
                crop = crop.resize((512, 512), Image.Resampling.LANCZOS)
                crop.save(out_path, "WEBP", quality=88, method=4)
            outputs.append(out_path)
        print(f"  [OK] {sheet_name} -> 4 yüzey/kart")

    # Set 3 (1376×768 koyu stüdyo zemininde 4 portre kart) -> dinamik algılama
    s3_name, s3_dir, s3_files = SET3_SHEET
    s3_src = RAW_DIR / s3_name
    if not s3_src.exists():
        raise FileNotFoundError(f"Eksik ham set3 paftası: {s3_src}")
    im3 = Image.open(s3_src).convert("RGB")
    gray3 = np.array(im3, dtype=np.float32).mean(axis=2)
    h3, w3 = gray3.shape

    # Açık renkli TL, BL, BR kartlardan simetrik 2×2 portre kart kutularını otomatik tespit et
    tl_y, tl_x = np.where(gray3[: h3 // 2, : w3 // 2] > 180)
    bl_y, bl_x = np.where(gray3[h3 // 2 :, : w3 // 2] > 180)
    br_y, br_x = np.where(gray3[h3 // 2 :, w3 // 2 :] > 180)

    x_left_1, x_left_2 = int(tl_x.min()), int(tl_x.max())
    x_right_1, x_right_2 = int(br_x.min()) + w3 // 2, int(br_x.max()) + w3 // 2
    y_top_1, y_top_2 = int(tl_y.min()), int(tl_y.max())
    y_bot_1, y_bot_2 = int(bl_y.min()) + h3 // 2, int(bl_y.max()) + h3 // 2

    # Köşe yuvarlatmasından sızabilecek dış stüdyo gölgesini kesmek için 8px içe kırpma
    # (Flutter ClipRRect kart köşelerini temizce şekillendirir)
    m = 8
    set3_boxes = [
        (x_left_1 + m, y_top_1 + m, x_left_2 - m, y_top_2 - m),
        (x_right_1 + m, y_top_1 + m, x_right_2 - m, y_top_2 - m),
        (x_left_1 + m, y_bot_1 + m, x_left_2 - m, y_bot_2 - m),
        (x_right_1 + m, y_bot_1 + m, x_right_2 - m, y_bot_2 - m),
    ]
    for box, out_name in zip(set3_boxes, s3_files):
        crop = im3.crop(box)
        # 4:5 portre oranında yüksek kaliteli kart yüzeyi (480×600)
        crop = crop.resize((480, 600), Image.Resampling.LANCZOS)
        out_path = s3_dir / out_name
        crop.save(out_path, "WEBP", quality=88, method=4)
        outputs.append(out_path)
    print(f"  [OK] {s3_name} -> 4 portre oyun kartı")
    return outputs


def build_patterns() -> list[Path]:
    OUT_PATTERNS.mkdir(parents=True, exist_ok=True)
    outputs: list[Path] = []
    for stem in PATTERNS:
        src = RAW_DIR / f"{stem}.png"
        if not src.exists():
            raise FileNotFoundError(f"Eksik ham desen: {src}")
        im = Image.open(src).convert("RGB")
        if im.size != (1024, 1024):
            im = im.resize((1024, 1024), Image.Resampling.LANCZOS)
        out_path = OUT_PATTERNS / f"{stem}.webp"
        im.save(out_path, "WEBP", quality=84, method=4)
        outputs.append(out_path)
    print(f"  [OK] 4 dikişsiz desen -> assets/patterns/ (1024x1024)")
    return outputs


def build_share_backgrounds() -> list[Path]:
    OUT_SHARE_BG.mkdir(parents=True, exist_ok=True)
    outputs: list[Path] = []
    for stem in SHARE_BACKGROUNDS:
        src = RAW_DIR / f"{stem}.png"
        if not src.exists():
            raise FileNotFoundError(f"Eksik ham paylaşım arka planı: {src}")
        im = Image.open(src).convert("RGB")
        out_path = OUT_SHARE_BG / f"{stem}.webp"
        im.save(out_path, "WEBP", quality=88, method=4)
        outputs.append(out_path)
    print(f"  [OK] 9 paylaşım arka planı -> assets/share_backgrounds/")
    return outputs


def _generate_qa_sheets(
    icons: Sequence[Path],
    cards: Sequence[Path],
    patterns: Sequence[Path],
    shares: Sequence[Path],
) -> None:
    qa_dir = PROJECT_ROOT / "mockups" / "visual_kit_qa"
    qa_dir.mkdir(parents=True, exist_ok=True)

    # 1) 45 ikonu koyu zemin üzerinde 9×5 ızgarada kontrol et (beyaz hale / kesik gölge testi)
    cell = 136
    cols, rows = 9, 5
    sheet = Image.new("RGB", (cols * cell, rows * cell), (13, 19, 23))
    draw = ImageDraw.Draw(sheet)
    for idx, p in enumerate(icons):
        r, c = divmod(idx, cols)
        ic = Image.open(p).convert("RGBA").resize((96, 96), Image.Resampling.LANCZOS)
        x = c * cell + (cell - 96) // 2
        y = r * cell + 12
        sheet.paste(ic, (x, y), ic)
        draw.text((c * cell + 6, r * cell + 114), p.stem[:18], fill=(228, 236, 234))
    sheet.save(qa_dir / "qa_45_icons_dark.png")

    # 2) 16 yüzey/kart + 4 desen (5×4 ızgara)
    c2 = 220
    sheet2 = Image.new("RGB", (5 * c2, 4 * c2), (18, 26, 31))
    d2 = ImageDraw.Draw(sheet2)
    items = list(cards) + list(patterns)
    for idx, p in enumerate(items):
        r, c = divmod(idx, 5)
        im = Image.open(p).convert("RGBA")
        im.thumbnail((180, 175), Image.Resampling.LANCZOS)
        x = c * c2 + (c2 - im.width) // 2
        y = r * c2 + 12
        sheet2.paste(im, (x, y), im)
        d2.text((c * c2 + 10, r * c2 + 194), p.stem[:24], fill=(228, 236, 234))
    sheet2.save(qa_dir / "qa_16_cards_4_patterns.png")

    # 3) 9 paylaşım arka planı (9×1 şerit)
    sw, sh = 160, 295
    sheet3 = Image.new("RGB", (9 * sw, sh), (13, 19, 23))
    d3 = ImageDraw.Draw(sheet3)
    for idx, p in enumerate(shares):
        im = Image.open(p).convert("RGB").resize((144, 258), Image.Resampling.LANCZOS)
        sheet3.paste(im, (idx * sw + 8, 8))
        d3.text((idx * sw + 6, 272), p.stem.replace("share_bg_", "")[:19], fill=(228, 236, 234))
    sheet3.save(qa_dir / "qa_9_share_backgrounds.png")
    print(f"  [QA] Doğrulama paftaları kaydedildi -> {qa_dir}")


def main() -> int:
    parser = argparse.ArgumentParser(description="Kıssadan Öğren 74 WebP Görsel Kit Üreticisi")
    parser.add_argument("--qa", action="store_true", help="QA contact-sheet görsellerini üret")
    args = parser.parse_args()

    print("=== KISSADAN OGREN · VISUAL KIT BUILDER (22 RAW -> 74 WEBP) ===")
    icons = build_icons()
    cards = build_surfaces_and_game_cards()
    patterns = build_patterns()
    shares = build_share_backgrounds()

    all_out = [*icons, *cards, *patterns, *shares]
    total_kb = sum(p.stat().st_size for p in all_out) / 1024.0
    print(f"\nTOPLAM: {len(all_out)} optimize .webp üretildi ({total_kb:.1f} KB / {total_kb/1024:.2f} MB)")

    if len(all_out) != 74:
        print(f"HATA: 74 varlık bekleniyordu, {len(all_out)} üretildi!", file=sys.stderr)
        return 1

    # Şeffaflık köşe doğrulaması: 45 ikon + wheel_usturlap_6.webp
    bad_alpha: list[str] = []
    for p in [*icons, OUT_GAME_CARDS / "wheel_usturlap_6.webp"]:
        im = Image.open(p).convert("RGBA")
        w, h = im.size
        if any(im.getpixel(pt)[3] != 0 for pt in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1))):
            bad_alpha.append(p.name)
    if bad_alpha:
        print(f"HATA: Şeffaf köşe doğrulaması başarısız: {bad_alpha}", file=sys.stderr)
        return 1

    print("[OK] 45 ikon + wheel_usturlap_6.webp şeffaf köşe (alpha==0) doğrulandı.")
    if args.qa:
        _generate_qa_sheets(icons, cards, patterns, shares)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
