#!/usr/bin/env python3
import os
import struct
import zlib


OUT_DIR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "godot-prototype",
    "assets",
    "ui",
    "dice",
)


def clamp(value):
    return max(0, min(255, int(value)))


def blend(dst, src):
    sr, sg, sb, sa = src
    if sa <= 0:
        return dst
    dr, dg, db, da = dst
    a = sa / 255.0
    inv = 1.0 - a
    return (
        sr * a + dr * inv,
        sg * a + dg * inv,
        sb * a + db * inv,
        min(255, sa + da * inv),
    )


def png_write(path, width, height, pixels):
    raw = bytearray()
    for row in pixels:
        raw.append(0)
        for r, g, b, a in row:
            raw.extend([clamp(r), clamp(g), clamp(b), clamp(a)])

    def chunk(kind, data):
        return (
            struct.pack(">I", len(data))
            + kind
            + data
            + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)
        )

    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n")
        f.write(chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)))
        f.write(chunk(b"IDAT", zlib.compress(bytes(raw), 9)))
        f.write(chunk(b"IEND", b""))


def blank(width, height, color):
    return [[color for _x in range(width)] for _y in range(height)]


def draw_pixel(img, x, y, color):
    if 0 <= y < len(img) and 0 <= x < len(img[0]):
        img[y][x] = blend(img[y][x], color)


def rounded_mask(x, y, w, h, r):
    px = min(x, w - 1 - x)
    py = min(y, h - 1 - y)
    if px >= r or py >= r:
        return True
    return (px - r) * (px - r) + (py - r) * (py - r) <= r * r


def draw_round_rect(img, x, y, w, h, radius, color, border=0, border_color=None):
    for yy in range(h):
        for xx in range(w):
            if not rounded_mask(xx, yy, w, h, radius):
                continue
            is_border = xx < border or yy < border or xx >= w - border or yy >= h - border
            draw_pixel(img, x + xx, y + yy, border_color if is_border and border_color else color)


def draw_circle(img, cx, cy, radius, color):
    r2 = radius * radius
    for y in range(cy - radius, cy + radius + 1):
        for x in range(cx - radius, cx + radius + 1):
            dx = x - cx
            dy = y - cy
            if dx * dx + dy * dy <= r2:
                draw_pixel(img, x, y, color)


def face_positions(value):
    p = {
        "tl": (48, 48),
        "tr": (152, 48),
        "ml": (48, 100),
        "c": (100, 100),
        "mr": (152, 100),
        "bl": (48, 152),
        "br": (152, 152),
    }
    return {
        1: [p["c"]],
        2: [p["tl"], p["br"]],
        3: [p["tl"], p["c"], p["br"]],
        4: [p["tl"], p["tr"], p["bl"], p["br"]],
        5: [p["tl"], p["tr"], p["c"], p["bl"], p["br"]],
        6: [p["tl"], p["tr"], p["ml"], p["mr"], p["bl"], p["br"]],
    }[value]


def save_face(value):
    size = 200
    img = blank(size, size, (228, 242, 238, 255))
    draw_round_rect(img, 4, 4, 192, 192, 0, (228, 242, 238, 255), 4, (156, 178, 172, 255))
    draw_round_rect(img, 28, 28, 144, 24, 12, (255, 255, 255, 54))
    for x, y in face_positions(value):
        draw_circle(img, x + 3, y + 4, 16, (0, 0, 0, 46))
        draw_circle(img, x, y, 15, (18, 42, 32, 255))
        draw_circle(img, x - 5, y - 5, 4, (94, 132, 118, 255))
    png_write(os.path.join(OUT_DIR, "dice_%d.png" % value), size, size, img)


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for value in range(1, 7):
        save_face(value)


if __name__ == "__main__":
    main()
