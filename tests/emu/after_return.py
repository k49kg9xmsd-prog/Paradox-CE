"""Check Goto after a successful call followed by an error on the next line."""

from itertools import product
from pathlib import Path
from subprocess import run
import sys

from errors import ASM, ERRORS, HEADER, lcd, make


def cursor_bounds(folder):
    # Ignore status icons. Locate the flashing cell rather than matching
    # an entire old editor screenshot. The target is ')' in line 3, ':1+)'.
    frames = [(folder / f"frame{i}").read_bytes() for i in range(7)]
    if any(len(frame) != 320*240*4 for frame in frames):
        raise ValueError("short LCD capture")
    diff = set()
    for frame in frames[1:]:
        for i in range(32*320, 240*320):
            if frame[4*i:4*i+4] != frames[0][4*i:4*i+4]:
                diff.add((i % 320, i // 320))
    if not diff:
        raise ValueError("no cursor transition")
    xs, ys = zip(*diff)
    return min(xs), min(ys), max(xs), max(ys)


def main(exe, state, work):
    for loc, statement in product(("r", "a"), (b"_SRC", ASM)):
        mode = "direct" if statement == b"_SRC" else "explicit"
        folder = work / (loc + mode)
        folder.mkdir(parents=True, exist_ok=True)
        (folder / "src.8xp").write_bytes(make(HEADER + b"C9", name=b"SRC"))
        caller = b"\xe1?" + statement + b"?1\x70\x11"
        (folder / "caller.8xp").write_bytes(make(caller, name=b"CALLER"))
        args = [exe, state, loc+"src.8xp", "rcaller.8xp", "*CALLER", "+950", "@error", "70", "60"]
        for i in range(7):
            args.extend(["+160", f"@frame{i}"])
        args.extend(["15", "16", "66", "+500", "?end", "Rcaller.8xp", loc.upper()+"src.8xp"])
        proc = run(args, cwd=folder, check=True, capture_output=True, timeout=100, text=True)
        if proc.stderr or "end home=1" not in proc.stdout or lcd(folder / "error", 110) != ERRORS["SYNTAX"]:
            raise ValueError((folder.name, proc.stdout, proc.stderr))
        bounds = cursor_bounds(folder)
        if bounds != (38, 99, 47, 112):
            raise ValueError((folder.name, bounds))
        print(f"PASS {mode} {loc.upper()} SYNTAX line 3 cursor {bounds} files and placement intact")


if __name__ == "__main__":
    main(*(Path(x).resolve() for x in sys.argv[1:]))
