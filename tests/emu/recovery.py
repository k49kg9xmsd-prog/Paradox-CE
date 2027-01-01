"""Check installer refusal or cancel/retry in a disposable English CEmu guest."""

from hashlib import sha256
from pathlib import Path
from subprocess import run
import sys

from preferences import GUIDE, MARKER, OPEN, panel, view

# These fixtures contain eight system/library entries before the PF padding.
APPVARS = "15 61 70 60 +1300 73 73 60 +1200 " + "70 " * 8
REMOVE_PADDING = "17 70 60 +1300 15 16 66"
FINISH = GUIDE.rsplit(" ", 1)[0] + " +3300"


def check_screen(path, expected):
    frame = path.read_bytes()
    if len(frame) != 320 * 240 * 4:
        raise ValueError("Incomplete LCD capture")
    # Compare the visible prompt and choices, excluding the status bar.
    digest = sha256(frame[1280*32:1280*122]).hexdigest()[:16]
    if digest != expected:
        raise ValueError(f"{path.name} unexpected prompt {digest}")


def prepare(work, mode, installer_bytes):
    """Reconstruct this lab's layout using emulated USB transfers."""
    from test_compat import make

    steps = ["aPARADOX.8xp"] if mode == "tight" else []
    # Payload sizes reproduce this lab's archive layout only.
    # The smaller installer fits in the 27,132-byte initial tail.
    tail, sector, overhead = 27132, 1 << 16, 20
    archived = installer_bytes - 56
    small = archived < tail
    sizes = [60000] * (45 if small else 44)
    if mode == "tight":
        sizes.extend([5494] * 44)
    else:
        # Only the UI installer occupies its own sector here.
        # The 8xp container is 56 bytes larger than its Archive record.
        # Reserve 20 bytes for the PF record and leave one byte unused.
        remainder = (tail if small else sector) - archived - overhead - 1
        if not 0 < remainder < 60000:
            raise ValueError("Recheck the sector layout for this installer")
        final = 38
        head = tail - overhead - 1 - (final + overhead)
        sizes.extend([head - archived] if small else [head, remainder])
        sizes.extend([5494] * (44 if small else 43) + [4856, 618, final])
    for i, size in enumerate(sizes):
        name = f"PF{i:06}"
        file = name + ".8xv"
        (work / file).write_bytes(make(bytes(size), name=name.encode(), kind=21))
        steps.append("a" + file)
    return steps


def main(exe, state, work, installer, mode):
    work.mkdir(parents=True, exist_ok=True)
    (work / "PARADOX.8xp").write_bytes(installer.read_bytes())
    if mode.endswith("_seed"):
        mode = mode[:-5]
        setup = prepare(work, mode, installer.stat().st_size)
    else:
        setup = ["APARADOX.8xp"]
    if mode == "tight":
        steps = ("15 61 70 60 +1000 %free 15 16 66 :baseline "
                 "46 60 60 +500 60 +1200 @refused :unchanged APARADOX.8xp")
    elif mode == "toggle_full":
        steps = (f"15 61 70 60 +1000 %free 15 16 66 ?before :baseline "
                 f"{OPEN} h1 ?on {OPEN} h0 ?off :unchanged APARADOX.8xp")
    elif mode == "archive_full":
        steps = (f"15 61 70 60 +900 %free 15 16 66 ?before {FINISH} ^notice ?blocked "
                 f"66 +4400 ?home :baseline {OPEN} 70 60 66 +900 ?edited :unchanged")
    else:
        steps = (f"?before {APPVARS} %free {REMOVE_PADDING} {FINISH} @prompt ?pending "
                 "60 +1200 ^notice ?cancel 66 +4500 ?home "
                 f"{OPEN} 73 60 60 +4000 {FINISH} @again ?retry 70 60 +31000 ?saved "
                 f"{OPEN} 70 60 66 +900 ?edited APARADOX.8xp")
    result = run([exe, state, *setup, *steps.split()], cwd=work, check=True,
                 capture_output=True, text=True, timeout=600)
    if result.stderr:
        raise RuntimeError(result.stderr)
    free = int((work / "free").read_text())
    if mode == "tight":
        if not 0 <= free < 65536:  # A new App requires a whole sector.
            raise ValueError("Expected a low-space fixture")
        check_screen(work / "refused", "b1b9c5d1492cc362")
        print(f"PASS installer refused with {free} bytes free. All Flash bytes unchanged.")
        return
    if free:
        raise ValueError("Expected zero free bytes before removing test padding")
    if mode == "toggle_full":
        if [row.rstrip() for row in result.stdout.splitlines()] != [f"{name} home=1" for name in ("before", "on", "off")]:
            raise ValueError(result.stdout)
        print("PASS toggled both hooks with 0 bytes free. Flash unchanged, no guide records.")
        return
    panel(work / "notice", None)
    if mode == "archive_full":
        expected = dict(before=(1, []), blocked=(0, []), home=(1, []), edited=(1, []))
    else:
        pending = view({"B": ("R", MARKER)})
        saved = view({"B": ("A", MARKER)})
        expected = dict(before=(1, []), pending=(0, pending), cancel=(0, []), home=(1, []),
                        retry=(0, pending), saved=(1, saved), edited=(1, saved))
        for name in ("prompt", "again"):
            check_screen(work / name, "11736aa7364417fb")
    for row in result.stdout.splitlines():
        name, home, *files = row.split()
        flag, records = expected.pop(name)
        if home != f"home={flag}" or sorted(files) != records:
            raise ValueError(row)
        print(row.rstrip())
    if expected:
        raise ValueError(expected)
    print("PASS", mode, "zero-byte fixture and all guide marker checks")


if __name__ == "__main__":
    main(*(Path(x).resolve() for x in sys.argv[1:5]), sys.argv[5])
