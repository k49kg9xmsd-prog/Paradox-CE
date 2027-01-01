"""Check the displayed indexed page and the live backlight separately."""

from hashlib import sha256
from pathlib import Path


# Indexed rows from the reviewed default panel and a single lowercase edit.
# The live backlight byte is checked independently of the rendered digits.
DEFAULT_ROWS = {105: "bee9c55aaf26f153", 106: "de45d962a773dc27"}
# The conflict case also captures the Brightness row before and after a tap.
LIGHT_ROWS = {105: "405496de6e44df84", 106: "c0b16f1a1dc039ec"}
LOWERCASE_ROWS = {105: "28557dac25a7b4a4", 106: "7428ab5c7ec391ee"}


def panel(path, rows, light=None):
    raw = Path(path).read_bytes()
    if len(raw) != 320 * 240 + 1:
        raise ValueError(f"{path}: incomplete indexed screen")
    label = b"".join(raw[320*y+145:320*y+202] for y in range(8, 30))
    if sha256(label).hexdigest()[:16] != "f8f09e745d3f3c1a":
        raise ValueError(f"{path}: expected the 1.1b1 header")
    actual = sha256(raw[320 * 38:320 * 214]).hexdigest()[:16]
    if rows is not None and actual != rows:
        raise ValueError(f"{path}: unexpected panel rows {actual}")
    if light is not None and raw[-1] != light:
        raise ValueError(f"{path}: expected brightness {light}, got {raw[-1]}")
    return raw


