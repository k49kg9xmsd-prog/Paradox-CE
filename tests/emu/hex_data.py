"""Compiler test input only. Never execute the generated data."""
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
from test_compat import make

# Both whitespace tokens may occur between nibbles.
digits = bytes(range(256)).hex().upper().encode("ascii")
text = b"\x3f".join(b"\x29".join(bytes([c]) for c in digits[i:i+31])
                    for i in range(0, len(digits), 31))
Path("PXHEX.8xp").write_bytes(make(b"\xef\x7a" + text, name=b"PXHEX"))
