#!/usr/bin/env python3
"""Generates ClipSight macOS .icns app icon and README hero banner."""
import os
import subprocess
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"
ASSETS.mkdir(exist_ok=True)


def draw_icon(size: int) -> Image.Image:
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    pad = int(size * 0.08)
    r = int(size * 0.22)
    for y in range(pad, size - pad):
        t = (y - pad) / max(1, (size - 2 * pad))
        c = (int(24 + 28 * t), int(16 + 18 * t), int(48 + 44 * t), 255)
        d.line([(pad, y), (size - pad, y)], fill=c)

    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle([pad, pad, size - pad, size - pad], radius=r, fill=255)
    img.putalpha(mask)

    d = ImageDraw.Draw(img)
    d.rounded_rectangle(
        [pad + 2, pad + 2, size - pad - 2, size - pad - 2],
        radius=max(1, r - 2),
        outline=(167, 139, 250, 100),
        width=max(2, size // 128),
    )

    # Viewfinder corners (OCR symbol)
    lw = max(3, int(size * 0.052))
    c_len = int(size * 0.16)
    m = int(size * 0.23)
    col = (196, 181, 253, 255)
    # Top-left
    d.line([(m, m + c_len), (m, m), (m + c_len, m)], fill=col, width=lw)
    # Top-right
    d.line([(size - m - c_len, m), (size - m, m), (size - m, m + c_len)], fill=col, width=lw)
    # Bottom-left
    d.line([(m, size - m - c_len), (m, size - m), (m + c_len, size - m)], fill=col, width=lw)
    # Bottom-right
    d.line([(size - m - c_len, size - m), (size - m, size - m), (size - m, size - m - c_len)], fill=col, width=lw)

    # Center text lines + emerald privacy dot
    line_x1, line_x2 = int(size * 0.34), int(size * 0.66)
    for idx, frac in enumerate([0.40, 0.50, 0.60]):
        ly = int(size * frac)
        end_x = line_x2 if idx < 2 else int(size * 0.54)
        d.line([(line_x1, ly), (end_x, ly)], fill=(248, 250, 252, 235), width=max(2, int(size * 0.042)))

    # Shield green badge
    bx, by = int(size * 0.68), int(size * 0.66)
    br = max(3, int(size * 0.07))
    d.ellipse([bx - br, by - br, bx + br, by + br], fill=(52, 211, 153, 255))
    return img


def build_icns():
    iconset = ASSETS / "ClipSight.iconset"
    iconset.mkdir(exist_ok=True)
    for sz in [16, 32, 64, 128, 256, 512]:
        draw_icon(sz).save(iconset / f"icon_{sz}x{sz}.png")
        draw_icon(sz * 2).save(iconset / f"icon_{sz}x{sz}@2x.png")
    subprocess.run(["iconutil", "-c", "icns", str(iconset), "-o", str(ASSETS / "ClipSight.icns")], check=True)
    subprocess.run(["rm", "-rf", str(iconset)], check=True)


def build_hero():
    W, H = 1280, 640
    img = Image.new("RGB", (W, H), (14, 12, 28))
    d = ImageDraw.Draw(img)
    for y in range(H):
        t = y / H
        d.line([(0, y), (W, y)], fill=(int(14 + 14 * t), int(12 + 10 * t), int(28 + 26 * t)))

    def load_font(size, bold=False):
        for p in [
            "/System/Library/Fonts/SFNS.ttf",
            "/System/Library/Fonts/Supplemental/Arial Bold.ttf" if bold else "/System/Library/Fonts/Supplemental/Arial.ttf",
        ]:
            if os.path.exists(p):
                try:
                    return ImageFont.truetype(p, size)
                except Exception:
                    pass
        return ImageFont.load_default()

    f_title = load_font(62, bold=True)
    f_sub = load_font(24)
    f_pill = load_font(18, bold=True)
    f_card = load_font(20, bold=True)
    f_small = load_font(16)

    icon = draw_icon(96)
    img.paste(icon, (80, 120), icon)
    d.text((196, 128), "ClipSight", fill=(248, 250, 252), font=f_title)
    d.text((84, 240), "Privacy-first local clipboard history & offline Apple Vision OCR.", fill=(148, 163, 184), font=f_sub)
    d.text((84, 276), "Auto-blocks API Keys, JWTs & IBANs · Extracts text from any screen", fill=(196, 181, 253), font=f_sub)

    pills = ["100% Local", "Secret Shield", "Apple Vision OCR", "0.0% Idle CPU", "TR / EN"]
    px = 84
    for p in pills:
        tw = int(d.textlength(p, font=f_pill))
        d.rounded_rectangle([px, 345, px + tw + 28, 385], radius=18, fill=(30, 24, 58), outline=(167, 139, 250), width=1)
        d.text((px + 14, 355), p, fill=(237, 233, 254), font=f_pill)
        px += tw + 40

    cx, cy, cw, ch = 815, 70, 390, 500
    d.rounded_rectangle([cx, cy, cx + cw, cy + ch], radius=22, fill=(24, 20, 44), outline=(76, 61, 118), width=2)
    d.text((cx + 24, cy + 20), "ClipSight   🛡 3 blocked", fill=(241, 245, 249), font=f_card)
    d.rounded_rectangle([cx + cw - 92, cy + 16, cx + cw - 20, cy + 48], radius=8, fill=(124, 58, 237))
    d.text((cx + cw - 76, cy + 23), "OCR", fill=(255, 255, 255), font=f_small)

    items = [
        ("OCR", "Invoice #2026-441 · Total 14,250 TL", "Vision OCR · 35 ch"),
        ("PIN", "ssh -i ~/.ssh/id_ed25519 admin@server", "iTerm2 · 38 ch"),
        ("CODE", "func recognizeText(from cgImage: CGImage)", "Xcode · 42 ch"),
        ("TEXT", "Meeting moved to 15:30 Istanbul time.", "Slack · 37 ch"),
    ]
    for i, (tag, body, meta) in enumerate(items):
        iy = cy + 78 + i * 98
        d.rounded_rectangle([cx + 20, iy, cx + cw - 20, iy + 84], radius=12, fill=(36, 30, 62))
        d.text((cx + 34, iy + 14), body, fill=(241, 245, 249), font=f_small)
        d.text((cx + 34, iy + 48), f"[{tag}]  {meta}", fill=(167, 139, 250), font=f_small)

    img.save(ASSETS / "hero.png")


if __name__ == "__main__":
    build_icns()
    build_hero()
    print("Generated ClipSight.icns and hero.png")
