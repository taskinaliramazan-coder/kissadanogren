#!/usr/bin/env python3
"""Prepare transparent 3D WebP assets and normalized namaz MP3 audio files.

Reads raw source files from `assets/raw_imports/` (auto-extracting from a
provided `--zip` archive if given) and emits:
  - assets/images/garden/stage_1.webp .. stage_7.webp
  - assets/images/namaz/erkek/pose_1.webp .. pose_5.webp
  - assets/images/namaz/kadin/pose_1.webp .. pose_5.webp
  - assets/audio/namaz/*.mp3 (normalized from user-provided audio files)

Every emitted WebP is verified to have alpha == 0 on all 4 corners.
"""

from __future__ import annotations

import argparse
import os
import re
import shutil
import sys
import zipfile
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
RAW_DIR = ROOT / "assets" / "raw_imports"
GARDEN_OUT = ROOT / "assets" / "images" / "garden"
NAMAZ_MALE_OUT = ROOT / "assets" / "images" / "namaz" / "erkek"
NAMAZ_FEMALE_OUT = ROOT / "assets" / "images" / "namaz" / "kadin"
AUDIO_OUT = ROOT / "assets" / "audio" / "namaz"


def _find_raw_file(candidates: list[str], patterns: list[str]) -> Path | None:
    if not RAW_DIR.exists():
        return None
    for name in candidates:
        p = RAW_DIR / name
        if p.exists():
            return p
    for p in sorted(RAW_DIR.iterdir()):
        if not p.is_file():
            continue
        low = p.name.lower()
        if all(re.search(pat, low) for pat in patterns):
            return p
    return None


def _decontaminate_edges(rgba: np.ndarray, radius: int = 2) -> np.ndarray:
    """Replace fringe RGB on semi-transparent boundary pixels with nearby opaque color."""
    out = rgba.copy()
    alpha = out[:, :, 3]
    opaque = (alpha >= 235).astype(np.uint8)
    fringe = (alpha > 0) & (alpha < 235)
    if not np.any(fringe) or not np.any(opaque):
        return out

    rgb = out[:, :, :3].astype(np.float32)
    mask_f = opaque.astype(np.float32)
    ksize = radius * 2 + 1
    w_sum = cv2.GaussianBlur(mask_f, (ksize, ksize), sigmaX=radius * 0.85)
    valid = fringe & (w_sum > 1e-4)
    for c in range(3):
        c_sum = cv2.GaussianBlur(rgb[:, :, c] * mask_f, (ksize, ksize), sigmaX=radius * 0.85)
        filled = np.where(valid, c_sum / np.maximum(w_sum, 1e-4), rgb[:, :, c])
        # Blend more strongly toward interior color as pixel becomes more transparent.
        blend = np.clip((235.0 - alpha.astype(np.float32)) / 200.0, 0.0, 0.92)
        out[:, :, c] = np.where(
            valid,
            np.clip(rgb[:, :, c] * (1.0 - blend) + filled * blend, 0, 255),
            out[:, :, c],
        ).astype(np.uint8)
    out[:, :, :3][alpha == 0] = 0
    return out


def _is_pure_white_bg(rgb: np.ndarray) -> bool:
    """Detect whether all 4 corners are near-pure white (single render on white studio bg)."""
    h, w, _ = rgb.shape
    patches = [
        rgb[:16, :16],
        rgb[:16, max(0, w - 16):],
        rgb[max(0, h - 16):, :16],
        rgb[max(0, h - 16):, max(0, w - 16):],
    ]
    for p in patches:
        arr = p.astype(np.int16)
        if float(arr.min(axis=2).mean()) < 242.0 or float((arr.max(axis=2) - arr.min(axis=2)).mean()) > 10.0:
            return False
    return True


def _remove_white_background(
    rgb: np.ndarray,
    preserve_white_garments: bool = False,
    remove_pot_floor_shadow: bool = False,
) -> np.ndarray:
    """Edge flood-fill + closed pure-white loop cleanup + smooth anti-aliased alpha."""
    h, w, _ = rgb.shape
    arr = rgb.astype(np.int16)
    max_c = arr.max(axis=2)
    min_c = arr.min(axis=2)
    chroma = max_c - min_c
    lum = arr.mean(axis=2)

    # Candidate white background pixels (generous enough to catch JPEG near-white studio backdrop).
    min_thresh = 238 if preserve_white_garments else 234
    chroma_thresh = 10 if preserve_white_garments else 13
    bg_cand = (min_c >= min_thresh) & (chroma <= chroma_thresh)

    if remove_pot_floor_shadow:
        # In studio renders of dark slate olive pots on white, soft floor cast shadows sit in the
        # lower ~26% of the canvas (below the foliage canopy) with luminance >= 145 and low chroma.
        lower_zone = np.zeros((h, w), dtype=bool)
        lower_zone[int(h * 0.74):, :] = True
        floor_shadow = lower_zone & (lum >= 145) & (chroma <= 24)
        bg_cand |= floor_shadow

    num_labels, labels, stats, _ = cv2.connectedComponentsWithStats(bg_cand.astype(np.uint8), connectivity=4)

    border_labels = set()
    border_labels.update(labels[0, :].tolist())
    border_labels.update(labels[h - 1, :].tolist())
    border_labels.update(labels[:, 0].tolist())
    border_labels.update(labels[:, w - 1].tolist())
    border_labels.discard(0)

    is_bg = np.isin(labels, list(border_labels))

    if remove_pot_floor_shadow:
        bg_dil = cv2.dilate(is_bg.astype(np.uint8), np.ones((7, 7), np.uint8), iterations=1) > 0
        lower_zone = np.zeros((h, w), dtype=bool)
        lower_zone[int(h * 0.74):, :] = True
        shadow_rim = lower_zone & bg_dil & (~is_bg) & (lum >= 115) & (chroma <= 26)
        is_bg |= shadow_rim

    # Remove enclosed pure-white gaps (between foliage branches or arms/legs) while preserving bright cloth.
    if not preserve_white_garments:
        pure_white = (min_c >= 245) & (chroma <= 7) & (~is_bg)
        n2, l2, s2, _ = cv2.connectedComponentsWithStats(pure_white.astype(np.uint8), connectivity=4)
        for lbl in range(1, n2):
            if s2[lbl, cv2.CC_STAT_AREA] >= 36:
                is_bg |= (l2 == lbl)
    else:
        pure_white = (min_c >= 249) & (chroma <= 5) & (~is_bg)
        n2, l2, s2, _ = cv2.connectedComponentsWithStats(pure_white.astype(np.uint8), connectivity=4)
        for lbl in range(1, n2):
            if s2[lbl, cv2.CC_STAT_AREA] >= 120:
                is_bg |= (l2 == lbl)

    # Drop tiny disconnected dust pixels in background.
    fg_bin = (~is_bg).astype(np.uint8)
    nf, lf, sf, _ = cv2.connectedComponentsWithStats(fg_bin, connectivity=8)
    if nf > 1:
        areas = sf[1:, cv2.CC_STAT_AREA]
        keep_thresh = max(18, int(areas.max() * 0.00003))
        for lbl in range(1, nf):
            if sf[lbl, cv2.CC_STAT_AREA] < keep_thresh:
                is_bg |= (lf == lbl)

    # Soft feathering ONLY on the 2px boundary right next to background where luminance is high.
    fg_mask = (~is_bg).astype(np.uint8)
    dist_fg = cv2.distanceTransform(fg_mask, cv2.DIST_L2, 3)

    alpha = np.where(is_bg, 0.0, 255.0).astype(np.float32)
    edge_band = (~is_bg) & (dist_fg <= 2.8) & (lum >= 202) & (chroma <= 20)
    whiteness = np.clip((lum - 202.0) / 46.0, 0.0, 1.0)
    edge_alpha = 255.0 * (1.0 - whiteness * np.clip((2.8 - dist_fg) / 2.4, 0.0, 1.0))
    alpha = np.where(edge_band, np.minimum(alpha, edge_alpha), alpha)

    rim = (dist_fg <= 1.8) & (alpha > 0)
    blurred = cv2.GaussianBlur(alpha, (3, 3), 0.65)
    alpha = np.where(rim, np.minimum(alpha, blurred), alpha)
    alpha[is_bg] = 0.0

    rgba = np.dstack([rgb, np.clip(alpha, 0, 255).astype(np.uint8)])
    return _decontaminate_edges(rgba, radius=3)


def _remove_checkerboard_background(rgb: np.ndarray) -> np.ndarray:
    """Remove neutral gray/white embedded JPEG checkerboard while preserving olive leaves & pots."""
    h, w, _ = rgb.shape
    arr = rgb.astype(np.int16)
    max_c = arr.max(axis=2)
    min_c = arr.min(axis=2)
    chroma = max_c - min_c
    lum = arr.mean(axis=2)

    # Estimate checkerboard dark and light tile medians from pure top border bands.
    sample = np.concatenate([arr[:32, :min(300, w)], arr[:32, max(0, w - 300):]], axis=1)
    s_lum = sample.mean(axis=2)
    s_chroma = sample.max(axis=2) - sample.min(axis=2)
    neutral_s = s_lum[s_chroma <= 8]
    if neutral_s.size < 100:
        dark_med, light_med = 200.0, 253.0
    else:
        mid = 0.5 * (float(np.percentile(neutral_s, 10)) + float(np.percentile(neutral_s, 95)))
        dark_vals = neutral_s[neutral_s < mid]
        light_vals = neutral_s[neutral_s >= mid]
        dark_med = float(np.median(dark_vals)) if dark_vals.size else 200.0
        light_med = float(np.median(light_vals)) if light_vals.size else 253.0

    # Broad neutral candidate for edge-connected outer checkerboard.
    # Pots are dark slate (lum < 115), bark is warm brown (R > B + 8, lum < 160),
    # olive leaves are sage green (G >= R, G > B + 5).
    r = arr[:, :, 0]
    g = arr[:, :, 1]
    b = arr[:, :, 2]
    greenish = (g - r >= 4) | (g - b >= 7)
    warm_wood = (r - b >= 8)

    outer_cand = (
        (lum >= dark_med - 22)
        & (chroma <= 11)
        & (~greenish)
        & (~warm_wood)
    )
    num_l, labels, _, _ = cv2.connectedComponentsWithStats(outer_cand.astype(np.uint8), connectivity=4)
    border_labels = set()
    border_labels.update(labels[0, :].tolist())
    border_labels.update(labels[h - 1, :].tolist())
    border_labels.update(labels[:, 0].tolist())
    border_labels.update(labels[:, w - 1].tolist())
    border_labels.discard(0)
    is_bg = np.isin(labels, list(border_labels))

    # Locate the dark slate pot region so we never eat bright specular rim pixels inside the pot.
    dark_pot = (lum < 110) & (g >= r - 2)
    pot_rows = np.where(dark_pot.sum(axis=1) > w * 0.16)[0]
    pot_top_y = int(pot_rows[0]) if pot_rows.size > 0 else int(h * 0.65)

    # Interior checkerboard holes caught inside the dense olive tree canopy.
    # Strictly match neutral gray/white pixels close to dark_med or light_med (or JPEG tile-edge blend between them).
    above_pot = np.zeros((h, w), dtype=bool)
    above_pot[: max(0, pot_top_y + 16), :] = True

    interior_cand = (
        above_pot
        & (~is_bg)
        & (chroma <= 6)
        & (
            (np.abs(lum - dark_med) <= 15)
            | (np.abs(lum - light_med) <= 12)
            | ((lum >= dark_med - 8) & (lum <= light_med + 4) & (chroma <= 4))
        )
        & (np.abs(g - r) <= 3)
        & (np.abs(g - b) <= 4)
    )
    # Keep tiny 1-3px warm highlights inside foliage; clear actual gaps (>= 5 px).
    ni, li, si, _ = cv2.connectedComponentsWithStats(interior_cand.astype(np.uint8), connectivity=4)
    for lbl in range(1, ni):
        area = si[lbl, cv2.CC_STAT_AREA]
        if area >= 5:
            is_bg |= (li == lbl)

    # Second pass: thin 1px JPEG compression ring right next to detected checkerboard pixels.
    bg_dil = cv2.dilate(is_bg.astype(np.uint8), np.ones((3, 3), np.uint8), iterations=1) > 0
    ring_bg = (
        bg_dil
        & (~is_bg)
        & above_pot
        & (chroma <= 9)
        & (lum >= dark_med - 18)
        & ((g - b) <= 5)
        & ((r - b) <= 6)
    )
    is_bg |= ring_bg

    # Soft bottom shadow cleanup under pot (neutral gray JPEG checkerboard edges).
    below_pot = np.zeros((h, w), dtype=bool)
    below_pot[max(0, h - int(h * 0.08)):, :] = True
    shadow_edge = below_pot & bg_dil & (chroma <= 7) & (lum >= dark_med - 28)
    is_bg |= shadow_edge

    # Drop tiny disconnected floating background/JPEG dust specks far from the main tree.
    fg_bin = (~is_bg).astype(np.uint8)
    nf, lf, sf, _ = cv2.connectedComponentsWithStats(fg_bin, connectivity=8)
    if nf > 1:
        areas = sf[1:, cv2.CC_STAT_AREA]
        keep_thresh = max(14, int(areas.max() * 0.00004))
        for lbl in range(1, nf):
            if sf[lbl, cv2.CC_STAT_AREA] < keep_thresh:
                is_bg |= (lf == lbl)

    # Anti-alias silhouette boundary gently.
    fg_mask = (~is_bg).astype(np.uint8)
    dist_fg = cv2.distanceTransform(fg_mask, cv2.DIST_L2, 3)
    alpha = np.where(is_bg, 0.0, 255.0).astype(np.float32)

    edge_neutral = (~is_bg) & (dist_fg <= 2.2) & (chroma <= 13) & (lum >= dark_med - 26)
    neutrality = np.clip((13.0 - chroma) / 10.0, 0.0, 1.0)
    bright_factor = np.clip((lum - (dark_med - 26.0)) / 50.0, 0.0, 1.0)
    fade = neutrality * bright_factor * np.clip((2.2 - dist_fg) / 1.9, 0.0, 1.0)
    alpha = np.where(edge_neutral, alpha * (1.0 - 0.85 * fade), alpha)

    rim = (dist_fg <= 1.5) & (alpha > 0)
    blurred = cv2.GaussianBlur(alpha, (3, 3), 0.55)
    alpha = np.where(rim, np.minimum(alpha, blurred), alpha)
    alpha[is_bg] = 0.0

    rgba = np.dstack([rgb, np.clip(alpha, 0, 255).astype(np.uint8)])
    return _decontaminate_edges(rgba, radius=3)


def _split_horizontal_segments(rgb: np.ndarray, expected: int, is_checker: bool) -> list[tuple[int, int]]:
    h, w, _ = rgb.shape
    arr = rgb.astype(np.int16)
    if is_checker:
        fg = (arr.mean(axis=2) < 160) | ((arr.max(axis=2) - arr.min(axis=2)) > 14)
    else:
        fg = arr.min(axis=2) < 238
    col = fg.sum(axis=0)
    segs: list[tuple[int, int]] = []
    in_seg = False
    start = 0
    for x in range(w):
        if col[x] > 8 and not in_seg:
            start = x
            in_seg = True
        elif col[x] <= 8 and in_seg:
            if x - start > 24:
                segs.append((start, x))
            in_seg = False
    if in_seg and w - start > 24:
        segs.append((start, w))

    if len(segs) != expected:
        step = w / expected
        return [(int(round(i * step)), int(round((i + 1) * step))) for i in range(expected)]

    # Expand cuts to midpoints between neighboring segments so soft edges never clip.
    boxes: list[tuple[int, int]] = []
    for i in range(expected):
        left = 0 if i == 0 else (segs[i - 1][1] + segs[i][0]) // 2
        right = w if i == expected - 1 else (segs[i][1] + segs[i + 1][0]) // 2
        boxes.append((left, right))
    return boxes


def _bbox_alpha(rgba: np.ndarray, thresh: int = 18) -> tuple[int, int, int, int]:
    ys, xs = np.where(rgba[:, :, 3] >= thresh)
    if ys.size == 0:
        return (0, 0, rgba.shape[1], rgba.shape[0])
    return (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)


def _place_on_canvas(
    rgba: np.ndarray,
    canvas_size: int,
    scale: float,
    bottom_margin: int,
) -> Image.Image:
    x0, y0, x1, y1 = _bbox_alpha(rgba, thresh=14)
    crop = rgba[y0:y1, x0:x1]
    cw, ch = crop.shape[1], crop.shape[0]
    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))

    # Guard against exceeding canvas margins.
    max_w = canvas_size - 28
    max_h = canvas_size - bottom_margin - 20
    if nw > max_w or nh > max_h:
        fit = min(max_w / nw, max_h / nh)
        nw = max(1, int(round(nw * fit)))
        nh = max(1, int(round(nh * fit)))

    pil_crop = Image.fromarray(crop, mode="RGBA").resize((nw, nh), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    px = (canvas_size - nw) // 2
    py = canvas_size - bottom_margin - nh
    canvas.alpha_composite(pil_crop, (px, py))
    return canvas


def _verify_transparent_corners(path: Path) -> None:
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    corners = [
        im.getpixel((0, 0))[3],
        im.getpixel((w - 1, 0))[3],
        im.getpixel((0, h - 1))[3],
        im.getpixel((w - 1, h - 1))[3],
    ]
    if any(a != 0 for a in corners):
        raise RuntimeError(f"Non-transparent corner alpha in {path}: {corners}")


def process_namaz_strip(src: Path, out_dir: Path, canvas_size: int = 640) -> list[Path]:
    out_dir.mkdir(parents=True, exist_ok=True)
    rgb = np.array(Image.open(src).convert("RGB"))
    splits = _split_horizontal_segments(rgb, expected=5, is_checker=False)
    cutouts = [_remove_white_background(rgb[:, l:r]) for (l, r) in splits]

    # Compute ONE uniform scale from tallest/widest pose so standing vs sujud keep natural proportions!
    bboxes = [_bbox_alpha(c, thresh=16) for c in cutouts]
    max_h = max(y1 - y0 for (_, y0, _, y1) in bboxes)
    max_w = max(x1 - x0 for (x0, _, x1, _) in bboxes)
    bottom_margin = 30
    scale = min((canvas_size - bottom_margin - 28) / max_h, (canvas_size - 40) / max_w)

    saved: list[Path] = []
    for idx, cut in enumerate(cutouts, start=1):
        canvas = _place_on_canvas(cut, canvas_size=canvas_size, scale=scale, bottom_margin=bottom_margin)
        out_path = out_dir / f"pose_{idx}.webp"
        canvas.save(out_path, format="WEBP", quality=92, method=6)
        _verify_transparent_corners(out_path)
        saved.append(out_path)
    return saved


def _measure_pot_width(rgba: np.ndarray) -> float:
    """Measure opaque width near the lower pot rim for consistent visual alignment."""
    _, y0, _, y1 = _bbox_alpha(rgba, thresh=20)
    h = y1 - y0
    if h <= 10:
        return float(rgba.shape[1])
    # Sample around lower 12% of the object (solid slate cylinder).
    row_y = max(y0, min(y1 - 1, y1 - max(8, int(h * 0.12))))
    xs = np.where(rgba[row_y, :, 3] >= 128)[0]
    return float(xs.max() - xs.min() + 1) if xs.size > 0 else float(rgba.shape[1])


def process_namaz_female_individual(
    single_paths: dict[int, Path],
    strip_fallback: Path | None,
    out_dir: Path,
    canvas_size: int = 640,
) -> list[Path]:
    """Process individual single-pose pure-white-background female namaz renders (no strip slicing)."""
    out_dir.mkdir(parents=True, exist_ok=True)
    strip_cutouts: list[np.ndarray] | None = None
    if len(single_paths) < 5 and strip_fallback is not None:
        rgb_strip = np.array(Image.open(strip_fallback).convert("RGB"))
        splits = _split_horizontal_segments(rgb_strip, expected=5, is_checker=False)
        strip_cutouts = [_remove_white_background(rgb_strip[:, l:r], preserve_white_garments=True) for (l, r) in splits]

    cutouts: list[tuple[int, np.ndarray, bool]] = []
    for idx in range(1, 6):
        if idx in single_paths:
            rgb = np.array(Image.open(single_paths[idx]).convert("RGB"))
            cut = _remove_white_background(rgb, preserve_white_garments=True)
            cutouts.append((idx, cut, True))
        elif strip_cutouts is not None:
            cutouts.append((idx, strip_cutouts[idx - 1], False))
        else:
            raise RuntimeError(f"Missing female pose_{idx} source image")

    # Normalize each pose cleanly on the same bottom baseline so standing/ruku/sujud look balanced and crisp
    # without clipping hands, sleeves, or skirts.
    target_heights = {
        1: 0.88,  # Kiyam (standing)
        2: 0.86,  # Kiyam / İftitah
        3: 0.72,  # Ruku (bending)
        4: 0.56,  # Secde (prostration)
        5: 0.66,  # Ka'de / Oturuş
    }
    bottom_margin = 30
    saved: list[Path] = []
    for idx, cut, _is_single in cutouts:
        x0, y0, x1, y1 = _bbox_alpha(cut, thresh=14)
        cw = max(1, x1 - x0)
        ch = max(1, y1 - y0)
        avail_h = (canvas_size - bottom_margin - 26) * target_heights.get(idx, 0.82)
        avail_w = canvas_size - 44
        sc = min(avail_h / ch, avail_w / cw)
        canvas = _place_on_canvas(cut, canvas_size=canvas_size, scale=sc, bottom_margin=bottom_margin)
        out_path = out_dir / f"pose_{idx}.webp"
        canvas.save(out_path, format="WEBP", quality=92, method=6)
        _verify_transparent_corners(out_path)
        saved.append(out_path)
    return saved


def process_olive_garden(strip_src: Path, stage6_src: Path, stage7_src: Path, canvas_size: int = 720) -> list[Path]:
    GARDEN_OUT.mkdir(parents=True, exist_ok=True)
    rgb_strip = np.array(Image.open(strip_src).convert("RGB"))
    splits = _split_horizontal_segments(rgb_strip, expected=5, is_checker=True)
    cuts_1_5 = [_remove_checkerboard_background(rgb_strip[:, l:r]) for (l, r) in splits]

    rgb_6 = np.array(Image.open(stage6_src).convert("RGB"))
    rgb_7 = np.array(Image.open(stage7_src).convert("RGB"))
    cut_6 = (
        _remove_white_background(rgb_6, remove_pot_floor_shadow=True)
        if _is_pure_white_bg(rgb_6)
        else _remove_checkerboard_background(rgb_6)
    )
    cut_7 = (
        _remove_white_background(rgb_7, remove_pot_floor_shadow=True)
        if _is_pure_white_bg(rgb_7)
        else _remove_checkerboard_background(rgb_7)
    )

    all_cuts = [*cuts_1_5, cut_6, cut_7]
    bottom_margin = 34

    # Stages 1-5 come from the same 4128x1024 render sheet and share exact pot geometry.
    # Scale stages 1-5 to a shared pot scale where stage 5 canopy fills ~72% of canvas height,
    # while stage 6 fills ~86% and stage 7 fills ~92% — balanced pot base and zero clipped leaves!
    s5_box = _bbox_alpha(cuts_1_5[4], thresh=16)
    s5_h = s5_box[3] - s5_box[1]
    scale_1_5 = (canvas_size * 0.72) / max(1, s5_h)
    pot_1_5 = _measure_pot_width(cuts_1_5[4]) * scale_1_5

    saved: list[Path] = []
    for idx, cut in enumerate(all_cuts, start=1):
        if idx <= 5:
            sc = scale_1_5
        else:
            x0, y0, x1, y1 = _bbox_alpha(cut, thresh=16)
            ch, cw = (y1 - y0), (x1 - x0)
            target_h = canvas_size * (0.86 if idx == 6 else 0.91)
            fit_sc = min(target_h / max(1, ch), (canvas_size - 48) / max(1, cw))
            pot_sc = (pot_1_5 * 0.94) / max(1.0, _measure_pot_width(cut))
            sc = min(fit_sc, max(fit_sc * 0.90, pot_sc))

        canvas = _place_on_canvas(cut, canvas_size=canvas_size, scale=sc, bottom_margin=bottom_margin)
        out_path = GARDEN_OUT / f"stage_{idx}.webp"
        canvas.save(out_path, format="WEBP", quality=92, method=6)
        _verify_transparent_corners(out_path)
        saved.append(out_path)
    return saved


def process_namaz_audio() -> list[Path]:
    AUDIO_OUT.mkdir(parents=True, exist_ok=True)
    keywords = ("iftitah", "kiyam", "ruku", "ruhu", "kavme", "secde", "celse", "kade", "selam")
    exts = (".mp3", ".ogg", ".m4a", ".wav")
    copied: list[Path] = []
    if not RAW_DIR.exists():
        return copied

    for p in sorted(RAW_DIR.iterdir()):
        if not p.is_file():
            continue
        low = p.name.lower()
        if not low.endswith(exts):
            continue
        if not any(k in low for k in keywords):
            continue
        # Normalize double extension like `.ogg.mp3` -> `.mp3` when real payload is MP3/ID3.
        header = p.read_bytes()[:12]
        clean_name = re.sub(r"\.(ogg|wav|m4a)\.mp3$", ".mp3", low)
        if clean_name.endswith(".mp3") and header.startswith(b"OggS"):
            clean_name = clean_name[:-4] + ".ogg"
        clean_name = clean_name.replace("ruhu", "ruku").replace(" ", "_")
        dest = AUDIO_OUT / clean_name
        shutil.copy2(p, dest)
        copied.append(dest)
    return copied


def build_contact_sheet(
    garden_paths: list[Path],
    male_paths: list[Path],
    female_paths: list[Path],
    out_path: Path,
) -> None:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    cell = 200
    cols = 7
    rows = 4  # garden dark, garden light, male dark, female dark
    w = cols * cell + 20
    h = rows * (cell + 26) + 20
    sheet = Image.new("RGB", (w, h), (13, 19, 23))
    draw = ImageDraw.Draw(sheet)

    def draw_row(row_idx: int, paths: list[Path], bg_rgb: tuple[int, int, int], label_prefix: str) -> None:
        ry = 10 + row_idx * (cell + 26)
        draw.rectangle([10, ry + 18, 10 + len(paths) * cell, ry + 18 + cell], fill=bg_rgb)
        for ci, p in enumerate(paths):
            cx = 10 + ci * cell
            im = Image.open(p).convert("RGBA")
            im.thumbnail((cell - 12, cell - 12), Image.Resampling.LANCZOS)
            tile = Image.new("RGBA", (cell, cell), (*bg_rgb, 255))
            tile.alpha_composite(im, ((cell - im.width) // 2, cell - im.height - 6))
            sheet.paste(tile.convert("RGB"), (cx, ry + 18))
            draw.text((cx + 6, ry + 2), f"{label_prefix} {p.stem}", fill=(220, 232, 228))

    draw_row(0, garden_paths, (13, 19, 23), "DARK")
    draw_row(1, garden_paths, (242, 244, 242), "LIGHT")
    draw_row(2, male_paths, (21, 30, 36), "MALE")
    draw_row(3, female_paths, (21, 30, 36), "FEM")
    sheet.save(out_path, format="PNG")


def maybe_extract_zip(zip_path: Path | None) -> None:
    if zip_path is None or not zip_path.exists():
        return
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(zip_path, "r") as z:
        for info in z.infolist():
            if info.is_dir():
                continue
            base = os.path.basename(info.filename)
            if not base:
                continue
            (RAW_DIR / base).write_bytes(z.read(info.filename))


def main() -> int:
    parser = argparse.ArgumentParser(description="Prepare transparent 3D assets & namaz audio.")
    parser.add_argument("--zip", type=Path, default=None, help="Optional ZIP archive to extract into assets/raw_imports/")
    parser.add_argument("--contact-sheet", type=Path, default=None, help="Optional path to save dual-backdrop QA contact sheet")
    args = parser.parse_args()

    maybe_extract_zip(args.zip)

    olive_1_5 = _find_raw_file(
        ["olive_stages_1_5.png", "evre 1-5.jpg", "evre 1-5.png"],
        [r"(olive|evre)", r"1.?5"],
    )
    olive_6 = _find_raw_file(
        ["olive_stage_6.png", "evre 6.jpg", "evre 6.png"],
        [r"(olive|evre)", r"6"],
    )
    olive_7 = _find_raw_file(
        ["olive_stage_7.png", "evre 7.jpg", "evre 7.png"],
        [r"(olive|evre)", r"7"],
    )
    male_5 = _find_raw_file(
        ["namaz_erkek_5li.png", "erkek namaz.jpg", "erkek namaz.png"],
        [r"erkek"],
    )
    female_singles: dict[int, Path] = {}
    for idx in range(1, 6):
        p_single = _find_raw_file(
            [f"kadin_pose_{idx}.png", f"kadin_pose_{idx}.jpg", f"kadin_pose_{idx}.png.jpg"],
            [r"kad[ıi]n", rf"pose.*{idx}"],
        )
        if p_single is not None:
            female_singles[idx] = p_single

    female_5 = _find_raw_file(
        ["namaz_kadin_5li.png", "namaz kadın.jpg", "namaz kadin.jpg", "namaz kadın.png"],
        [r"namaz.*kad[ıi]n"],
    )

    missing = [
        name
        for name, p in [
            ("olive_stages_1_5", olive_1_5),
            ("olive_stage_6", olive_6),
            ("olive_stage_7", olive_7),
            ("namaz_erkek_5li", male_5),
        ]
        if p is None
    ]
    if not female_singles and female_5 is None:
        missing.append("namaz_kadin_5li_or_kadin_pose_1..5")
    if missing:
        print(f"ERROR: Missing raw images in {RAW_DIR}: {missing}", file=sys.stderr)
        return 1

    garden = process_olive_garden(olive_1_5, olive_6, olive_7)
    male = process_namaz_strip(male_5, NAMAZ_MALE_OUT)
    if female_singles:
        female = process_namaz_female_individual(female_singles, female_5, NAMAZ_FEMALE_OUT)
    else:
        assert female_5 is not None
        female = process_namaz_strip(female_5, NAMAZ_FEMALE_OUT)
    audios = process_namaz_audio()

    print(f"OK garden ({len(garden)}): " + ", ".join(f"{p.name}({p.stat().st_size//1024}KB)" for p in garden))
    print(f"OK male   ({len(male)}): " + ", ".join(f"{p.name}({p.stat().st_size//1024}KB)" for p in male))
    print(f"OK female ({len(female)}): " + ", ".join(f"{p.name}({p.stat().st_size//1024}KB)" for p in female))
    print(f"OK audio  ({len(audios)}): " + ", ".join(f"{p.name}({p.stat().st_size//1024}KB)" for p in audios))

    if args.contact_sheet:
        build_contact_sheet(garden, male, female, args.contact_sheet)
        print(f"OK contact sheet: {args.contact_sheet}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
