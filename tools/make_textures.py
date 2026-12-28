#!/usr/bin/env python3
"""Genera tutte le texture del gioco da zero (nessuna fonte esterna). Richiede numpy e Pillow.

Uso: python3 tools/make_textures.py    (scrive in textures/)
"""
import math
import zlib
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "textures"
rng = np.random.default_rng(66)
# Devono coincidere con shaders/light.gdshaderinc
TO_SUN = (-0.739, 0.549, 0.390)
HAZE_SRGB = [0.715, 0.762, 0.769]


def noise(size, beta, low=1, stretch=(1.0, 1.0)):
    """Rumore frattale periodico, normalizzato tra 0 e 1."""
    fy = np.fft.fftfreq(size)[:, None] * size * stretch[0]
    fx = np.fft.rfftfreq(size)[None, :] * size * stretch[1]
    f = np.hypot(fx, fy)
    amplitude = np.where(f >= low, 1.0 / np.maximum(f, 1.0) ** beta, 0.0)
    spectrum = np.fft.rfft2(rng.standard_normal((size, size))) * amplitude
    out = np.fft.irfft2(spectrum, s=(size, size))
    lo, hi = np.percentile(out, [1, 99])
    return np.clip((out - lo) / (hi - lo), 0, 1).astype(np.float32)


def cells(size, nx, ny, warp=0.0):
    """Celle di Voronoi periodiche: distanza dal bordo (0 = bordo) e valore casuale per cella."""
    jitter = rng.random((ny, nx, 2)).astype(np.float32) * 0.8 + 0.1
    value = rng.random((ny, nx)).astype(np.float32)
    y, x = np.mgrid[0:size, 0:size].astype(np.float32) / size
    if warp:
        x = x + (noise(size, 1.8) - 0.5) * warp
        y = y + (noise(size, 1.8) - 0.5) * warp
    gx, gy = x * nx, y * ny
    ix, iy = np.floor(gx).astype(int), np.floor(gy).astype(int)
    first = np.full((size, size), 9.0, np.float32)
    second = first.copy()
    owner = np.zeros((size, size), np.float32)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            cx, cy = (ix + dx) % nx, (iy + dy) % ny
            d = np.hypot(ix + dx + jitter[cy, cx, 0] - gx, iy + dy + jitter[cy, cx, 1] - gy)
            closer = d < first
            second = np.where(closer, first, np.minimum(second, d))
            owner = np.where(closer, value[cy, cx], owner)
            first = np.where(closer, d, first)
    return second - first, owner


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def save_rgb(name, rgb):
    Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).save(OUT / f"{name}.png")


def save_normal(name, height, strength):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(height)])
    save_rgb(name, n / np.linalg.norm(n, axis=2, keepdims=True) * 0.5 + 0.5)


def mix(a, b, t):
    return np.asarray(a) * (1 - t[..., None]) + np.asarray(b) * t[..., None]


def skin():
    size = 1024
    small, tone = cells(size, 46, 46, 0.02)
    large, _ = cells(size, 9, 9, 0.12)
    scales = smooth(0.0, 0.4, small)
    folds = smooth(0.0, 0.13, large)
    grain = noise(size, 0.7, 20)
    height = scales * 0.65 + folds * 0.8 + grain * 0.12
    save_normal("skin_normal", height, 3.2)
    shade = 0.5 + 0.28 * scales + 0.1 * folds + 0.12 * tone + 0.12 * (noise(size, 1.5) - 0.5)
    save_rgb("skin", mix([1.0, 0.95, 0.88], [0.95, 1.0, 0.97], noise(size, 1.6)) * shade[..., None])


def ground():
    size = 1024
    soil = noise(size, 1.1, 3)
    rgb = mix([0.13, 0.09, 0.055], [0.29, 0.21, 0.13], soil)
    base = Image.fromarray((rgb * 255).astype(np.uint8))
    depth = Image.fromarray((soil * 70).astype(np.uint8))
    paint, relief = ImageDraw.Draw(base), ImageDraw.Draw(depth)
    palette = [(96, 66, 38), (122, 84, 46), (74, 51, 32), (139, 105, 62), (61, 46, 30), (84, 78, 42), (150, 122, 80)]
    total = 8000
    for i in range(total):
        cx, cy = rng.random(2) * size
        angle = rng.random() * math.tau
        needle = rng.random() < 0.62
        length = rng.uniform(16, 44) if needle else rng.uniform(12, 30)
        width = rng.uniform(1.2, 2.4) if needle else length * rng.uniform(0.16, 0.28)
        light = rng.uniform(0.55, 1.12) * (0.7 + 0.35 * i / total)
        color = tuple(int(min(255, c * light)) for c in palette[rng.integers(len(palette))])
        dark = tuple(int(c * 0.62) for c in color)
        level = int(70 + 170 * i / total)
        ax, ay = math.cos(angle), math.sin(angle)
        for ox in (-size, 0, size):
            for oy in (-size, 0, size):
                x, y = cx + ox, cy + oy
                if not (-50 < x < size + 50 and -50 < y < size + 50):
                    continue
                a = (x - ax * length / 2, y - ay * length / 2)
                b = (x + ax * length / 2, y + ay * length / 2)
                left = (x - ay * width, y + ax * width)
                right = (x + ay * width, y - ax * width)
                paint.polygon([a, left, b], fill=color)
                paint.polygon([a, right, b], fill=dark)
                relief.polygon([a, left, b, right], fill=level)
    rgb = np.asarray(base, np.float32) / 255
    height = np.asarray(depth.filter(ImageFilter.GaussianBlur(0.8)), np.float32) / 255
    moss = smooth(0.56, 0.74, noise(size, 1.7) + (noise(size, 0.8, 12) - 0.5) * 0.35)
    fuzz = noise(size, 0.35, 40)
    rgb = mix(rgb, mix([0.1, 0.12, 0.045], [0.31, 0.33, 0.15], fuzz), moss * 0.85)
    # Il sole e' fermo: il rilievo del suolo si puo' dipingere direttamente nel colore.
    relief = height * (1 - moss) + (fuzz * 0.35 + 0.5) * moss
    slope = (relief - np.roll(relief, (3, -3), (0, 1))) * 1.5
    save_rgb("ground", rgb * (1.25 + np.clip(slope, -0.7, 0.9))[..., None])


def bark():
    size = 512
    plates, tone = cells(size, 9, 3, 0.16)
    fissure = smooth(0.0, 0.3, plates)
    fiber = noise(size, 0.9, 4, (1.0, 0.22))
    rgb = mix([0.09, 0.065, 0.05], [0.4, 0.31, 0.24], np.clip(fissure * 0.62 + fiber * 0.4 + tone * 0.12 - 0.08, 0, 1))
    rgb = mix(rgb, [0.33, 0.36, 0.25], smooth(0.62, 0.85, noise(size, 1.5)) * 0.4)
    save_rgb("bark", rgb)


def save_card(name, image, size):
    """Riduce la scheda e riempie di verde i pixel trasparenti, per evitare bordi chiari."""
    image = image.resize(size, Image.LANCZOS)
    data = np.asarray(image, np.float32) / 255
    alpha = data[..., 3:]
    mean = (data[..., :3] * alpha).sum((0, 1)) / max(alpha.sum(), 1.0)
    rgb = np.where(alpha > 0.02, data[..., :3], mean)
    save = np.dstack([rgb, alpha])
    Image.fromarray((np.clip(save, 0, 1) * 255).astype(np.uint8), "RGBA").save(OUT / f"{name}.png")


def leaf(draw, x, y, angle, length, width, color):
    ax, ay = math.cos(angle), math.sin(angle)
    mid = 0.4
    tip = (x + ax * length, y + ay * length)
    for side, light in ((1, 1.0), (-1, 0.76)):
        edge = (x + ax * length * mid - ay * width * side, y + ay * length * mid + ax * width * side)
        near = (x + ax * length * 0.08 - ay * width * 0.7 * side, y + ay * length * 0.08 + ax * width * 0.7 * side)
        draw.polygon([(x, y), near, edge, tip], fill=tuple(int(c * light) for c in color) + (255,))


def green(base, spread):
    light = rng.uniform(1 - spread, 1 + spread)
    warm = rng.uniform(-10, 16)
    return (int(np.clip(base[0] * light + warm, 0, 255)), int(np.clip(base[1] * light, 0, 255)), int(np.clip(base[2] * light, 0, 255)))


def fern():
    """Fronda bipennata: base in basso, punta in alto."""
    w, h = 1024, 2048
    image = Image.new("RGBA", (w, h))
    draw = ImageDraw.Draw(image)
    pairs = 30
    for i in range(pairs):
        t = (i + 0.6) / pairs
        y = h * (0.97 - 0.95 * t)
        reach = w * 0.49 * min(1.0, 0.5 + t * 2.2) * (1 - t) ** 0.72 + 8
        for side in (-1, 1):
            tilt = -0.32 - 0.35 * t
            ax, ay = math.cos(tilt) * side, math.sin(tilt)
            count = max(4, int(reach / 21))
            color = green((74, 112, 42), 0.16)
            for j in range(count):
                k = (j + 0.5) / count
                px, py = w / 2 + ax * reach * k, y + ay * reach * k + 26 * k * k
                size = (h / pairs) * 0.66 * (1 - k) ** 0.55 + 5
                for up in (-1, 1):
                    leaf(draw, px, py, math.atan2(ay, ax) + up * 1.12, size, size * 0.27, color)
            draw.line([(w / 2, y), (w / 2 + ax * reach, y + ay * reach + 24)], fill=(108, 112, 52, 255), width=4)
    draw.line([(w / 2, h), (w / 2, h * 0.04)], fill=(112, 98, 48, 255), width=11)
    save_card("fern", image, (256, 512))


def branch():
    """Ramo di conifera con rametti fitti: attacco in basso, punta in alto."""
    w, h = 1024, 2048
    image = Image.new("RGBA", (w, h))
    draw = ImageDraw.Draw(image)
    draw.line([(w / 2, h), (w / 2, h * 0.08)], fill=(70, 52, 36, 255), width=17)
    for i in range(46):
        t = (i + 0.4) / 46
        y = h * (0.99 - 0.93 * t)
        side = 1 if i % 2 else -1
        reach = w * 0.46 * min(1.0, 0.42 + t * 1.9) * (1 - t) ** 0.6 * rng.uniform(0.78, 1.05) + 30
        tilt = -0.55 - 0.45 * t + rng.uniform(-0.1, 0.1)
        ax, ay = math.cos(tilt) * side, math.sin(tilt)
        draw.line([(w / 2, y), (w / 2 + ax * reach, y + ay * reach)], fill=(76, 62, 38, 255), width=7)
        base = green((46, 78, 38), 0.22)
        for j in range(int(reach / 6)):
            k = j * 6 / reach
            px, py = w / 2 + ax * reach * k, y + ay * reach * k
            for up in (-1, 1):
                leaf(draw, px, py, math.atan2(ay, ax) + up * rng.uniform(0.5, 0.95), rng.uniform(40, 62) * (1 - 0.45 * k), 6.5, green(base, 0.14))
    save_card("branch", image, (256, 512))


def ripples():
    save_normal("ripples_normal", noise(256, 1.6, 2), 9.0)


def sky():
    """Mezza volta celeste: orizzonte in basso, zenit in alto, alone attorno al sole."""
    w, h = 1024, 512
    v, u = np.mgrid[0:h, 0:w].astype(np.float32)
    height = np.sin((1 - v / (h - 1)) * math.pi / 2)
    turn = (u / w) * math.tau
    flat = np.sqrt(np.maximum(1 - height**2, 0))
    toward = np.sin(turn) * flat * TO_SUN[0] + height * TO_SUN[1] + np.cos(turn) * flat * TO_SUN[2]
    rgb = mix(HAZE_SRGB, [0.24, 0.43, 0.66], smooth(0.02, 0.75, height) ** 0.75)
    shape = noise(w, 1.75, 2, (1.0, 2.0))[:h * 2:2][:h]
    cover = smooth(0.5, 0.88, shape) * smooth(0.06, 0.3, height) * 0.8
    lit = 0.8 + 0.2 * noise(w, 1.4, 3)[:h] + 0.12 * np.clip(toward, 0, 1)
    rgb = mix(rgb, [0.98, 0.95, 0.9], cover) * (1 - cover[..., None] * (1 - lit[..., None]))
    glow = np.clip(toward, 0, 1)
    rgb = rgb + np.asarray([1.0, 0.86, 0.6]) * (0.3 * glow**10 + 0.9 * glow**400)[..., None]
    save_rgb("sky", rgb)


def shadow_stamp():
    """Ombra di un albero alto 15 m, con la base al centro del bordo inferiore (24 m per lato)."""
    size = 480
    image = Image.new("L", (size, size))
    draw = ImageDraw.Draw(image)
    scale = size / 24
    reach = math.hypot(TO_SUN[0], TO_SUN[2]) / TO_SUN[1]
    draw.line([(size / 2, size), (size / 2, size - 15 * reach * scale)], fill=230, width=int(0.6 * scale))
    for i in range(230):
        k = rng.random()
        y = 4.2 + 10.4 * k
        length = (3.9 - 3.0 * k**1.3) * rng.uniform(0.6, 1.05)
        angle = rng.random() * math.tau
        x0, y0 = size / 2, size - y * reach * scale
        x1, y1 = x0 + math.cos(angle) * length * scale, y0 + math.sin(angle) * length * scale
        px, py = -math.sin(angle) * length * 0.13 * scale, math.cos(angle) * length * 0.13 * scale
        mx, my = (x0 + x1) / 2, (y0 + y1) / 2
        draw.polygon([(x0, y0), (mx + px, my + py), (x1, y1), (mx - px, my - py)], fill=215)
    alpha = image.filter(ImageFilter.GaussianBlur(3)).resize((120, 120), Image.LANCZOS)
    black = Image.new("L", alpha.size, 0)
    Image.merge("RGBA", (black, black, black, alpha)).save(OUT / "tree_shadow.png")


IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://textures/{name}.png"

[params]

compress/mode={mode}
compress/normal_map={normal}
mipmaps/generate={mips}
detect_3d/compress_to=0
"""

# Letta come immagine, perche' il gioco la compone nella mappa delle ombre.
IMAGE_IMPORT = """[remap]

importer="image"
type="Image"

[deps]

source_file="res://textures/tree_shadow.png"

[params]

"""


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    for make in (skin, ground, bark, fern, branch, ripples, sky, shadow_stamp):
        rng = np.random.default_rng(zlib.crc32(make.__name__.encode()))
        make()
    for path in OUT.glob("*.png"):
        if path.stem == "tree_shadow":
            Path(f"{path}.import").write_text(IMAGE_IMPORT)
            continue
        settings = Path(f"{path}.import")
        if not settings.exists():
            normal = 1 if path.stem.endswith("_normal") else 2
            settings.write_text(IMPORT.format(name=path.stem, mode=0 if path.stem == "sky" else 2, normal=normal, mips=str(path.stem != "sky").lower()))
