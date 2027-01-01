"""Use only disposable CEmu snapshots matching the English lab fixture."""

import os
from pathlib import Path
from subprocess import run
from sys import argv, path

path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
from test_compat import make
from panel_checks import DEFAULT_ROWS, LIGHT_ROWS, LOWERCASE_ROWS, panel

# English CE fixture, exactly one Flash app, A and PARADOX in PRGM.
OPEN = "36 70 60 +900"
DISABLE = OPEN + " 73 60 60 +3200"
MEMORY = "15 61 70 60"
DELETE = "17 70 60 +900 16 66"
REMOVE_APP = MEMORY + " 73 73 73 60 " + DELETE
REMOVE_INSTALLER = MEMORY + " 70 70 70 70 70 70 60 70 " + DELETE
INSTALL = "46 60 60 +500 60 +800 60 66 +300 36 70 60 +2400 60 16 +600 36 70 60 +5500"
DOWN_TO_LIGHT = "70 70 70 70"


def play(state, folder, *parts):
    args = [runner, state]
    for part in parts:
        args.extend(part.split())
    proc = run(args, cwd=folder, text=True, capture_output=True, timeout=180)
    if proc.returncode or proc.stderr:
        raise RuntimeError(proc.stdout + proc.stderr)
    stages = {}
    for line in proc.stdout.splitlines():
        stage, home, *files = line.split()
        if home != "home=1":
            raise ValueError(line)
        stages[stage] = sorted(files)
    return stages


def record(slot, generation, flags, light):
    checksum = generation ^ flags ^ light ^ 0xA5
    body = b"YZCF" + bytes([2, generation, flags, light, checksum])
    return "YUZUCFG" + slot + ":A:" + (len(body).to_bytes(2, "little") + body).hex()


def upgrade(state, folder):
    toggle = os.getenv("PARADOX_EDITION") == "Paradox"
    reopen = ("h1 ?activated", OPEN, "h0 ?disabled", OPEN, "h1 ?reopened APARADOX.8xp") if toggle else (
        "h1 ?activated",
        OPEN,
        "@imported ^imported.idx 66 +600 ?unchanged",
        OPEN,
        "70 60 66 +600 ?changed",
        OPEN,
        "@reopened ^reopened.idx 66 +600 ?reopened APARADOX.8xp",
    )
    stages = play(
        state,
        folder,
        "?initial",
        OPEN,
        "70 60 70 70 70 71 66 +800 ?saved",
        DISABLE,
        REMOVE_APP,
        REMOVE_INSTALLER,
        "-PARADOX ?removed",
        "aPARADOX.8xp",
        INSTALL,
        *reopen,
    )
    first = record("B", 1, 28, 106)
    second = record("A", 2, 30, 105)
    marker = ["YUZUCFGB:A:0800595a434601011cb8"]
    for key, files in stages.items():
        expected = [first] if key == "initial" else [second, first]
        if stages["initial"] == marker:
            expected = marker
        if files != expected:
            raise RuntimeError((key, files))
    if toggle:
        if set(stages) != {"initial", "saved", "removed", "activated", "disabled", "reopened"}:
            raise RuntimeError(stages)
        print("PASS switched to Paradox, on/off/on, all old records preserved")
        return
    if len(stages) != 7:
        raise RuntimeError(stages)
    panel(folder / "imported.idx", DEFAULT_ROWS[105], 105)
    panel(folder / "reopened.idx", LOWERCASE_ROWS[105], 105)
    kind = "guide marker" if stages["initial"] == marker else "both legacy records"
    print(f"PASS upgrade, {kind} intact after editing and reopening")


def from_base(state, folder):
    if os.getenv('PARADOX_EDITION') == 'Paradox':
        stages = play(state, folder, 'h1', OPEN, 'h0 ?off', REMOVE_APP, REMOVE_INSTALLER,
                      '-PARADOX ?removed aPARADOX.8xp', INSTALL, 'h1 ?on',
                      OPEN, 'h0 ?again APARADOX.8xp')
        if stages != dict(off=[], removed=[], on=[], again=[]):
            raise RuntimeError(stages)
        print('PASS replaced standard edition, no marker created')
        return
    setup, _ = INSTALL.rsplit(" 36 70 60", 1)
    stages = play(state, folder, "h1", OPEN, "h0 ?off", REMOVE_APP, REMOVE_INSTALLER,
                  "-PARADOX ?removed aPARADOX.8xp", setup, OPEN,
                  "60 +450 60 +4200 60 +600 60 +4600 h1 ?active",
                  OPEN, "^initial 66 +900 ?end APARADOX.8xp")
    marker = ["YUZUCFGB:A:0800595a434601011cb8"]
    if stages != dict(off=[], removed=[], active=marker, end=marker):
        raise RuntimeError(stages)
    panel(folder / "initial", DEFAULT_ROWS[106], 106)
    print("PASS switched to Paradox-UI, completed guide and opened panel")


def conflict(state, folder):
    # Version 1 has no brightness field. A foreign B must remain intact.
    legacy = b"YZCF" + bytes([1, 2, 28, 2 ^ 28 ^ 0xA5])
    for slot, body in [("A", legacy), ("B", b"1234")]:
        (folder / (slot + ".8xv")).write_bytes(
            make(body, name=b"YUZUCFG" + slot.encode(), kind=21)
        )
    stages = play(
        state,
        folder,
        "aA.8xv aB.8xv aPARADOX.8xp",
        INSTALL,
        "?before",
        OPEN,
        DOWN_TO_LIGHT,
        "^initial 71 ^adjusted 66 +900", OPEN, "^again 66 +800 ?end AA.8xv AB.8xv",
    )
    if stages["before"] != stages["end"]:
        raise RuntimeError(stages)
    panel(folder / "initial", LIGHT_ROWS[106], 106)
    panel(folder / "adjusted", LIGHT_ROWS[105], 105)
    panel(folder / "again", DEFAULT_ROWS[105], 105)
    print("PASS legacy completion and unrelated B preserved")


if __name__ == "__main__":
    runner, installer, state, folder = map(lambda p: Path(p).resolve(), argv[1:5])
    folder.mkdir(parents=True)
    (folder / "PARADOX.8xp").write_bytes(installer.read_bytes())
    {"from_base": from_base, "upgrade": upgrade, "conflict": conflict}[argv[5]](state, folder)
