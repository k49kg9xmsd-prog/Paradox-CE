"""Run isolated TI-BASIC error cases. Compare only visible text rows."""

import sys
import subprocess
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
from test_compat import make

HEADER = b"\xefz"
ASM = b"\xbbj_SRC\x11"
COMPILE = b"\xbbk_SRC+_DST\x11"
cases = {
    "missing": (None, ASM),
    "missing-comp": (None, COMPILE),
    "wrong": (b"1", ASM),
    "wrong-comp": (b"12", COMPILE),
    "short": (b"\xef", ASM),
    "short-comp": (b"\xef", COMPILE),
    "header": (HEADER, ASM),
    "header-comp": (HEADER, COMPILE),
    "odd": (HEADER + b"C", ASM),
    "odd-comp": (HEADER + b"C", COMPILE),
    "digit": (HEADER + b"G9", ASM),
    "digit-comp": (HEADER + b"G9", COMPILE),
    "dupe": (HEADER + b"C9", COMPILE),
    "same": (HEADER + b"C9", COMPILE.replace(b"DST", b"SRC")),
    "argument": (HEADER + b"C9", b"\xbbk_SRC"),
    "extra": (HEADER + b"C9", COMPILE + b"1"),
    "spaces": (HEADER + b"))", COMPILE),
    "implicit": (HEADER + b"G9", b"_SRC"),
}

# LCD baselines exclude the status bar. Check Goto with and without its cursor.
ERRORS = {
    "INVALID": "7175a809d5fe179d",
    "SYNTAX": "2491066296b9a470",
    "SYNTAX-quit": "3ccd8c5090add236",
    "DUPLICATE": "5e41542b7de30f6e",
    "ARGUMENT": "cc9df6dcfb355882",
    "MEMORY": "ff99dddcafd48e79",
}
EDITOR = {
    ASM: ("b78c442d053b67de", "b88db19002655c19"),
    COMPILE: ("6dc92e8c6382b832", "55a319a95d863194"),
    cases["implicit"][1]: ("75ae10153232cbc7", "e3dd2dff77bb4123"),
    cases["same"][1]: ("db30ee80ca6affd7", "c95531a9f98a356a"),
    cases["extra"][1]: ("480e2f733c473e47", "69e1bba597ac8b00"),
    cases["argument"][1]: ("3b25cb31d6810d46", "325e1cc81a485180"),
}


def lcd(path, end):
    data = path.read_bytes()
    if len(data) != 320 * 240 * 4:
        raise ValueError(path)
    return sha256(data[1280 * 32 : 1280 * end]).hexdigest()[:16]


def expected(tag, loc):
    if tag in (
        "missing",
        "missing-comp",
        "short",
        "short-comp",
        "wrong",
        "wrong-comp",
        "header",
    ):
        return "INVALID"
    if tag in ("same", "dupe"):
        return "DUPLICATE"
    if tag == "argument":
        return "ARGUMENT"
    if tag == "implicit" and loc == "a":
        return "SYNTAX-quit"
    if tag == "header-comp":
        return "COMPILED"
    if tag == "memory":
        return "MEMORY"
    return "SYNTAX"


def run(test):
    tag, loc = test
    body, call = cases[tag]
    tmp = out / (tag + "-" + loc)
    tmp.mkdir(parents=True)
    args = [exe, state]
    keep = []

    def send(name, data, where="r", kind=5):
        path = name + (".8xv" if kind == 21 else ".8xp")
        (tmp / path).write_bytes(make(data, name=name.encode(), kind=kind))
        args.append(where + path)
        keep.append(where.upper() + path)

    if body is not None:
        send("SRC", body, loc)
    if tag == "dupe":
        send("DST", b"123", loc)
    send("CALLER", b"\xe1?" + call + b"?\xde*FINISH*")
    if tag == "memory":
        for i in range(3):
            send("PAD" + str(i), bytes(48000), kind=21)
    status = expected(tag, loc)
    args += ["*CALLER", "+1200", "?result", "@result", *keep]
    if tag not in ("dupe", "header-comp"):
        args += ["-DST"]
    goto = status not in ("COMPILED", "SYNTAX-quit", "MEMORY")
    if status == "COMPILED":
        (tmp / "expected.8xp").write_bytes(make(b"\xef{", name=b"DST", kind=6))
        args += ["Rexpected.8xp"]
    elif goto:
        args += ["70", "60"]
        for i in range(7):
            args += ["+160", "@cursor" + str(i)]
        args += ["15", "16"]
    else:
        args += ["60"]
    args += ["+500", "66", "+500", "?exit", *keep]
    proc = subprocess.run(args, capture_output=True, text=True, cwd=tmp, timeout=90)
    if proc.returncode or proc.stderr or "exit home=1" not in proc.stdout:
        raise RuntimeError((tmp.name, proc.stdout, proc.stderr))
    if status == "COMPILED":
        if "result home=1" not in proc.stdout:
            raise ValueError(tmp)
    elif (
        lcd(tmp / "result", 110) != ERRORS[status] or "result home=0" not in proc.stdout
    ):
        raise ValueError((tmp.name, status, lcd(tmp / "result", 110)))
    if goto:
        # A frame captured during LCD refresh can contain a partly drawn cursor.
        # Require both complete phases and reject changes outside their pixels.
        frames = {
            lcd(f, 119): f.read_bytes()[32 * 1280 : 119 * 1280]
            for f in tmp.glob("cursor*")
        }
        if not set(EDITOR[call]).issubset(frames):
            raise ValueError((tmp.name, frames.keys()))
        dark, light = (frames.pop(key) for key in EDITOR[call])
        for frame in frames.values():
            if any(x != a and x != b for x, a, b in zip(frame, dark, light)):
                raise ValueError(f"Unexpected editor pixels in {tmp.name}")
    return f"{tmp.name:18} {status:12} Goto={'verified' if goto else 'n/a'} files=ok home=ok"


if __name__ == "__main__":
    exe, state, out = map(lambda s: Path(s).resolve(), sys.argv[1:4])
    tests = [(t, loc) for t in cases for loc in (("r", "a") if cases[t][0] else ("r",))]
    if "--native" in sys.argv[4:]:
        # Only compare safe, well-framed input on the unmodified old system.
        tests = [p for p in tests if p[0] not in ("header", "short", "short-comp")]
    else:
        # Compile-only input, never execute the output.
        cases["memory"] = (HEADER + b"00" * 14000 + b"C9", COMPILE)
        tests.append(("memory", "a"))
    with ThreadPoolExecutor(4) as pool:
        for result in pool.map(run, tests):
            print(result, flush=True)
