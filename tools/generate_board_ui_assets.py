#!/usr/bin/env python3
import math
import os
import struct
import zlib


OUT_DIR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "godot-prototype",
    "assets",
    "ui",
    "board_page",
)


def clamp(value):
    return max(0, min(255, int(value)))


def png_write(path, width, height, pixels):
    raw = bytearray()
    for y in range(height):
        raw.append(0)
        row = pixels[y]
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


def blank(width, height, color=(0, 0, 0, 0)):
    return [[color for _x in range(width)] for _y in range(height)]


def blend(dst, src):
    sr, sg, sb, sa = src
    if sa <= 0:
        return dst
    dr, dg, db, da = dst
    a = sa / 255.0
    inv = 1.0 - a
    out_a = sa + da * inv
    if out_a <= 0:
        return (0, 0, 0, 0)
    return (
        (sr * a + dr * inv),
        (sg * a + dg * inv),
        (sb * a + db * inv),
        out_a,
    )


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
            edge = xx < border or yy < border or xx >= w - border or yy >= h - border
            shade = 1.0
            if h > 1:
                shade = 1.16 - 0.38 * (yy / float(h - 1))
            use = border_color if edge and border_color else color
            r, g, b, a = use
            draw_pixel(img, x + xx, y + yy, (r * shade, g * shade, b * shade, a))


def draw_glow_rect(img, x, y, w, h, radius, color, strength=80, spread=10):
    r, g, b, _a = color
    for i in range(spread, 0, -1):
        alpha = strength * (i / spread) ** 2
        draw_round_rect(img, x - i, y - i, w + i * 2, h + i * 2, radius + i, (r, g, b, alpha))


def draw_line(img, x0, y0, x1, y1, color, width=1):
    steps = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(steps + 1):
        t = i / steps
        x = int(round(x0 + (x1 - x0) * t))
        y = int(round(y0 + (y1 - y0) * t))
        for yy in range(-width, width + 1):
            for xx in range(-width, width + 1):
                if xx * xx + yy * yy <= width * width:
                    draw_pixel(img, x + xx, y + yy, color)


def draw_circle(img, cx, cy, radius, color):
    for y in range(cy - radius, cy + radius + 1):
        for x in range(cx - radius, cx + radius + 1):
            d = math.hypot(x - cx, y - cy)
            if d <= radius:
                alpha = color[3] * max(0.0, min(1.0, radius - d + 1.0))
                draw_pixel(img, x, y, (color[0], color[1], color[2], alpha))


def draw_polygon(img, points, color):
    min_y = max(0, min(p[1] for p in points))
    max_y = min(len(img) - 1, max(p[1] for p in points))
    for y in range(min_y, max_y + 1):
        nodes = []
        j = len(points) - 1
        for i in range(len(points)):
            xi, yi = points[i]
            xj, yj = points[j]
            if (yi < y <= yj) or (yj < y <= yi):
                nodes.append(int(xi + (y - yi) / (yj - yi) * (xj - xi)))
            j = i
        nodes.sort()
        for i in range(0, len(nodes), 2):
            if i + 1 >= len(nodes):
                break
            for x in range(nodes[i], nodes[i + 1] + 1):
                draw_pixel(img, x, y, color)


def save_background():
    w, h = 720, 1280
    img = blank(w, h)
    for y in range(h):
        t = y / (h - 1)
        base = (5 + 10 * (1 - t), 12 + 16 * (1 - t), 18 + 18 * (1 - t), 255)
        for x in range(w):
            v = 0.86 + 0.14 * math.sin((x + y * 0.35) * 0.025)
            img[y][x] = (base[0] * v, base[1] * v, base[2] * v, 255)

    # Street grid and city glow.
    for x in range(-220, w + 220, 64):
        draw_line(img, x, 180, x + 280, h - 120, (25, 245, 190, 38), 1)
    for y in range(170, h - 120, 72):
        draw_line(img, 30, y, w - 30, y + 18, (70, 130, 255, 34), 1)
    for i, x in enumerate(range(18, w - 70, 84)):
        height = 92 + (i % 4) * 42
        color = (12, 21, 30, 220)
        draw_round_rect(img, x, 150 - height // 3, 56, height, 5, color)
        accent = [(30, 255, 168, 150), (255, 44, 190, 150), (255, 206, 54, 140)][i % 3]
        for yy in range(0, height - 18, 18):
            draw_line(img, x + 10, 150 - height // 3 + 14 + yy, x + 46, 150 - height // 3 + 14 + yy, accent, 1)
    for cx, cy, color in [
        (120, 420, (162, 42, 255, 24)),
        (595, 510, (42, 220, 255, 24)),
        (360, 690, (255, 190, 44, 26)),
        (160, 1010, (30, 255, 168, 28)),
    ]:
        for r in range(150, 8, -10):
            draw_circle(img, cx, cy, r, (color[0], color[1], color[2], color[3] * r / 150))
    png_write(os.path.join(OUT_DIR, "bg_city.png"), w, h, img)


def save_tile(name, color):
    w, h = 220, 220
    img = blank(w, h)
    draw_glow_rect(img, 24, 28, 172, 156, 22, color, 90, 18)
    draw_round_rect(img, 24, 28, 172, 156, 22, (18, 22, 31, 225), 0)
    draw_round_rect(img, 32, 36, 156, 128, 18, (color[0] * 0.55, color[1] * 0.55, color[2] * 0.55, 235), 0)
    draw_round_rect(img, 32, 36, 156, 128, 18, (0, 0, 0, 0), 7, (color[0], color[1], color[2], 245))
    draw_round_rect(img, 48, 52, 124, 22, 10, (255, 255, 255, 42))
    draw_polygon(img, [(28, 166), (190, 166), (174, 194), (44, 194)], (6, 9, 15, 210))
    draw_line(img, 42, 191, 175, 191, (color[0], color[1], color[2], 120), 2)
    png_write(os.path.join(OUT_DIR, f"tile_{name}.png"), w, h, img)


def save_panel(name, size, color, radius=16):
    w, h = size
    img = blank(w, h)
    draw_glow_rect(img, 8, 8, w - 16, h - 16, radius, color, 58, 9)
    draw_round_rect(img, 8, 8, w - 16, h - 16, radius, (5, 12, 17, 222), 0)
    draw_round_rect(img, 8, 8, w - 16, h - 16, radius, (0, 0, 0, 0), 3, (color[0], color[1], color[2], 168))
    draw_round_rect(img, 18, 18, w - 36, 12, 6, (255, 255, 255, 26))
    png_write(os.path.join(OUT_DIR, f"{name}.png"), w, h, img)


def save_button(name, color, size=(180, 130)):
    for state, shift, alpha in [("normal", 1.0, 255), ("pressed", 0.72, 255), ("disabled", 0.22, 185)]:
        w, h = size
        img = blank(w, h)
        c = (color[0] * shift, color[1] * shift, color[2] * shift, alpha)
        draw_glow_rect(img, 16, 14, w - 32, h - 28, 22, c, 100 if state == "normal" else 55, 14)
        draw_round_rect(img, 16, 14, w - 32, h - 28, 22, (16, 18, 24, 232), 0)
        draw_round_rect(img, 25, 22, w - 50, h - 52, 18, (c[0] * 0.55, c[1] * 0.55, c[2] * 0.55, 230), 0)
        draw_round_rect(img, 25, 22, w - 50, h - 52, 18, (0, 0, 0, 0), 5, c)
        draw_round_rect(img, 42, 36, w - 84, 16, 8, (255, 255, 255, 45))
        png_write(os.path.join(OUT_DIR, f"{name}_{state}.png"), w, h, img)


def save_building(name, color, accent):
    w, h = 320, 300
    img = blank(w, h)
    for r in range(130, 10, -8):
        draw_circle(img, 160, 236, r, (color[0], color[1], color[2], 22 * r / 130))
    draw_polygon(img, [(58, 230), (160, 180), (262, 230), (160, 278)], (8, 10, 15, 225))
    draw_polygon(img, [(78, 128), (160, 92), (242, 128), (160, 166)], (accent[0], accent[1], accent[2], 235))
    draw_polygon(img, [(78, 128), (160, 166), (160, 244), (78, 206)], (color[0] * 0.42, color[1] * 0.42, color[2] * 0.42, 242))
    draw_polygon(img, [(242, 128), (160, 166), (160, 244), (242, 206)], (color[0] * 0.28, color[1] * 0.28, color[2] * 0.28, 242))
    draw_polygon(img, [(78, 206), (160, 244), (242, 206), (160, 276)], (5, 8, 13, 230))
    for i in range(4):
        x = 98 + i * 24
        draw_round_rect(img, x, 168, 14, 34, 3, (accent[0], accent[1], accent[2], 180))
        draw_round_rect(img, 202 - i * 24, 168, 14, 34, 3, (accent[0], accent[1], accent[2], 120))
    draw_line(img, 80, 128, 160, 92, (255, 255, 255, 75), 2)
    draw_line(img, 160, 92, 240, 128, (255, 255, 255, 60), 2)
    png_write(os.path.join(OUT_DIR, f"building_{name}.png"), w, h, img)


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    save_background()
    tiles = {
        "start": (40, 235, 220, 255),
        "resource": (255, 195, 45, 255),
        "hard": (255, 82, 56, 255),
        "casual": (42, 150, 255, 255),
        "event": (180, 72, 255, 255),
        "shop": (255, 126, 42, 255),
        "flight": (48, 232, 115, 255),
        "boss": (255, 42, 70, 255),
    }
    for name, color in tiles.items():
        save_tile(name, color)
    save_panel("hud_top_frame", (704, 132), (36, 238, 190, 255), 18)
    save_panel("hud_message_bar", (640, 68), (36, 238, 190, 255), 16)
    save_panel("panel_history", (332, 146), (36, 238, 190, 255), 14)
    save_panel("control_bottom_frame", (704, 150), (36, 238, 190, 255), 22)
    save_panel("modal_frame", (640, 460), (255, 196, 56, 255), 20)
    save_button("button_dice", (35, 238, 132, 255), (190, 150))
    save_button("button_boss", (255, 58, 70, 255), (160, 128))
    save_button("button_camera", (220, 236, 255, 255), (128, 128))
    save_button("button_multiplier", (38, 245, 176, 255), (96, 112))
    save_building("coin_shop", (255, 190, 40, 255), (255, 226, 92, 255))
    save_building("workshop", (174, 68, 255, 255), (236, 116, 255, 255))
    save_building("mahjong_house", (40, 238, 130, 255), (112, 255, 186, 255))


if __name__ == "__main__":
    main()
