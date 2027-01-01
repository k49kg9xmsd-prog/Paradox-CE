"""Build fixed TI-BASIC callers for tests/emu/basic_calls.c."""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
from test_compat import make

# Each test initializes Z, calls YZPROBE, then displays 43.
start = b"42\x04Z\x3f"
end = b"\x3f\xdeZ\x70" + b"1"
call = b"\x5fYZPROBE"
explicit = b"\xbb\x6a" + call
programs = {
    "YDIRECT": start + call + end,
    "YEXPL": start + explicit + b"\x11" + end,
    "YOPEN": start + explicit + end,
    "YCOLON": start + call + b"\x3e" + end[1:],
    "YNEST": start + b"\x5fYZCALL" + end,
    "YLOOP": start + b"\xd3I\x2b1\x2b2\x11\x3f" + call + b"\x3f\xd4" + end,
    "YKEEP": b"\xde\x2aRAM\x2a",  # never executed, an unrelated RAM sentinel
}

if __name__ == "__main__":
    out = Path(sys.argv[1])
    for name, body in programs.items():
        with (out / (name + ".8xp")).open("xb") as f:
            f.write(make(body, name=name.encode()))
