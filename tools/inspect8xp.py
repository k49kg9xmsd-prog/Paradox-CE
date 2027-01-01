"""Read-only, single-program TI-83 Plus family diagnostics for Paradox."""

import argparse
from collections import defaultdict
from dataclasses import asdict, dataclass
import json
from pathlib import Path
import re
import sys

# The second byte of the marker matters, as does its position at offset 0.
# See include/ti84pceg.inc and the comparisons in src/program.asm.
MARKERS = {
    b"\xbb\x6c": ("mono-hex", "Monochrome 83+/84+ hex ASM"),
    b"\xbb\x6d": ("mono-asm", "Monochrome 83+/84+ compiled ASM"),
    b"\xef\x68": ("cse-hex", "84+ CSE hex ASM"),
    b"\xef\x69": ("cse-asm", "84+ CSE compiled ASM"),
    b"\xef\x7a": ("ce-hex", "CE hex ASM marker"),
    b"\xef\x7b": ("ce-asm", "CE compiled ASM marker"),
}
# A single tokenized statement, allowing the implicit closing parenthesis.
# TI's theta is 5B. Never search arbitrary binary or string data for calls.
CALL = re.compile(
    rb"(?:(\xbb\x6a)\x5f([A-Z\x5b][A-Z0-9\x5b]{0,7})\x11?"
    rb"|\x5f([A-Z\x5b][A-Z0-9\x5b]{0,7}))\x3f*"
)


@dataclass(frozen=True)
class Program:
    name: str
    protected: bool
    body: bytes


def word(data, offset):
    return int.from_bytes(data[offset : offset + 2], "little")


def display_name(raw):
    return raw.decode("ascii", errors="backslashreplace").replace("[", "θ")


def parse(data):
    if len(data) < 57 or data[:8] != b"**TI83F*":
        raise ValueError("Invalid TI file header")
    if word(data, 53) + 57 != len(data):
        raise ValueError("File length mismatch")
    if sum(data[55:-2]) % 65536 != word(data, len(data) - 2):
        raise ValueError("Checksum mismatch")
    entry = data[55:-2]
    n = word(entry, 0)
    # n bytes of metadata, two length words, metadata size and body size.
    # The body itself may be shorter than an ASM marker.
    if n not in (11, 13) or len(entry) < n + 6 or entry[4] not in (5, 6):
        raise ValueError("Expected a single program")
    size = word(entry, 2)
    if (
        len(entry) != n + 4 + size
        or size != word(entry, n + 2)
        or size != word(entry, n + 4) + 2
    ):
        raise ValueError("Incorrect program length or multiple entries")
    name = entry[5:13].rstrip(b"\0")
    if not re.fullmatch(rb"[A-Z\x5b][A-Z0-9\x5b]{0,7}", name):
        # Unusual names exist. Render safely without aliasing a valid prgm name.
        label = "0x" + name.hex().upper()
    else:
        label = display_name(name)
    return Program(label, entry[4] == 6, entry[n + 6 :])


def doors_cse(body):
    """Recognize a Doors CSE BASIC stub plus a bounded modular ASM header."""
    stub_end = b"\xef\x12\x3f\xd5\x3f\xef\x68\x3f"
    pos = body.find(stub_end)
    if pos < 0 or not body.startswith(b"\xde\x2a"):
        return None
    start = pos + len(stub_end)
    end = start + word(body, start)
    if end >= len(body):
        return None
    cursor = start + 2
    version = None
    while cursor + 3 <= end:
        size, field = word(body, cursor), body[cursor + 2]
        cursor += 3
        if cursor + size > end:
            return None
        if field == 255:
            return version if not size and cursor == end else None
        if field == 3 and size == 10 and body[cursor : cursor + 8] == b"DoorsCSE":
            version = f"{body[cursor + 8]}.{body[cursor + 9]}"
        cursor += size
    return None


# Conservative subset of the classic, uncompressed LibLoad import table.
# Do not infer library versions from readable strings in compressed programs.
LIBLOAD = re.compile(rb"\xc0LibLoad\x00(.)", re.DOTALL)
IMPORT = re.compile(rb"([\xc0\xc1])([A-Za-z][A-Za-z0-9_]{0,7})\x00(.)", re.DOTALL)


@dataclass(frozen=True)
class Library:
    name: str
    minimum: int
    required: bool


def library_hints(body):
    for header in LIBLOAD.finditer(body):
        cursor = header.end()
        libs = [Library("LibLoad", header[1][0], True)]
        while record := IMPORT.match(body, cursor):
            if record[2] == b"LibLoad":
                break
            cursor = record.end()
            # Require a JP vector offset (3 bytes per exported address).
            while (
                body[cursor : cursor + 1] == b"\xc3"
                and cursor + 4 <= len(body)
                and int.from_bytes(body[cursor + 1 : cursor + 4], "little") % 3 == 0
            ):
                cursor += 4
            if cursor == record.end():
                break
            libs.append(Library(record[2].decode("ascii"), record[3][0], record[1] == b"\xc0"))
        if len(libs) > 1:
            return tuple(libs)
    return ()


@dataclass(frozen=True)
class Finding:
    kind: str
    summary: str
    target: str = ""
    libraries: tuple = ()


def classify(body):
    if not body:
        return Finding("empty", "Empty program")
    if body[:2] in MARKERS:
        kind, label = MARKERS[body[:2]]
        if len(body) == 2:
            return Finding(kind + "-empty", label + " only, with no program body")
        if kind == "ce-asm":
            return Finding(
                kind,
                label + " matches the entry format. Execution unverified.",
                libraries=library_hints(body),
            )
        if kind == "ce-hex":
            return Finding(kind, label + " detected. Hex contents unverified.")
        return Finding(kind, label + " (non-native CE format)")
    version = doors_cse(body)
    if version:
        return Finding(
            "doors-cse", f"Doors CSE ≥ {version} hybrid program (non-native CE format)"
        )
    call = CALL.fullmatch(body)
    if call:
        target = display_name(call[2] or call[3])
        if call[1]:
            return Finding("asm-call", f"Single-line Asm(prgm{target}) call", target)
        return Finding("prgm-call", f"Single-line prgm{target} call", target)
    return Finding("unknown", "Unrecognized ASM entry. Possibly TI-BASIC or another format.")


def inspect(data):
    """Return a format summary for one program."""
    return classify(parse(data).body).summary


def reports(paths):
    index = defaultdict(list)
    rows = []
    for path in paths:
        row = {"file": str(path)}
        rows.append(row)
        try:
            with path.open("rb") as stream:
                # One byte beyond the largest possible TI data section + envelope.
                program = parse(stream.read(65536 + 57))
        except (ValueError, OSError) as err:
            row["error"] = str(err)
            continue
        finding = classify(program.body)
        row.update(
            name=program.name,
            protected=program.protected,
            body_bytes=len(program.body),
            **asdict(finding),
        )
        index[program.name].append(row)
    for row in rows:
        if row.get("target"):
            targets = index[row["target"]]
            if not targets:
                row["resolution"] = "Missing target in the supplied files"
            elif len(targets) > 1:
                row["resolution"] = "Multiple targets with the same name"
            elif targets[0] is row:
                row["resolution"] = "Calls itself"
            else:
                row["resolution"] = "Target is " + targets[0]["summary"]
    return rows


def main():
    parser = argparse.ArgumentParser(
        description="Inspect TI program files without executing them"
    )
    parser.add_argument("--json", action="store_true", help="Print JSON")
    parser.add_argument("files", nargs="+", type=Path)
    args = parser.parse_args()
    rows = reports(args.files)
    if args.json:
        print(json.dumps(rows, indent=2))
    else:
        for row in rows:
            if "error" in row:
                print(row["file"], row["error"], file=sys.stderr)
                continue
            print(row["file"], row["name"], row["summary"], row.get("resolution", ""))
            if row["libraries"]:
                print(
                    "  Estimated minimum versions",
                    ", ".join(
                        f"{lib['name']} ≥ {lib['minimum']}"
                        + ("" if lib["required"] else " (optional)")
                        for lib in row["libraries"]
                    ),
                )
    return int(any("error" in row for row in rows))


if __name__ == "__main__":
    sys.exit(main())
