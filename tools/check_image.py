"""Validate the embedded CE app and its relocation records before transfer."""

from pathlib import Path
import sys

from inspect8xp import parse

# CE app header offsets, relative to the eZ8 signature.
CODE, DATA, DATA_SIZE, ENTRY, RELOCATIONS = 18, 21, 24, 27, 42
ADL = 3


def require(ok, message):
    if not ok:
        raise ValueError(message)


def read24(buf, offset):
    field = buf[offset:offset + ADL]
    require(len(field) == ADL, "truncated 24-bit field")
    return int.from_bytes(field, "little")


def check_image(body):
    size = read24(body, len(body) - ADL)
    require(0 < size < len(body) - ADL, "invalid image length")
    image = body[-size-ADL:-ADL]
    require(image.startswith(b"\x81\x0f\0"), "missing Flash header")
    # The big-endian object length excludes the six-byte header and signature.
    end = 6 + int.from_bytes(image[3:6], "big")
    require(image[end:end+4] == b"\x02\x3e\x01\x00" and end + 260 == size,
            "invalid signature envelope")
    header = image[256:end]
    require(header.startswith(b"eZ8Paradox\0"), "wrong CE app name")
    code = read24(header, CODE)
    data = read24(header, DATA)
    require(RELOCATIONS <= code < data and data + read24(header, DATA_SIZE) == len(header),
            "invalid app segment sizes")
    require(code <= read24(header, ENTRY) < data, "entry point outside code")
    require((code - RELOCATIONS) % (2 * ADL) == 0, "partial relocation record")
    next_site = code
    for pos in range(RELOCATIONS, code, 2 * ADL):
        site = code + read24(header, pos)
        target = code + read24(header, pos + ADL)
        require(site + ADL <= data and target < data, "relocation outside code")
        require(site >= next_site, "unordered or overlapping relocations")
        require(header[site:site+ADL] == b"\xff" * ADL, "nonblank relocation site")
        next_site = site + ADL
    return size, (code - RELOCATIONS) // (2 * ADL)


if __name__ == "__main__":
    program = parse(Path(sys.argv[1]).read_bytes())
    require(program.protected and program.name == "PARADOX" and
            program.body.startswith(b"\xef\x7b"), "unexpected installer entry")
    length, count = check_image(program.body)
    print(f"PASS embedded app {length} bytes, {count} ordered, disjoint relocation records")
