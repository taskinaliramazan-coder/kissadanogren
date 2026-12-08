#!/usr/bin/env python3
"""
Kıssadan Öğren — Medya Kiti Sonlandırıcı
========================================
1. 40 adet 1080x2340 ekran görüntüsünden 2 yüksek çözünürlüklü etiketli katalog sayfası üretir
   (`media_kit/00_KATALOG_SAYFA_1.jpg`, `media_kit/00_KATALOG_SAYFA_2.jpg`).
2. 5 adet canlı 30fps B-Roll klibini yumuşak crossfade geçişlerle birleştirerek:
   - `media_kit/02_ekran_kayitlari_mp4/00_HAM_EKRAN_TURU_1080x2340.mp4` (saf çerçevesiz telefon)
   - `media_kit/02_ekran_kayitlari_mp4/00_TAM_TANITIM_TURU_9x16.mp4` (Reels/Shorts 1080x1920 şık gölgeli çerçeve)
   dosyalarını üretir.
"""

from __future__ import annotations

from pathlib import Path
import subprocess

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
MEDIA_DIR = ROOT / "media_kit"
SHOTS_DIR = MEDIA_DIR / "01_ekran_goruntuleri"
VIDEOS_DIR = MEDIA_DIR / "02_ekran_kayitlari_mp4"


def _load_font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    candidates = [
        ROOT / "assets" / "fonts" / ("PlusJakartaSans-700.ttf" if bold else "PlusJakartaSans-500.ttf"),
        Path(r"C:\Windows\Fonts\segoeui.ttf"),
    ]
    for c in candidates:
        if c.exists():
            return ImageFont.truetype(str(c), size)
    return ImageFont.load_default()


def build_contact_sheets() -> list[Path]:
    shots = sorted(SHOTS_DIR.glob("*.png"))
    if not shots:
        print("[UYARI] Ekran görüntüsü bulunamadı.")
        return []

    cols, rows = 5, 4
    per_page = cols * rows
    thumb_w, thumb_h = 320, 693
    pad_x, pad_y = 28, 34
    header_h = 92
    label_h = 34
    margin = 36

    canvas_w = margin * 2 + cols * thumb_w + (cols - 1) * pad_x
    canvas_h = margin + header_h + rows * (thumb_h + label_h) + (rows - 1) * pad_y + margin

    title_font = _load_font(34, bold=True)
    sub_font = _load_font(19, bold=False)
    label_font = _load_font(14, bold=True)

    outputs: list[Path] = []
    for page_idx in range(0, len(shots), per_page):
        chunk = shots[page_idx : page_idx + per_page]
        page_num = page_idx // per_page + 1
        canvas = Image.new("RGB", (canvas_w, canvas_h), (240, 244, 242))
        draw = ImageDraw.Draw(canvas)

        draw.text(
            (margin, margin),
            f"Kıssadan Öğren — Ekran Görüntüsü Kataloğu (Sayfa {page_num})",
            fill=(30, 42, 46),
            font=title_font,
        )
        draw.text(
            (margin, margin + 46),
            f"Toplam {len(shots)} adet 1080×2340 px gerçek Flutter ekran görüntüsü · 74 WebP Görsel Sistem · v1.1.0+3",
            fill=(84, 101, 106),
            font=sub_font,
        )

        # Yuvarlatılmış köşe maskesi
        mask = Image.new("L", (thumb_w, thumb_h), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, thumb_w, thumb_h], radius=24, fill=255)

        for i, p in enumerate(chunk):
            r = i // cols
            c = i % cols
            x = margin + c * (thumb_w + pad_x)
            y = margin + header_h + r * (thumb_h + label_h + pad_y)

            # Yumuşak gölge
            shadow = Image.new("RGBA", (thumb_w + 18, thumb_h + 18), (0, 0, 0, 0))
            ImageDraw.Draw(shadow).rounded_rectangle(
                [9, 12, thumb_w + 9, thumb_h + 12], radius=24, fill=(30, 42, 46, 42)
            )
            shadow = shadow.filter(ImageFilter.GaussianBlur(7))
            canvas.paste(shadow, (x - 9, y - 6), shadow)

            with Image.open(p) as im:
                resized = im.convert("RGB").resize((thumb_w, thumb_h), Image.Resampling.LANCZOS)
            canvas.paste(resized, (x, y), mask)

            stem = p.stem
            if len(stem) > 34:
                stem = stem[:33] + "…"
            draw.text((x + 6, y + thumb_h + 8), stem, fill=(42, 62, 68), font=label_font)

        out = MEDIA_DIR / f"00_KATALOG_SAYFA_{page_num}.jpg"
        canvas.save(out, quality=91, optimize=True)
        print(f"  [KATALOG] {out.name} ({out.stat().st_size / 1024:.0f} KB)")
        outputs.append(out)
    return outputs


def _probe_duration(path: Path) -> float:
    res = subprocess.run(
        [
            "ffprobe",
            "-v",
            "error",
            "-show_entries",
            "format=duration",
            "-of",
            "default=noprint_wrappers=1:nokey=1",
            str(path),
        ],
        capture_output=True,
        text=True,
        check=True,
    )
    return float(res.stdout.strip())


def _build_phone_backdrop_png(path: Path) -> tuple[int, int, int, int]:
    """9:16 (1080x1920) mat adaçayı-sis mavisi arka plan + yumuşak telefon gölgesi + maske."""
    W, H = 1080, 1920
    bg = Image.new("RGBA", (W, H), (235, 241, 239, 255))
    px = bg.load()
    # Yumuşak diagonal marka gradyanı (#DCEBE7 -> #F2F5F4 -> #DCE6F0)
    for y in range(H):
        ty = y / (H - 1)
        r = int(218 * (1 - ty) + 216 * ty)
        g = int(234 * (1 - ty) + 228 * ty)
        b = int(230 * (1 - ty) + 239 * ty)
        for x in range(W):
            px[x, y] = (r, g, b, 255)

    # Ortada orantılı telefon ekranı (1080:2340 oranını koru -> 780 x 1690)
    pw, ph = 780, 1690
    ox = (W - pw) // 2
    oy = (H - ph) // 2

    # Derin yumuşak gölge
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle(
        [ox - 10, oy + 18, ox + pw + 10, oy + ph + 30],
        radius=58,
        fill=(22, 36, 42, 78),
    )
    sh = sh.filter(ImageFilter.GaussianBlur(28))
    bg = Image.alpha_composite(bg, sh)

    # İnce koyu titanyum telefon dış çerçevesi (12px)
    bezel = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(bezel).rounded_rectangle(
        [ox - 12, oy - 12, ox + pw + 12, oy + ph + 12],
        radius=56,
        fill=(26, 36, 42, 255),
    )
    bg = Image.alpha_composite(bg, bezel)
    bg.convert("RGB").save(path)

    # Ekran köşe yuvarlatma alpha maskesi
    mask = Image.new("L", (pw, ph), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, pw, ph], radius=46, fill=255)
    mask.save(path.with_name("_phone_mask.png"))
    return ox, oy, pw, ph


def build_master_videos() -> None:
    clips = [
        VIDEOS_DIR / "clip_01_vakit_takvim_ve_tema.mp4",
        VIDEOS_DIR / "clip_02_kesfet_ve_sesli_kissa.mp4",
        VIDEOS_DIR / "clip_03_oyunlar_ve_usturlap.mp4",
        VIDEOS_DIR / "clip_04_ibadet_tesbih_ve_bahce.mp4",
        VIDEOS_DIR / "clip_05_cuma_kartlari_ve_kible.mp4",
    ]
    existing = [c for c in clips if c.exists() and c.stat().st_size > 10_000]
    if not existing:
        print("[UYARI] Birleştirilecek MP4 klip bulunamadı.")
        return

    # 1) Saf çerçevesiz tam ekran tur (1080x2340, 0.35s yumuşak xfade)
    raw_tour = VIDEOS_DIR / "00_HAM_EKRAN_TURU_1080x2340.mp4"
    durs = [_probe_duration(c) for c in existing]
    fade = 0.35

    inputs: list[str] = []
    for c in existing:
        inputs += ["-i", str(c)]

    if len(existing) == 1:
        fc = "[0:v]format=yuv420p[vout]"
    else:
        fc_parts: list[str] = []
        offset = max(0.2, durs[0] - fade)
        prev = "0:v"
        for idx in range(1, len(existing)):
            out_tag = "vout" if idx == len(existing) - 1 else f"xf{idx}"
            fc_parts.append(
                f"[{prev}][{idx}:v]xfade=transition=fade:duration={fade:.2f}:offset={offset:.2f}[{out_tag}]"
            )
            prev = out_tag
            offset += max(0.2, durs[idx] - fade)
        fc = ";".join(fc_parts)

    subprocess.run(
        [
            "ffmpeg",
            "-y",
            "-hide_banner",
            "-loglevel",
            "error",
            *inputs,
            "-filter_complex",
            fc,
            "-map",
            "[vout]",
            "-c:v",
            "libx264",
            "-preset",
            "medium",
            "-crf",
            "18",
            "-pix_fmt",
            "yuv420p",
            "-r",
            "30",
            "-movflags",
            "+faststart",
            str(raw_tour),
        ],
        check=True,
    )
    tour_dur = _probe_duration(raw_tour)
    print(
        f"  [MASTER-RAW] {raw_tour.name} ({tour_dur:.1f}s, "
        f"{raw_tour.stat().st_size / (1024*1024):.2f} MB)"
    )

    # 2) Reels / Shorts / TikTok 9:16 (1080x1920) şık gölgeli çerçeveli tanıtım kaydı
    bg_png = VIDEOS_DIR / "_phone_bg.png"
    ox, oy, pw, ph = _build_phone_backdrop_png(bg_png)
    mask_png = bg_png.with_name("_phone_mask.png")
    reel_tour = VIDEOS_DIR / "00_TAM_TANITIM_TURU_9x16.mp4"

    fc_reel = (
        f"[1:v]scale={pw}:{ph}:flags=lanczos,format=rgba[vid];"
        f"[2:v]format=gray[msk];"
        f"[vid][msk]alphamerge[rounded];"
        f"[0:v][rounded]overlay={ox}:{oy}:shortest=1,format=yuv420p[out]"
    )
    subprocess.run(
        [
            "ffmpeg",
            "-y",
            "-hide_banner",
            "-loglevel",
            "error",
            "-loop",
            "1",
            "-r",
            "30",
            "-t",
            f"{tour_dur:.2f}",
            "-i",
            str(bg_png),
            "-i",
            str(raw_tour),
            "-loop",
            "1",
            "-r",
            "30",
            "-t",
            f"{tour_dur:.2f}",
            "-i",
            str(mask_png),
            "-filter_complex",
            fc_reel,
            "-map",
            "[out]",
            "-t",
            f"{tour_dur:.2f}",
            "-c:v",
            "libx264",
            "-preset",
            "fast",
            "-crf",
            "18",
            "-pix_fmt",
            "yuv420p",
            "-r",
            "30",
            "-movflags",
            "+faststart",
            str(reel_tour),
        ],
        check=True,
    )
    bg_png.unlink(missing_ok=True)
    mask_png.unlink(missing_ok=True)
    print(
        f"  [MASTER-9x16] {reel_tour.name} ({_probe_duration(reel_tour):.1f}s, "
        f"{reel_tour.stat().st_size / (1024*1024):.2f} MB)"
    )


def write_readme() -> None:
    lines = [
        "KISSADAN OGREN (v1.1.0+3) — MOCKUP & ANLATIMLI VIDEO MEDYA KITI",
        "================================================================",
        "",
        "1) 01_ekran_goruntuleri/ (40 adet ham 1080x2340 PNG)",
        "   - Figma, Canva, Photoshop, Shots.so ve Play Store cercevelerine birebir uyumludur.",
        "   - Tum dosyalarin tek bakista onizlemesi: 00_KATALOG_SAYFA_1.jpg ve 00_KATALOG_SAYFA_2.jpg",
        "",
        "2) 02_ekran_kayitlari_mp4/ (30 fps H.264 MP4 — anlatimli video B-Roll)",
        "   - 00_TAM_TANITIM_TURU_9x16.mp4     : 1080x1920 Reels/Shorts/TikTok hazir tam tur (seslendirme ustune konulabilir)",
        "   - 00_HAM_EKRAN_TURU_1080x2340.mp4  : Cercevesiz saf telefon ekrani tam tur (3D mockup araclari icin)",
        "   - clip_01_vakit_takvim_ve_tema.mp4 : Vakit, takvim yapragi yirtma, kaydirma ve karanlik mod",
        "   - clip_02_kesfet_ve_sesli_kissa.mp4: Kesfet, Kissa okuyucu ve canli 'Sesli Dinle' oynatici",
        "   - clip_03_oyunlar_ve_usturlap.mp4  : 5 Ilim Oyunu, donen zarsiz Usturlap Carki ve Tabu",
        "   - clip_04_ibadet_tesbih_ve_bahce.mp4: Ibadet, Zikir Taslari, 3D Zeytin Bahcesi ve 3D Namaz",
        "   - clip_05_cuma_kartlari_ve_kible.mp4: Cuma 9:16 Kart Studyosu sablonlari ve Kible Pusulasi",
        "",
    ]
    (MEDIA_DIR / "README_MEDIA_KIT.txt").write_text("\n".join(lines), encoding="utf-8")


def main() -> int:
    print("=== MEDYA KITI SONLANDIRILIYOR ===")
    build_contact_sheets()
    build_master_videos()
    write_readme()
    print("[TAMAMLANDI] ->", MEDIA_DIR)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
