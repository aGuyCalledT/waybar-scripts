#!/usr/bin/env python3
"""Generate the macos-rice wallpapers: a light and a dark version of the same
abstract scene (layered, softly lit waves), like the dynamic wallpaper pairs
of macOS. Original artwork, written from scratch.

    python3 make-wallpapers.py [OUTDIR] [WIDTH HEIGHT]
Needs numpy and Pillow.
"""
import sys
import numpy as np
from PIL import Image

out = sys.argv[1] if len(sys.argv) > 1 else "."
W, H = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (3840, 2160)

def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)

def lerp(a, b, t):
    return a + (b - a) * t[..., None]

def smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)

# (top colour, bottom colour) of the sky, then waves from back to front:
# (base height 0..1, amplitude, frequency, phase, colour left, colour right)
SCENES = {
    "dark": dict(
        sky=("#060814", "#1a1140"),
        waves=[
            (0.36, 0.10, 1.1, 0.4, "#2b1f6b", "#5a2a8a"),
            (0.48, 0.12, 0.9, 2.1, "#1c2f86", "#3a1f7a"),
            (0.60, 0.09, 1.4, 4.0, "#0f4aa8", "#6a2fa0"),
            (0.72, 0.08, 1.2, 1.2, "#0a2e6e", "#12409a"),
            (0.85, 0.06, 1.7, 3.3, "#071b45", "#0c2a66"),
        ],
        glow=("#7a5cff", 0.55, 0.30, 0.35),
        glow_strength=0.35, depth=0.35, vignette=0.18,
    ),
    "light": dict(
        sky=("#dcebff", "#fbf0ff"),
        waves=[
            (0.36, 0.10, 1.1, 0.4, "#b9c8ff", "#e4c4ff"),
            (0.48, 0.12, 0.9, 2.1, "#8fb0ff", "#d1b2ff"),
            (0.60, 0.09, 1.4, 4.0, "#5f93ff", "#c39bff"),
            (0.72, 0.08, 1.2, 1.2, "#3f7cf5", "#7f8cff"),
            (0.85, 0.06, 1.7, 3.3, "#2f63d9", "#5b7cf0"),
        ],
        glow=("#fff6ec", 0.62, 0.22, 0.40),
        glow_strength=0.22, depth=0.16, vignette=0.05,
    ),
}

def render(scene):
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u = x / W
    v = y / H
    a, b = hexc(scene["sky"][0]), hexc(scene["sky"][1])
    img = lerp(a, b, smooth(v))

    # soft light source behind the waves
    gc, gx, gy, gs = scene["glow"]
    d = ((u - gx) ** 2 * (W / H) ** 2 + (v - gy) ** 2) / gs ** 2
    img = img + hexc(gc) * (np.exp(-d) * scene["glow_strength"])[..., None]

    aspect = W / H
    for i, (base, amp, freq, ph, cl, cr) in enumerate(scene["waves"]):
        xs = u * aspect
        edge = (base
                + amp * np.sin(freq * xs * 2.2 + ph)
                + amp * 0.45 * np.sin(freq * 3.1 * xs + ph * 1.7)
                + amp * 0.18 * np.sin(freq * 7.3 * xs + ph * 0.3))
        dist = v - edge                      # > 0 below the edge
        inside = smooth(dist * H / 3 + 0.5)  # anti-aliased mask
        col = lerp(hexc(cl), hexc(cr), smooth(u))
        # body gets darker towards the bottom and lighter at the crest
        depth = np.clip(dist / 0.35, 0, 1)
        col = col * (1 - scene["depth"] * depth[..., None])
        crest = np.exp(-np.maximum(dist, 0) * H / 18.0)
        col = col + (0.22 - 0.03 * i) * crest[..., None]
        # shadow cast on what is behind, just above the edge
        shade = np.exp(-np.maximum(-dist, 0) * H / 60.0) * (1 - inside) * (0.28 if scene["depth"] > 0.2 else 0.14)
        img = img * (1 - shade[..., None])
        img = img * (1 - inside[..., None]) + col * inside[..., None]

    # gentle vignette + film grain against banding
    vig = 1 - scene["vignette"] * (((u - 0.5) * 1.6) ** 2 + ((v - 0.45) * 1.6) ** 2)
    img = img * vig[..., None]
    rng = np.random.default_rng(7)
    img = img + rng.normal(0, 1.2 / 255, img.shape).astype(np.float32)
    return Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB")

for name, scene in SCENES.items():
    path = f"{out}/{name}.jpg"
    render(scene).save(path, quality=93, optimize=True, progressive=True, subsampling=0)
    print("wrote", path)
