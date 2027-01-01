"""Build indexed CE panel artwork and scan-converted vector animation."""

from geometry import *
from pack import pack
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
from functools import lru_cache
import os
import ast
from struct import pack as binary

source_dir = Path(__file__).resolve().parents[1] / "src"
version = ast.literal_eval((source_dir / "version.inc").read_text().split(":=", 1)[1].strip())
out = []
sprite_sizes = []
stream_sizes = {}
total = 0


def emit(name, data, compress=False):
    if compress:
        stream_sizes[name] = len(data)
        data = pack(bytes(data))
    global total
    total += len(data)
    if len(data) > 400:
        print(name, len(data))
    if name:
        out.append(name + ":")
    for k in range(0, len(data), 32):
        out.append("    db " + ",".join(map(str, data[k : k + 32])))


def rgb(c):
    return bytes.fromhex(c)


def blend(a, b, f):
    return bytes(round(i + (j - i) * f) for i, j in zip(a, b))


def color(c):
    r, g, b = c
    return binary("<H", ((g >> 2 & 1) << 15) | ((r >> 3) << 10) | ((g >> 3) << 5) | (b >> 3))


def pal(cs):
    return b"".join(map(color, cs))


def gradient(f):
    stops = ["321570", "202491", "103C86", "402080", "86236C", "5B197E"]
    n = (f % 1) * len(stops)
    k = int(n)
    return blend(rgb(stops[k]), rgb(stops[(k + 1) % len(stops)]), (1 - cos((n - k) * pi)) / 2)


bg = [gradient((i - 5) / 96) for i in range(96)]
emit("assetGradient", pal(bg * 2))
bands = [("FFB3EB", "B688FF"), ("B989FF", "568FFF"), ("7058FF", "EB6CDA")]
front = [blend(rgb(a), rgb(b), t / 43) for a, b in bands for t in range(44)]
emit("assetForeground", pal(front))
rows = bytearray()
for j in range(4):
    for y in range(256):
        rows.append(
            y // 3 if not j else 96 + 44 * (j - 1) + min(43, max(0, round((y - 20) * 43 / 123)))
        )
emit("assetRowColors", rows, True)


@lru_cache(None)
def font(size, display=False):
    if display:
        return ImageFont.truetype(os.getenv("DISPLAY_FONT", "SpaceGrotesk_700Bold.ttf"), size)
    return ImageFont.truetype(os.getenv("LATIN_FONT", "Lato_700Bold.ttf"), size)


def start(h):
    global im, d
    im = Image.new("L", (320, h), 0)
    d = ImageDraw.Draw(im)


def text(x, y, s, sz, index=228, align="l", display=False, space=0):
    fo = font(sz, display)
    mask = Image.new("L", im.size)
    dm = ImageDraw.Draw(mask)
    l, t, r, b = dm.textbbox((0, 0), s, font=fo)
    if space:
        r = sum(fo.getlength(ch) + space for ch in s) - space
    if align == "m":
        x -= round((r - l) / 2)
    elif align == "r":
        x -= r - l
    assert x >= 0 and x + (r - l) <= 321, (s, x, r)
    if space:
        for ch in s:
            dm.text((round(x), y - (b - t) // 2 - t), ch, font=fo, fill=255)
            x += fo.getlength(ch) + space
    else:
        dm.text((x - l, y - (b - t) // 2 - t), s, font=fo, fill=255)
    im.paste(
        mask.point([index + round(i * 3 / 255) for i in range(256)]),
        mask=mask.point([255 if i >= 43 else 0 for i in range(256)]),
    )


def save(name):
    # Encoded as offset, count, literal bytes for each nontransparent streak
    data = bytearray()
    p = im.tobytes()
    i = 0
    last = 0
    while i < len(p):
        if not p[i]:
            i += 1
            continue
        start = i
        while i < len(p) and i - start < 255 and p[i]:
            i += 1
        data += binary("<HB", start - last, i - start) + p[start:i]
        last = i
    data += bytes(3)
    sprite_sizes.append(len(data))
    emit(name, data, True)


def shades(a, b):
    return [blend(rgb(a), rgb(b), t / 3) for t in range(4)]


ui = (
    shades("492B8A", "FFFFFF")
    + shades("452174", "ECDDFD")
    + shades("EEE9FF", "221644")
    + shades("242248", "FCF9FF")
    + shades("432978", "FFB6DE")
    + list(
        map(
            rgb,
            ["EEE9FF", "18163E", "8176B2", "FA9EE6", "292352", "F5E5FF", "6946D4", "FFDAF8"],
        )
    )
)
emit("assetPalette", pal(ui))
emit(
    "assetSplashFade",
    b"".join(
        pal(
            [
                blend(c, gradient(((i // 4) * 10 + 64 - 17) / 96), (1 - cos(pi * k / 10)) * 0.5)
                for i, c in enumerate(ui[:8])
            ]
        )
        for k in range(11)
    ),
)

emit(
    "assetSplashLighten",
    b"".join(
        pal([blend(c, rgb("FFFFFF"), f) for c in bg[73:] + bg[:73] + front])
        for f in (0.18, 0.55, 0.87)
    ),
    compress=True,
)
start(36)
text(160, 18, "PARADOX", 29, 228, "m", True, 4)
save("assetWordmark")
start(20)
text(160, 10, "What if ASM had never been removed?", 15, 232, "m")
save("assetTagline")
# Static graphics and shared proportional font. Each text line has
# a palette base, a page offset and a string of little-endian glyph IDs.
start(24)
d.rounded_rectangle((8, 0, 311, 23), 7, fill=248)
save("assetButton")
start(21)
d.rounded_rectangle((8, 0, 311, 20), 6, fill=248)
save("assetRowHighlight")
for val in (0, 1):
    start(18)
    d.rounded_rectangle((0, 0, 55, 17), 9, fill=254 if val else 249)
    x = 46 if val else 9
    d.ellipse((x - 5, 4, x + 5, 14), fill=231 if val else 250)
    text(19 if val else 35, 9, "ON" if val else "OFF", 12, 240, "m")
    save("assetSwitch" + str(val))
start(18)
d.rounded_rectangle((0, 0, 55, 17), 9, fill=249)
d.rectangle((21, 8, 34, 9), fill=231)
save("assetSwitchUnknown")
# Two-bit coverage with 0 transparent. Horizontal origin includes a
# small bearing to retain negative left sidebearings.
glyphs = {}
atlas = bytearray()


@lru_cache(None)
def glyph_font(c, size):
    if c in "↑↓←→":
        return ImageFont.truetype(os.getenv("ARROW_FONT", "DejaVuSans-Bold.ttf"), 15)
    return font(size, size >= 20)


def glyph(c, size):
    if (c, size) in glyphs:
        return glyphs[c, size]
    f = glyph_font(c, size)
    m = Image.new("L", (32, 32))
    ImageDraw.Draw(m).text((2, 24), c, font=f, anchor="ls", fill=255)
    x, y, r, b = m.getbbox() or (2, 24, 3, 25)
    w = (r - x + 3) // 4
    assert 0 < w <= 8
    idx = len(atlas) + 1
    glyphs[c, size] = idx
    atlas.extend([(320 * y + x) & 255, (320 * y + x) >> 8, w, b - y, round(f.getlength(c))])
    for v in range(y, b):
        for u in range(x, x + 4 * w, 4):
            a = 0
            for i in range(4):
                a = 4 * a + round(m.getpixel((u + i, v)) * 3 / 255)
            atlas.append(a)
    return idx


def lines(name, *items):
    buf = bytearray()
    for item in items:
        y, s, *opts = item
        size, col, x = opts + [14, 231, None][len(opts) :]
        width = sum(round(glyph_font(c, size).getlength(c)) for c in s)
        if x == None:
            x = (320 - width) // 2
        if x < 0:
            x = 320 + x - width
        assert x >= 1 and x + width <= 319, (s, x, width)
        o = 320 * (y + round(size * 0.36) - 24) + x - 2
        buf.extend(binary("<BH", col - 3, o & 65535) + bytes([(o >> 16) & 255]))
        for c in s:
            buf.extend(binary("<H", glyph(c, size)))
        buf.extend(bytes(2))
    buf.append(0)
    emit(name, buf)


lines("assetPanelHeader", (20, "Paradox", 22, 231, 55), (22, version, 14, 247, 151))
lines("assetPanelFooter", (227, "← Off   → On     ENTER Select     CLEAR Exit"))
for i, s in enumerate(
    [
        "Invert colors",
        "Lowercase input",
        "Auto power off",
        "Run ASM directly",
        "Brightness",
        "Restore defaults",
        "About Paradox",
        "Disable Paradox",
    ]
):
    items = [(11, s, 15, 231 if i != 7 else 247, 20)]
    if i >= 5:
        items.append((11, "›", 22, 231, 289))
    if i == 4:
        items.extend([(11, "<", 15, 231, 242), (11, ">", 15, 231, 291)])
    lines("assetRow" + str(i), *items)
out.append("assetRowOffsets:")
for i in range(8):
    out.append(f"    dl assetRow{i}-assetPanelHeader")
prompt_names = ("assetResetPrompt", "assetDisablePrompt", "assetSaveError", "assetDisplayBusy")
for i, (h, s, t) in enumerate(
    [
        (
            "Restore defaults?",
            "Reset all four switches?",
            "Brightness will stay the same.",
        ),
        ("Disable Paradox?", "The switches will return to defaults.", "Open Paradox to enable it again."),
        (
            "Guide not saved",
            "Check free Archive space.",
            "The guide will appear next time.",
        ),
        ("Display busy", "Try again later.", "Press CLEAR to return."),
    ]
):
    lines(prompt_names[i], (80, h, 22), (113, s), (134, t))
lines("assetSaveConflict", (80, "Guide not saved", 22),
      (113, "Check The guide will appear next time."),
      (134, "No files were changed."))
lines("assetConfirmOrCancel", (190, "ENTER  Confirm      CLEAR  Cancel", 14, 239))
lines("assetBack", (190, "CLEAR  Back", 14, 239))
for i in range(4):
    start(8)
    for j in range(4):
        x = 136 + 16 * j
        if i == j:
            d.rounded_rectangle((x - 6, 1, x + 6, 6), 3, fill=231)
        else:
            d.ellipse((x - 2, 2, x + 2, 6), fill=250)
    save("assetPageDots" + str(i))
lines("assetGuideStart", (221, "ENTER   Continue", 14, 239))
lines(
    "assetGuideDescription",
    (100, "What is Paradox?", 22),
    (124, "Paradox restores ASM on your TI-84 Plus CE."),
    (144, "Launch games and apps directly from PRGM."),
    (164, "Try lowercase input, inverted colors and more."),
)
lines("assetGuideNavigation", (221, "←   Back", 14, 239, 28), (221, "ENTER   Continue", 14, 239, -29))
lines(
    "assetGuideWarning",
    (99, "Before You Begin", 22),
    (122, "Some older ASM programs may not work."),
    (140, "We're working to improve compatibility.", 14, 235),
    (163, "Crashes can happen. Back up your data.", 14, 247),
)
for i in range(4):
    lines(
        "assetWarningNav" + str(i),
        (221, "←   Back", 14, 239, 28),
        (221, "I Understand (" + str(i) + ")" if i else "ENTER   I Understand", 14, 243, -29),
    )
# Fixed-width digit slots are independent of the label's position.
for i in range(10):
    lines("assetDigit" + str(i), (11, str(i), 15, 231, 0 + 2))
out.append("assetDigitOffsets:")
for i in range(10):
    out.append(f"    dl assetDigit{i}-assetPanelHeader")
lines(
    "assetGuideEnd",
    (113, "You're all set!", 22),
    (143, "Enjoy the freedom of ASM.", 15),
    (165, "Welcome to the other timeline.", 14, 247),
)
lines("assetGuideFinish", (221, "←   Back", 14, 239, 28), (221, "ENTER   Enjoy!", 14, 239, -29))
lines(
    "assetAbout",
    (99, "Paradox", 22, 231, 93),
    (101, "Version " + version, 14, 247, 189),
    (120, "Some things were never meant to be removed.", 14, 235),
    (143, "Developed by Tim_Lin  © 2026", 15),
    (161, "https://www.cemetech.net/users/Tim_Lin", 14, 235),
    (184, "Based on AsmHook2", 14, 247),
    (201, "RoccoLox Programs & Jacobly"),
)
lines(
    "assetAboutNavigation",
    (227, "CLEAR  Back", 14, 239, 22),
    (227, "ENTER  Replay Introduction", 14, 239, -22),
)
emit("assetGlyphs", atlas, True)
print("Atlas", len(atlas))


def smooth(t):
    t = min(1, max(0, t))
    return t * t * (3 - 2 * t)


def motion(n):
    k = n - 63
    angle = -9 + n * 0.41 + 12 * (max(0, k - 3.5) if k > 7 else max(k, 0) ** 2 / 14)
    # ramp angular velocity, pull in, then expand
    scale = 0.307 * (1 - 0.815 * smooth((k - 3) / 16) + 4.45 * (max(0, k - 19) / 14) ** 2.65)
    cy = 83 + 37 * smooth((k - 2) / 16)
    return angle, scale, 160, cy


def frame(n, idle=None, custom=None):
    angle, scale, x, y = idle or motion(n)
    slopes = [0]
    stream = bytearray()

    def slope(m):
        v = round(m * 256)
        if v not in slopes:
            slopes.append(v)
        return slopes.index(v)

    cuts_per_side = 1 if not idle and (n < 74 or n >= 87) else 0
    for face, points in custom or faces(angle, scale, x, y, cuts_per_side):
        edges = []
        ys = set()
        for (x1, y1), (x2, y2) in zip(points, points[1:] + points[:1]):
            if y1 > y2:
                x1, x2, y1, y2 = x2, x1, y2, y1
            if round(y1) == round(y2):
                continue
            m = (x2 - x1) / (y2 - y1)
            b = x1 - y1 * m
            ys.update([round(y1), round(y2)])
            if m:
                for limit in (0, 320):
                    z = (limit - b) / m
                    if y1 < z < y2:
                        ys.add(round(z))
            edges.append((round(y1), round(y2), m, b))
        cuts = sorted(set([max(0, min(240, t)) for t in ys]))
        for low, high in zip(cuts, cuts[1:]):
            row = low + 0.5
            pairs = sorted((m * row + b, m) for lo, hi, m, b in edges if lo <= low < hi)
            for (l, u), (r, v) in zip(pairs[0::2], pairs[1::2]):
                if l >= 320 or r <= 0:
                    continue
                if l < 0:
                    l = 0
                    u = 0
                if r > 320:
                    r = 320
                    v = 0
                if high - low == 1:
                    u = v = 0
                L = round(l * 256) + 128
                R = round(r * 256) + 128
                a = slope(u)
                b = slope(v)
                assert a < 8 and b < 8, (n, slopes)
                for i in range(high - low):
                    assert (
                        0 <= ((L + slopes[a] * i) >> 8) <= 320
                        and 0 <= ((R + slopes[b] * i) >> 8) <= 320
                    )
                stream += binary(
                    "<BBHHB",
                    low,
                    high - low,
                    L & 65535,
                    R & 65535,
                    (L >> 16) * 128 + (R >> 16) * 64 + a * 8 + b,
                )
        # end of one polygon
        stream.append(255)
    assert len(slopes) <= 8
    return (
        bytes([cuts_per_side * 3])
        + b"".join(
            (z & 0xFFFFFF).to_bytes(3, "little") for z in slopes + [0] * (8 - len(slopes))
        )
        + stream
    )


frames = [frame(n) for n in list(range(0, 63, 2)) + list(range(63, 97))]
print("Frames", sum(map(len, frames)), len(frames))
emit("assetSplashFrames", b"".join(frames))
big_frames, mini_frames = 48, 24
for name, cnt, scale, x, y in [("Big", big_frames, 0.201, 160, 46), ("Mini", mini_frames, 0.078, 29, 20)]:
    idle = [frame(n, (n * 120 / cnt, scale, x, y)) for n in range(cnt)]
    print(name, sum(map(len, idle)))
    emit("assetLogo" + name, b"".join(idle))
    if name == "Big":
        emit("assetAngleOffsets", b"".join(binary("<H", sum(map(len, idle[:k]))) for k in range(cnt)))
# Reusable nearest-pixel maps for the departing triangle. Source pixels
# come from a live vector pass so the angle never snaps back to zero.
path = bytearray()
for n in range(1, 23):
    t = smooth(n / 22)
    w = round(86 - 52 * t)
    x = round(160 - 131 * t - w / 2)
    y = round(46 - 26 * t - w / 2)
    assert 0 <= x <= 320 - w and 0 <= y <= 89 - w
    path += binary("<HB", y * 320 + x, w)
    path += bytes(min(85, int((i + 0.5) * 86 / w)) for i in range(w))
emit("assetExitScale", path + bytes(3), True)


def mapped(t):
    width = round(86 - 34 * t)
    return binary(
        "<HB", round(46 - 5 * t - width / 2) * 320 + round(160 - width / 2), width
    ) + bytes(int((j + 0.5) * 86 / width) for j in range(width))


shrink = b"".join(mapped(smooth(i / 10)) for i in range(1, 11))
grow = b"".join(mapped(1 - smooth(i / 10)) for i in range(1, 11))
compact = mapped(1)
assert shrink.endswith(compact)
emit("assetSlideScales", shrink + grow, True)

# The outer bevels converge, widening the triangular opening at the centre.
morph = []
transition = bytearray()
for n in range(13):
    t = smooth(n / 12)
    r = sqrt(3)
    # A, B, F and E stay on the outside. C, D carry the inner joint.
    a = 60 - 44 * t
    u = 40 + 25 * t
    h = 200
    A = (-a / r, -h)
    B = (a / r, -h)
    F = (-(3 * h + a) / (2 * r), (h - a) / 2)
    # E is the right-side junction of the lower strip, not the vertex.
    C = (-(180 + 69 * t) / r, u)
    D = ((120 + 75 * t) / r, u)
    E = ((150 + 72 * t) / r, (h - a) / 2)
    ff = []
    for j in range(3):
        for pts in ([F, A, B, C], [F, C, D, E]):
            ff.append((j + 1, transform(pts, j * 120, 0.1215 + 0.025 * t, 160, 41 + 7 * t)))
    morph.append(frame(n, (0, 1, 0, 0), ff))
    transition += pal(
        [
            blend(rgb(a), rgb(b), t)
            for a, b in zip(
                ["FFB3EB", "B989FF", "7058FF", "392075"],
                ["FF485C", "FF485C", "FF485C", "FFFFFF"],
            )
        ]
    )
emit("assetWarningFrames", b"".join(morph))
emit("assetWarningIndex", b"".join(binary("<H", sum(map(len, morph[:k]))) for k in range(13)))
emit("assetWarningColors", transition)
for i in range(2):
    emit(
        "assetWarningPulse" + str(i),
        pal(
            [
                blend(
                    rgb(["EB2844", "FF8074"][i]),
                    rgb(["FF5260", "FFE6BD"][i]),
                    (1 - cos(k * pi / 16)) / 2,
                )
                for k in range(17)
            ]
        ),
    )
# Leave the menu without text. Lift the corner mark, reverse its spin,
# split the three beams and dim the background all the way to black.
depart = []
for i in range(49):
    f = smooth(i / 21)
    d = smooth((i - 25) / 23)
    angle = -3 - 2.2 * i - 68 * smooth((i - 10) / 30)
    scale = 0.078 + 0.242 * f - 0.09 * d
    cx = 29 + 131 * f
    cy = 20 + 100 * f
    ff = []
    for j, pts in faces(angle, scale, cx, cy, 0):
        dx, dy = transform([(0, -204 * d)], angle + (j - 1) * 120 - 60)[0]
        ff.append((j, [(x + dx, y + dy) for x, y in pts]))
    depart.append(frame(i, (angle, scale, cx, cy), ff))
emit("assetDisableFrames", b"".join(depart))
# Each palette wraps at the current gradient phase.
fades = bytearray()
fade_count = 13
for i in range(fade_count):
    t = smooth(i / (fade_count - 1))
    colors = bg + [rgb(c) for c in ["FFB3EB", "AE8EFF", "B369FA"]]
    fades.extend(pal([blend(c, bytes(3), t) for c in colors]))
assert len(fades) == fade_count * (len(bg) + len(bands)) * 2
emit("assetDisableFades", fades, True)
muted = shades("EEE9FF", "918AA9")
emit("assetWarningMuted", pal(muted))
emit(
    "assetWarningReady",
    b"".join(
        pal([blend(a, b, smooth(t / 8)) for a, b in zip(muted, ui[8:12])]) for t in range(9)
    ),
)
# Emit the layout with the data. The assembler checks the actual RAM budget.
layout = {
    "ASSET_VERSION": '"' + version + '"',
    "ASSET_SPRITE_BYTES": max(86 * 86, *sprite_sizes, stream_sizes["assetSplashLighten"],
                               stream_sizes["assetDisableFades"]),
    "ASSET_BIG_FRAMES": big_frames,
    "ASSET_MINI_FRAMES": mini_frames,
    "ASSET_DISABLE_FRAMES": len(depart),
    "ASSET_DISABLE_FADES": fade_count,
    "ASSET_SCALE_BYTES": max(len(path) + 3, len(shrink) + len(grow)),
    "ASSET_ROW_BYTES": stream_sizes["assetRowColors"],
    "ASSET_GLYPH_BYTES": len(atlas),
    "GRADIENT_COLORS": len(bg),
    "FOREGROUND_COLORS": len(front),
    "PANEL_COLORS": len(ui),
    "ASSET_COMPACT_OFFSET": len(shrink) - len(compact),
    "ASSET_GROW_OFFSET": len(shrink),
}
out[:0] = [f"{name} := {value}" for name, value in layout.items()]
print("art total", total)
Path(__file__).resolve().parents[1].joinpath("src/ui/sprites.asm").write_text(
    "; Generated by tools/intro.py\n" + "\n".join(out) + "\n"
)
