"""Flagship 2026-2027 branding & refined ambient pattern generator for Kissadan Ogren.

Generates (4x supersampled anti-aliased vector math):
1. Master 1024x1024 app icon + 512x512 Play Store icon
2. All Android mipmap-*/ic_launcher.png + adaptive drawable-*/ic_launcher_{background,foreground,monochrome}.png
3. Light & Dark Android native splash + Android 12+ splash drawables
4. Play Store 1024x500 feature graphic
5. 4 refined, whisper-delicate seamless 512x512 ambient patterns (assets/patterns/*.webp)
6. Home-screen contrast verification sheet (00_IKON_VE_ACILIS_ONIZLEME.png)
"""

from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(r"D:\important\kissadan_ogren")
RES = ROOT / "android" / "app" / "src" / "main" / "res"
ICON_ASSETS = ROOT / "assets" / "icon"
PATTERNS_DIR = ROOT / "assets" / "patterns"
STORE_OUT = ROOT / "media_kit" / "03_play_store_varliklari"
FONT_DIR = ROOT / "assets" / "fonts"


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def lerp_rgb(c1: tuple[int, int, int], c2: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    t = max(0.0, min(1.0, t))
    return (
        int(round(lerp(c1[0], c2[0], t))),
        int(round(lerp(c1[1], c2[1], t))),
        int(round(lerp(c1[2], c2[2], t))),
    )


def qbez(p0, p1, p2, steps: int = 40):
    pts = []
    for i in range(steps + 1):
        t = i / steps
        mt = 1.0 - t
        x = mt * mt * p0[0] + 2 * mt * t * p1[0] + t * t * p2[0]
        y = mt * mt * p0[1] + 2 * mt * t * p1[1] + t * t * p2[1]
        pts.append((x, y))
    return pts


def build_gradient_bg(size: int, top_left, mid, bottom_right, glow_rgb, dark_edge=True) -> Image.Image:
    """Fast smooth diagonal + radial-lit architectural background."""
    # Render at 256 then bicubic upscale for ultra-smooth zero-banding gradient
    g = 256
    img = Image.new("RGBA", (g, g))
    px = img.load()
    cx, cy = g * 0.48, g * 0.40
    for y in range(g):
        ny = y / (g - 1)
        for x in range(g):
            nx = x / (g - 1)
            t = 0.56 * nx + 0.44 * ny
            if t < 0.5:
                base = lerp_rgb(top_left, mid, t / 0.5)
            else:
                base = lerp_rgb(mid, bottom_right, (t - 0.5) / 0.5)

            # Soft radial luminous core behind open book
            dx = (x - cx) / (g * 0.56)
            dy = (y - cy) / (g * 0.56)
            d = math.sqrt(dx * dx + dy * dy)
            glow = max(0.0, 1.0 - d) ** 2.2 * 0.34
            r = int(min(255, base[0] + (glow_rgb[0] - base[0]) * glow))
            gg = int(min(255, base[1] + (glow_rgb[1] - base[1]) * glow))
            b = int(min(255, base[2] + (glow_rgb[2] - base[2]) * glow))

            if dark_edge:
                ex = (nx - 0.5) * 2.0
                ey = (ny - 0.5) * 2.0
                ed = math.sqrt(ex * ex + ey * ey)
                vig = max(0.0, (ed - 0.72) / 0.75) ** 1.8 * 0.24
                r = int(max(0, r * (1.0 - vig)))
                gg = int(max(0, gg * (1.0 - vig)))
                b = int(max(0, b * (1.0 - vig)))

            px[x, y] = (r, gg, b, 255)
    return img.resize((size, size), Image.Resampling.BICUBIC)


def draw_icon_filigree(size: int) -> Image.Image:
    """Subtle embossed 12-fold geometric compass & Seljuk rosette backdrop layer."""
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cx = cy = size * 0.5
    s = size / 1024.0

    # Delicate concentric astrolabe arcs
    for rad, alpha, width in [
        (428 * s, 20, max(1, int(round(2.4 * s)))),
        (382 * s, 16, max(1, int(round(1.6 * s)))),
        (292 * s, 14, max(1, int(round(1.4 * s)))),
    ]:
        d.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], outline=(224, 248, 243, alpha), width=width)

    # 12-point subtle Seljuk star polygon
    pts = []
    for i in range(24):
        ang = i * math.pi / 12.0 - math.pi / 2.0
        r = (412 if i % 2 == 0 else 334) * s
        pts.append((cx + r * math.cos(ang), cy + r * math.sin(ang)))
    d.polygon(pts, outline=(224, 248, 243, 18), width=max(1, int(round(2.0 * s))))

    # Inner rotated square lattice (8-point star)
    for rot_deg in (0, 45):
        sq = []
        r = 352 * s
        for i in range(4):
            ang = math.radians(rot_deg + i * 90 + 45)
            sq.append((cx + r * math.cos(ang), cy + r * math.sin(ang)))
        d.polygon(sq, outline=(195, 236, 229, 15), width=max(1, int(round(1.6 * s))))

    # Tiny compass ticks at 12 cardinal/ordinal points
    for i in range(12):
        ang = i * math.pi / 6.0 - math.pi / 2.0
        r0 = 428 * s
        r1 = 446 * s
        d.line(
            [(cx + r0 * math.cos(ang), cy + r0 * math.sin(ang)),
             (cx + r1 * math.cos(ang), cy + r1 * math.sin(ang))],
            fill=(228, 250, 246, 26),
            width=max(1, int(round(2.2 * s))),
        )
    return layer


def _map_svg_pts(pts, size: int, scale: float, dy_offset: float = 0.0):
    cx = cy = size * 0.5
    return [
        (cx + (x - 128.0) / 256.0 * size * scale,
         cy + (y - 128.0) / 256.0 * size * scale + dy_offset * size)
        for (x, y) in pts
    ]


def _rahle_left_pts():
    pts = []
    pts.extend(qbez((36, 75), (42, 67), (52, 72), 28))
    pts.append((138.6, 122))
    pts.append((186, 197))
    pts.extend(qbez((186, 197), (190, 205), (180, 205), 24))
    pts.append((156, 205))
    pts.extend(qbez((156, 205), (149, 205), (145, 199), 24))
    pts.append((105.28, 131))
    pts.append((36, 91))
    pts.extend(qbez((36, 91), (30, 85), (36, 75), 28))
    return pts


def _rahle_right_pts():
    pts = []
    pts.extend(qbez((220, 75), (214, 67), (204, 72), 28))
    pts.append((117.4, 122))
    pts.append((70, 197))
    pts.extend(qbez((70, 197), (66, 205), (76, 205), 24))
    pts.append((100, 205))
    pts.extend(qbez((100, 205), (107, 205), (111, 199), 24))
    pts.append((150.72, 131))
    pts.append((220, 91))
    pts.extend(qbez((220, 91), (226, 85), (220, 75), 28))
    return pts


def _open_book_pts():
    pts = []
    pts.extend(qbez((62, 52), (94, 68), (128, 99), 44))
    pts.extend(qbez((128, 99), (162, 68), (194, 52), 44))
    pts.extend(qbez((194, 52), (203, 47.5), (205.5, 56.5), 26))
    pts.extend(qbez((205.5, 56.5), (207.5, 64.5), (198.5, 70), 26))
    pts.extend(qbez((198.5, 70), (164, 88), (134.5, 116), 44))
    pts.extend(qbez((134.5, 116), (128, 121.5), (121.5, 116), 24))
    pts.extend(qbez((121.5, 116), (92, 88), (57.5, 70), 44))
    pts.extend(qbez((57.5, 70), (48.5, 64.5), (50.5, 56.5), 26))
    pts.extend(qbez((50.5, 56.5), (53, 47.5), (62, 52), 26))
    return pts


def _star_spark_pts(cx_svg: float, cy_svg: float, outer_r: float, inner_r: float, points: int = 8):
    pts = []
    for i in range(points * 2):
        ang = i * math.pi / points - math.pi / 2.0
        r = outer_r if i % 2 == 0 else inner_r
        pts.append((cx_svg + r * math.cos(ang), cy_svg + r * math.sin(ang)))
    return pts


def _gradient_polygon(size: int, pts, c_start, c_end, angle_deg: float = 45.0) -> Image.Image:
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).polygon(pts, fill=255)
    # Build small linear gradient rotated
    g = 128
    rad = math.radians(angle_deg)
    dx, dy = math.cos(rad), math.sin(rad)
    grad = Image.new("RGBA", (g, g))
    px = grad.load()
    for y in range(g):
        ny = (y / (g - 1)) - 0.5
        for x in range(g):
            nx = (x / (g - 1)) - 0.5
            t = max(0.0, min(1.0, 0.5 + (nx * dx + ny * dy)))
            col = lerp_rgb(c_start, c_end, t)
            px[x, y] = (col[0], col[1], col[2], 255)
    grad = grad.resize((size, size), Image.Resampling.BICUBIC)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(grad, (0, 0), mask)
    return out


def _drop_shadow(layer: Image.Image, blur: float, offset: tuple[int, int], alpha_scale: float = 0.45, color=(6, 18, 24)) -> Image.Image:
    alpha = layer.split()[3]
    sh_alpha = alpha.point(lambda a: int(a * alpha_scale))
    sh = Image.new("RGBA", layer.size, (color[0], color[1], color[2], 0))
    sh.putalpha(sh_alpha)
    shifted = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    shifted.paste(sh, offset)
    return shifted.filter(ImageFilter.GaussianBlur(radius=blur))


def render_rahle_foreground(out_size: int, scale: float = 0.68, dy_offset: float = 0.025, monochrome: bool = False) -> Image.Image:
    """Render supersampled sculptural Rahle + open pearl book + 8-point wisdom star."""
    ss = min(2048, out_size * 2) if out_size >= 512 else out_size * 4
    canvas = Image.new("RGBA", (ss, ss), (0, 0, 0, 0))

    left_pts = _map_svg_pts(_rahle_left_pts(), ss, scale, dy_offset)
    right_pts = _map_svg_pts(_rahle_right_pts(), ss, scale, dy_offset)
    book_pts = _map_svg_pts(_open_book_pts(), ss, scale, dy_offset)
    star_pts = _map_svg_pts(_star_spark_pts(128.0, 44.0, 14.5, 5.2, 8), ss, scale, dy_offset)

    if monochrome:
        d = ImageDraw.Draw(canvas)
        d.polygon(left_pts, fill=(255, 255, 255, 235))
        d.polygon(right_pts, fill=(255, 255, 255, 255))
        d.polygon(book_pts, fill=(255, 255, 255, 255))
        d.polygon(star_pts, fill=(255, 255, 255, 255))
        return canvas.resize((out_size, out_size), Image.Resampling.LANCZOS)

    k = ss / 1024.0

    # 1) Left leg (luminous seafoam-sage)
    left_layer = _gradient_polygon(ss, left_pts, (144, 230, 214), (72, 166, 154), angle_deg=48)
    # Subtle top bevel rim
    left_rim = Image.new("RGBA", (ss, ss), (0, 0, 0, 0))
    ImageDraw.Draw(left_rim).polygon(left_pts, outline=(224, 255, 249, 95), width=max(1, int(round(3.0 * k))))
    left_layer = Image.alpha_composite(left_layer, left_rim)

    # 2) Right leg (cool crisp azure-slate) with crossing shadow over left leg
    right_layer = _gradient_polygon(ss, right_pts, (140, 198, 236), (62, 126, 172), angle_deg=132)
    right_rim = Image.new("RGBA", (ss, ss), (0, 0, 0, 0))
    ImageDraw.Draw(right_rim).polygon(right_pts, outline=(228, 246, 255, 100), width=max(1, int(round(3.0 * k))))
    right_layer = Image.alpha_composite(right_layer, right_rim)

    # 3) Open Book leaves (radiant pearl-ivory with gentle teal underside shade)
    book_layer = _gradient_polygon(ss, book_pts, (255, 255, 255), (222, 240, 237), angle_deg=85)
    # Soft glow behind book
    book_glow = _drop_shadow(book_layer, blur=24 * k, offset=(0, 0), alpha_scale=0.38, color=(178, 244, 234))

    # 4) Subtle 8-point Seljuk star of illumination hovering gracefully above the open book
    star_layer = _gradient_polygon(ss, star_pts, (255, 255, 255), (188, 242, 233), angle_deg=90)
    star_glow = _drop_shadow(star_layer, blur=18 * k, offset=(0, 0), alpha_scale=0.55, color=(190, 248, 239))

    # Composite with crisp depth shadows
    sh_left = _drop_shadow(left_layer, blur=22 * k, offset=(0, int(18 * k)), alpha_scale=0.46)
    sh_right = _drop_shadow(right_layer, blur=20 * k, offset=(int(-4 * k), int(16 * k)), alpha_scale=0.48)
    sh_book = _drop_shadow(book_layer, blur=14 * k, offset=(0, int(10 * k)), alpha_scale=0.42)

    canvas = Image.alpha_composite(canvas, sh_left)
    canvas = Image.alpha_composite(canvas, left_layer)
    canvas = Image.alpha_composite(canvas, sh_right)
    canvas = Image.alpha_composite(canvas, right_layer)
    canvas = Image.alpha_composite(canvas, book_glow)
    canvas = Image.alpha_composite(canvas, sh_book)
    canvas = Image.alpha_composite(canvas, book_layer)
    canvas = Image.alpha_composite(canvas, star_glow)
    canvas = Image.alpha_composite(canvas, star_layer)

    return canvas.resize((out_size, out_size), Image.Resampling.LANCZOS)


def render_icon_background(size: int) -> Image.Image:
    bg = build_gradient_bg(
        size,
        top_left=(47, 118, 110),    # Rich Adaçayı emerald-teal
        mid=(32, 79, 94),           # Architectural petrol slate
        bottom_right=(18, 40, 58),  # Deep Gece Mavisi anchor
        glow_rgb=(112, 206, 192),   # Soft luminous mist highlight
        dark_edge=True,
    )
    filigree = draw_icon_filigree(size)
    return Image.alpha_composite(bg, filigree)


def render_master_full_icon(size: int = 1024) -> Image.Image:
    """Full-bleed square icon (for Play Store 512/1024 & legacy mipmap with rounded mask)."""
    bg = render_icon_background(size)
    fg = render_rahle_foreground(size, scale=0.78, dy_offset=0.022)
    return Image.alpha_composite(bg, fg)


def make_squircle_badge(icon_sq: Image.Image, size: int, radius_ratio: float = 0.24) -> Image.Image:
    sq = icon_sq.resize((size, size), Image.Resampling.LANCZOS).convert("RGBA")
    r = int(round(size * radius_ratio))
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, size - 1, size - 1], radius=r, fill=255)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(sq, (0, 0), mask)
    # Subtle inner glass rim highlight
    rim = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    ImageDraw.Draw(rim).rounded_rectangle(
        [1, 1, size - 2, size - 2],
        radius=r,
        outline=(235, 252, 249, 54),
        width=max(1, size // 120),
    )
    return Image.alpha_composite(out, rim)


def render_splash_emblem(canvas_size: int, master_icon: Image.Image, dark: bool) -> Image.Image:
    """Centered elevated squircle badge for Android legacy & Android 12+ splash."""
    out = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    # Android 12+ clips splash animated icon to a center circle of diameter 2/3 (66.7%).
    # Keep badge comfortably inside ~46% of canvas so corners never clip on Android 12+!
    badge_size = int(round(canvas_size * 0.44))
    badge = make_squircle_badge(master_icon, badge_size, radius_ratio=0.25)

    # Ambient halo behind badge
    halo = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    hc = canvas_size // 2
    hr = int(round(badge_size * 0.68))
    h_col = (79, 148, 138, 62) if dark else (79, 148, 138, 42)
    ImageDraw.Draw(halo).ellipse([hc - hr, hc - hr, hc + hr, hc + hr], fill=h_col)
    halo = halo.filter(ImageFilter.GaussianBlur(radius=canvas_size * 0.065))
    out = Image.alpha_composite(out, halo)

    # Soft elevation shadow under squircle
    shadow_layer = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    pos = (canvas_size - badge_size) // 2
    shadow_layer.paste(badge, (pos, pos))
    sh = _drop_shadow(
        shadow_layer,
        blur=canvas_size * 0.032,
        offset=(0, int(round(canvas_size * 0.02))),
        alpha_scale=0.45 if dark else 0.28,
        color=(6, 18, 22),
    )
    out = Image.alpha_composite(out, sh)
    out.alpha_composite(badge, (pos, pos))
    return out


def render_symbol_only(size: int, on_dark: bool) -> Image.Image:
    """Clean standalone Rahle symbol for BrandLogo / assets/icon/logo_symbol_*.png."""
    ss = size * 2
    canvas = Image.new("RGBA", (ss, ss), (0, 0, 0, 0))
    left_pts = _map_svg_pts(_rahle_left_pts(), ss, 0.88, 0.02)
    right_pts = _map_svg_pts(_rahle_right_pts(), ss, 0.88, 0.02)
    book_pts = _map_svg_pts(_open_book_pts(), ss, 0.88, 0.02)
    star_pts = _map_svg_pts(_star_spark_pts(128.0, 44.0, 12.0, 4.4, 8), ss, 0.88, 0.02)

    if on_dark:
        l_col = ((132, 218, 204), (79, 166, 154))
        r_col = ((126, 184, 224), (66, 124, 168))
        b_col = ((255, 255, 255), (222, 238, 235))
        s_col = ((235, 255, 251), (170, 232, 222))
    else:
        l_col = ((88, 168, 156), (56, 124, 116))
        r_col = ((74, 126, 164), (48, 88, 122))
        b_col = ((64, 134, 126), (44, 96, 118))
        s_col = ((79, 148, 138), (62, 105, 140))

    canvas = Image.alpha_composite(canvas, _gradient_polygon(ss, left_pts, *l_col, angle_deg=45))
    canvas = Image.alpha_composite(canvas, _gradient_polygon(ss, right_pts, *r_col, angle_deg=135))
    canvas = Image.alpha_composite(canvas, _gradient_polygon(ss, book_pts, *b_col, angle_deg=90))
    canvas = Image.alpha_composite(canvas, _gradient_polygon(ss, star_pts, *s_col, angle_deg=90))
    return canvas.resize((size, size), Image.Resampling.LANCZOS)


def generate_seamless_patterns() -> None:
    """Replace the 4 ambient tile patterns with gossamer-fine architectural geometry."""
    PATTERNS_DIR.mkdir(parents=True, exist_ok=True)
    tile = 512
    ss = 1024  # 2x supersampled for razor-clean hairline anti-aliasing

    def _save(img_ss: Image.Image, name: str):
        out = img_ss.resize((tile, tile), Image.Resampling.LANCZOS)
        out.save(PATTERNS_DIR / name, format="WEBP", quality=88, method=6)
        print(f"Pattern saved: {name} ({(PATTERNS_DIR / name).stat().st_size} bytes)")

    def _draw_wrapped(draw: ImageDraw.ImageDraw, fn):
        for ox in (-ss, 0, ss):
            for oy in (-ss, 0, ss):
                fn(ox, oy)

    # 1) pattern_selcuklu_dark.webp — Refined 8-fold Seljuk rosette & slender diamond web
    im = Image.new("RGBA", (ss, ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    step = ss // 2  # 512px per cell -> 256px final tile unit (airy, modern, not noisy!)
    c_main = (210, 240, 235, 135)
    c_sub = (186, 224, 220, 82)
    c_dot = (224, 248, 244, 155)
    for gy in range(2):
        for gx in range(2):
            cx = gx * step + step * 0.5
            cy = gy * step + step * 0.5
            # Outer delicate circle & 8-fold star
            for rad, col, w in [(step * 0.36, c_sub, 2), (step * 0.21, c_sub, 2)]:
                d.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], outline=col, width=w)
            star = []
            for i in range(16):
                a = i * math.pi / 8.0 - math.pi / 2.0
                r = step * (0.31 if i % 2 == 0 else 0.16)
                star.append((cx + r * math.cos(a), cy + r * math.sin(a)))
            d.polygon(star, outline=c_main, width=2)
            # Inner rotated octagram lace
            oct_pts = [(cx + step * 0.11 * math.cos(i * math.pi / 4.0),
                        cy + step * 0.11 * math.sin(i * math.pi / 4.0)) for i in range(8)]
            d.polygon(oct_pts, outline=c_sub, width=2)
            d.ellipse([cx - 5, cy - 5, cx + 5, cy + 5], fill=c_dot)
            # Slender cardinal bridges
            d.line([(cx, gy * step), (cx, cy - step * 0.31)], fill=c_sub, width=2)
            d.line([(cx, cy + step * 0.31), (cx, (gy + 1) * step)], fill=c_sub, width=2)
            d.line([(gx * step, cy), (cx - step * 0.31, cy)], fill=c_sub, width=2)
            d.line([(cx + step * 0.31, cy), ((gx + 1) * step, cy)], fill=c_sub, width=2)
            # Corner shared star nodes
            for corner_x in (gx * step, (gx + 1) * step):
                for corner_y in (gy * step, (gy + 1) * step):
                    def _corner(ox, oy, kx=corner_x, ky=corner_y):
                        r_d = step * 0.14
                        dm = [(kx + ox, ky + oy - r_d), (kx + ox + r_d, ky + oy),
                              (kx + ox, ky + oy + r_d), (kx + ox - r_d, ky + oy)]
                        d.polygon(dm, outline=c_main, width=2)
                        d.ellipse([kx + ox - 4, ky + oy - 4, kx + ox + 4, ky + oy + 4], fill=c_dot)
                    if corner_x < ss and corner_y < ss:
                        _draw_wrapped(d, _corner)
    _save(im, "pattern_selcuklu_dark.webp")

    # 2) pattern_iznik_light.webp — Airy Iznik octagonal medallion & lotus-petal lattice
    im = Image.new("RGBA", (ss, ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c_main = (52, 114, 108, 128)
    c_sub = (64, 104, 134, 78)
    c_dot = (52, 114, 108, 150)
    for gy in range(2):
        for gx in range(2):
            cx = gx * step + step * 0.5
            cy = gy * step + step * 0.5
            # Diagonal quatrefoil lattice
            dm = [(cx, gy * step + 16), ((gx + 1) * step - 16, cy),
                  (cx, (gy + 1) * step - 16), (gx * step + 16, cy)]
            d.polygon(dm, outline=c_sub, width=2)
            # 8 delicate lotus petals around center
            for i in range(8):
                a = i * math.pi / 4.0
                px0 = cx + math.cos(a) * step * 0.08
                py0 = cy + math.sin(a) * step * 0.08
                px2 = cx + math.cos(a) * step * 0.25
                py2 = cy + math.sin(a) * step * 0.25
                perp = a + math.pi / 2.0
                w_p = step * 0.068
                mid_x = (px0 + px2) * 0.5
                mid_y = (py0 + py2) * 0.5
                c1 = (mid_x + math.cos(perp) * w_p, mid_y + math.sin(perp) * w_p)
                c2 = (mid_x - math.cos(perp) * w_p, mid_y - math.sin(perp) * w_p)
                arc1 = qbez((px0, py0), c1, (px2, py2), 16)
                arc2 = qbez((px2, py2), c2, (px0, py0), 16)
                d.line(arc1 + arc2, fill=c_main, width=2)
            d.ellipse([cx - 10, cy - 10, cx + 10, cy + 10], outline=c_main, width=2)
            d.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], fill=c_dot)
    # Corner rosettes (wrapped seamlessly)
    for gy in range(2):
        for gx in range(2):
            kx, ky = gx * step, gy * step
            def _iz_corner(ox, oy, x0=kx, y0=ky):
                r = step * 0.11
                d.ellipse([x0 + ox - r, y0 + oy - r, x0 + ox + r, y0 + oy + r], outline=c_main, width=2)
                d.ellipse([x0 + ox - 5, y0 + oy - 5, x0 + ox + 5, y0 + oy + 5], fill=c_dot)
            _draw_wrapped(d, _iz_corner)
    _save(im, "pattern_iznik_light.webp")

    # 3) pattern_endulus_dark.webp — Refined Alhambra 12-fold compass filigree
    im = Image.new("RGBA", (ss, ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c_main = (204, 232, 242, 130)
    c_sub = (180, 218, 218, 76)
    centers = [(ss * 0.5, ss * 0.5), (0.0, 0.0)]
    for cx0, cy0 in centers:
        def _alh(ox, oy, bx=cx0, by=cy0):
            cx, cy = bx + ox, by + oy
            # Interlacing 12-point star
            star = []
            for i in range(24):
                a = i * math.pi / 12.0
                r = ss * (0.28 if i % 2 == 0 else 0.17)
                star.append((cx + r * math.cos(a), cy + r * math.sin(a)))
            d.polygon(star, outline=c_main, width=2)
            # Delicate outer 12-gon & rings
            poly = [(cx + ss * 0.33 * math.cos(i * math.pi / 6.0),
                     cy + ss * 0.33 * math.sin(i * math.pi / 6.0)) for i in range(12)]
            d.polygon(poly, outline=c_sub, width=2)
            r_in = ss * 0.11
            d.ellipse([cx - r_in, cy - r_in, cx + r_in, cy + r_in], outline=c_sub, width=2)
            for i in range(12):
                a = i * math.pi / 6.0
                d.ellipse(
                    [cx + ss * 0.28 * math.cos(a) - 3.5, cy + ss * 0.28 * math.sin(a) - 3.5,
                     cx + ss * 0.28 * math.cos(a) + 3.5, cy + ss * 0.28 * math.sin(a) + 3.5],
                    fill=c_main,
                )
        _draw_wrapped(d, _alh)
    _save(im, "pattern_endulus_dark.webp")

    # 4) pattern_mihrab_light.webp — Minimalist architectural pointed ogive mihrab tracery
    im = Image.new("RGBA", (ss, ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c_main = (58, 112, 118, 122)
    c_sub = (74, 118, 138, 72)
    cols = 2
    rows = 2
    cw = ss / cols
    ch = ss / rows
    for r_i in range(rows):
        for c_i in range(cols):
            shift = (cw * 0.5) if (r_i % 2 == 1) else 0.0
            bx = (c_i * cw + shift) % ss
            by = r_i * ch
            def _arch(ox, oy, x0=bx, y0=by):
                cx = x0 + ox
                top = y0 + oy + 24
                mid = y0 + oy + ch * 0.44
                bot = y0 + oy + ch
                hw = cw * 0.46
                left_curve = qbez((cx - hw, mid), (cx - hw * 0.92, top + ch * 0.14), (cx, top), 28)
                right_curve = qbez((cx, top), (cx + hw * 0.92, top + ch * 0.14), (cx + hw, mid), 28)
                d.line([(cx - hw, bot)] + left_curve + right_curve + [(cx + hw, bot)], fill=c_main, width=2)
                # Inner slender echo arch
                hw2 = hw * 0.78
                top2 = top + 34
                lc2 = qbez((cx - hw2, mid + 10), (cx - hw2 * 0.90, top2 + ch * 0.13), (cx, top2), 24)
                rc2 = qbez((cx, top2), (cx + hw2 * 0.90, top2 + ch * 0.13), (cx + hw2, mid + 10), 24)
                d.line(lc2 + rc2, fill=c_sub, width=2)
                # Tiny diamond finial at apex
                d.polygon([(cx, top - 14), (cx + 7, top - 7), (cx, top), (cx - 7, top - 7)], outline=c_main, width=2)
            _draw_wrapped(d, _arch)
    _save(im, "pattern_mihrab_light.webp")


def render_feature_graphic(master_icon: Image.Image) -> Image.Image:
    """Play Store 1024x500 feature graphic — flagship serene aesthetic."""
    w, h = 1024, 500
    bg = build_gradient_bg(
        1024,
        top_left=(39, 102, 96),
        mid=(27, 68, 84),
        bottom_right=(15, 34, 50),
        glow_rgb=(104, 196, 184),
        dark_edge=True,
    ).crop((0, 262, 1024, 762)).convert("RGBA")

    # Right-side subtle large filigree compass
    fil = draw_icon_filigree(760)
    bg.alpha_composite(fil, (500, -130))

    # Left glowing squircle icon
    badge = make_squircle_badge(master_icon, 232, radius_ratio=0.25)
    b_layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    bx, by = 92, (h - 232) // 2
    b_layer.paste(badge, (bx, by))
    sh = _drop_shadow(b_layer, blur=28, offset=(0, 18), alpha_scale=0.52, color=(4, 14, 20))
    bg = Image.alpha_composite(bg, sh)
    bg.alpha_composite(badge, (bx, by))

    d = ImageDraw.Draw(bg)
    f_title = ImageFont.truetype(str(FONT_DIR / "PlusJakartaSans-800.ttf"), 60)
    f_sub = ImageFont.truetype(str(FONT_DIR / "PlusJakartaSans-500.ttf"), 24)
    f_pill = ImageFont.truetype(str(FONT_DIR / "PlusJakartaSans-700.ttf"), 17)

    tx = 374
    d.text((tx, 148), "Kıssadan Öğren", font=f_title, fill=(247, 252, 250, 255))
    d.text(
        (tx, 226),
        "Vakit · Kur’an · Kıssalar · İlim · Oyunlar",
        font=f_sub,
        fill=(212, 238, 234, 236),
    )

    # 3 clean translucent trust pills
    pills = ["%100 Reklamsız", "Sahih Kaynaklı", "4 Dil · Çevrimdışı"]
    px = tx
    py = 290
    for label in pills:
        bbox = d.textbbox((0, 0), label, font=f_pill)
        pw = (bbox[2] - bbox[0]) + 32
        ph = 40
        pill_layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        pd = ImageDraw.Draw(pill_layer)
        pd.rounded_rectangle([px, py, px + pw, py + ph], radius=20, fill=(255, 255, 255, 34), outline=(232, 252, 248, 72), width=1)
        bg = Image.alpha_composite(bg, pill_layer)
        d = ImageDraw.Draw(bg)
        d.text((px + 16, py + 9), label, font=f_pill, fill=(244, 252, 250, 248))
        px += pw + 12

    return bg.convert("RGB")


def render_preview_sheet(master_icon: Image.Image, splash_light: Image.Image, splash_dark: Image.Image, feat: Image.Image) -> None:
    """Render visual QA sheet showing icon at 256/96/60/48px on light & dark grids + splashes + feature graphic."""
    sw, sh = 1400, 920
    sheet = Image.new("RGB", (sw, sh), (242, 246, 245))
    d = ImageDraw.Draw(sheet)
    f_h = ImageFont.truetype(str(FONT_DIR / "PlusJakartaSans-800.ttf"), 24)
    f_l = ImageFont.truetype(str(FONT_DIR / "PlusJakartaSans-600.ttf"), 15)
    f_sm = ImageFont.truetype(str(FONT_DIR / "PlusJakartaSans-500.ttf"), 11)

    d.text((36, 24), "Kıssadan Öğren — Yeni Uygulama İkonu, Açılış Ekranı & Play Store Vitrini", font=f_h, fill=(24, 42, 46))

    # Row 1 Left: Light background size test (200, 96, 60, 48)
    d.rounded_rectangle([36, 72, 680, 356], radius=22, fill=(255, 255, 255))
    d.text((56, 90), "Aydınlık Zemin (Play Store / Açık Duvar Kağıdı)", font=f_l, fill=(48, 68, 72))
    x_cur = 60
    for sz in (180, 96, 64, 48):
        b = make_squircle_badge(master_icon, sz, 0.24)
        sheet.paste(b, (x_cur, 140 + (180 - sz) // 2), b)
        d.text((x_cur, 326), f"{sz}px", font=f_sm, fill=(90, 108, 112))
        x_cur += sz + 30
    # Simulated 48px peer icon row check
    peers = [(234, 67, 53), (66, 133, 244), (52, 168, 83)]
    for i, col in enumerate(peers):
        px = 508 + i * 54
        d.rounded_rectangle([px, 206, px + 44, 250], radius=11, fill=col)

    # Row 1 Right: Dark background size test
    d.rounded_rectangle([710, 72, 1364, 356], radius=22, fill=(17, 26, 30))
    d.text((730, 90), "Karanlık Zemin (Gece Modu / Koyu Duvar Kağıdı)", font=f_l, fill=(224, 240, 238))
    x_cur = 736
    for sz in (180, 96, 64, 48):
        b = make_squircle_badge(master_icon, sz, 0.24)
        sheet.paste(b, (x_cur, 140 + (180 - sz) // 2), b)
        d.text((x_cur, 326), f"{sz}px", font=f_sm, fill=(162, 188, 186))
        x_cur += sz + 30
    for i, col in enumerate(peers):
        px = 1184 + i * 54
        d.rounded_rectangle([px, 206, px + 44, 250], radius=11, fill=col)

    # Row 2: Light Splash, Dark Splash, Feature Graphic
    sp_l_card = Image.new("RGBA", (220, 440), (238, 244, 242, 255))
    emb_l = splash_light.resize((220, 220), Image.Resampling.LANCZOS)
    sp_l_card.alpha_composite(emb_l, (0, 110))
    sheet.paste(sp_l_card.convert("RGB"), (36, 404))
    d.text((36, 380), "Açılış (Aydınlık)", font=f_l, fill=(48, 68, 72))

    sp_d_card = Image.new("RGBA", (220, 440), (15, 27, 29, 255))
    emb_d = splash_dark.resize((220, 220), Image.Resampling.LANCZOS)
    sp_d_card.alpha_composite(emb_d, (0, 110))
    sheet.paste(sp_d_card.convert("RGB"), (278, 404))
    d.text((278, 380), "Açılış (Karanlık)", font=f_l, fill=(48, 68, 72))

    fg_r = feat.resize((836, 408), Image.Resampling.LANCZOS)
    sheet.paste(fg_r, (528, 420))
    d.text((528, 380), "Play Store Özellik Grafiği (1024×500)", font=f_l, fill=(48, 68, 72))

    STORE_OUT.mkdir(parents=True, exist_ok=True)
    out_path = STORE_OUT / "00_IKON_VE_ACILIS_ONIZLEME.png"
    sheet.save(out_path, optimize=True)
    print(f"Preview saved: {out_path}")


def main() -> None:
    STORE_OUT.mkdir(parents=True, exist_ok=True)
    ICON_ASSETS.mkdir(parents=True, exist_ok=True)

    print("1) Rendering flagship master icon (1024x1024)...")
    master_bg = render_icon_background(1024)
    # Adaptive foreground padded directly into Android 108dp spec (66dp safe zone -> ~0.62 scale)
    master_fg = render_rahle_foreground(1024, scale=0.60, dy_offset=0.018, monochrome=False)
    master_mono = render_rahle_foreground(1024, scale=0.58, dy_offset=0.018, monochrome=True)
    master_full = render_master_full_icon(1024)

    # Save master source icons in assets/icon/
    master_full.convert("RGB").save(ICON_ASSETS / "app_logo.png", optimize=True)
    master_bg.convert("RGB").save(ICON_ASSETS / "app_logo_background.png", optimize=True)
    master_fg.save(ICON_ASSETS / "app_logo_foreground.png", optimize=True)
    master_mono.save(ICON_ASSETS / "app_logo_monochrome.png", optimize=True)
    render_symbol_only(512, on_dark=False).save(ICON_ASSETS / "logo_symbol_light.png", optimize=True)
    render_symbol_only(512, on_dark=True).save(ICON_ASSETS / "logo_symbol_dark.png", optimize=True)

    # Play Store 512x512 & 1024x1024 full-bleed opaque PNGs (Google Play applies corner radius!)
    master_full.convert("RGB").resize((512, 512), Image.Resampling.LANCZOS).save(
        STORE_OUT / "play_store_icon_512.png", optimize=True
    )
    master_full.convert("RGB").save(STORE_OUT / "play_store_icon_1024.png", optimize=True)

    # 2) Legacy mipmap-*/ic_launcher.png (subtle rounded squircle with zero white border!)
    mipmap_sizes = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    for folder, sz in mipmap_sizes.items():
        d_path = RES / folder
        d_path.mkdir(parents=True, exist_ok=True)
        make_squircle_badge(master_full, sz, radius_ratio=0.22).save(
            d_path / "ic_launcher.png", optimize=True
        )

    # 3) Adaptive drawable-*/ic_launcher_{background,foreground,monochrome}.png (108dp * density)
    adaptive_sizes = {
        "drawable-mdpi": 108,
        "drawable-hdpi": 162,
        "drawable-xhdpi": 216,
        "drawable-xxhdpi": 324,
        "drawable-xxxhdpi": 432,
    }
    for folder, sz in adaptive_sizes.items():
        d_path = RES / folder
        d_path.mkdir(parents=True, exist_ok=True)
        master_bg.convert("RGB").resize((sz, sz), Image.Resampling.LANCZOS).save(
            d_path / "ic_launcher_background.png", optimize=True
        )
        master_fg.resize((sz, sz), Image.Resampling.LANCZOS).save(
            d_path / "ic_launcher_foreground.png", optimize=True
        )
        master_mono.resize((sz, sz), Image.Resampling.LANCZOS).save(
            d_path / "ic_launcher_monochrome.png", optimize=True
        )

    # 4) Android native splash + Android 12+ splash (light & dark)
    print("2) Rendering Android native & Android 12+ splash screens...")
    splash_light_master = render_splash_emblem(1152, master_full, dark=False)
    splash_dark_master = render_splash_emblem(1152, master_full, dark=True)
    splash_light_master.resize((768, 768), Image.Resampling.LANCZOS).save(ICON_ASSETS / "splash_logo.png", optimize=True)
    splash_dark_master.resize((768, 768), Image.Resampling.LANCZOS).save(ICON_ASSETS / "splash_logo_dark.png", optimize=True)

    splash_sizes = {
        "mdpi": 288,
        "hdpi": 432,
        "xhdpi": 576,
        "xxhdpi": 864,
        "xxxhdpi": 1152,
    }
    for density, sz in splash_sizes.items():
        ld = RES / f"drawable-{density}"
        dd = RES / f"drawable-night-{density}"
        ld.mkdir(parents=True, exist_ok=True)
        dd.mkdir(parents=True, exist_ok=True)
        sl = splash_light_master.resize((sz, sz), Image.Resampling.LANCZOS)
        sd = splash_dark_master.resize((sz, sz), Image.Resampling.LANCZOS)
        sl.save(ld / "splash.png", optimize=True)
        sl.save(ld / "android12splash.png", optimize=True)
        sd.save(dd / "splash.png", optimize=True)
        sd.save(dd / "android12splash.png", optimize=True)

    # Solid seamless backdrop tiles matching app surface color
    light_bg_tile = Image.new("RGB", (4, 4), (238, 244, 242))  # #EEF4F2
    dark_bg_tile = Image.new("RGB", (4, 4), (15, 27, 29))      # #0F1B1D
    for folder in ("drawable", "drawable-v21"):
        light_bg_tile.save(RES / folder / "background.png", optimize=True)
    for folder in ("drawable-night", "drawable-night-v21"):
        dark_bg_tile.save(RES / folder / "background.png", optimize=True)

    # 5) Play Store Feature Graphic 1024x500
    print("3) Rendering Play Store 1024x500 feature graphic...")
    feat = render_feature_graphic(master_full)
    feat.save(STORE_OUT / "play_store_feature_graphic_1024x500.png", optimize=True)

    # 6) Refined seamless ambient patterns
    print("4) Generating 4 refined seamless ambient patterns...")
    generate_seamless_patterns()

    # 7) Visual QA preview sheet
    render_preview_sheet(master_full, splash_light_master, splash_dark_master, feat)
    print("DONE!")


if __name__ == "__main__":
    main()
