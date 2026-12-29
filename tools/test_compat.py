"""Synthetic containers only. No TI binary runs during tests."""

import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from inspect8xp import classify, parse, reports


def w(value):
    return value.to_bytes(2, "little")


def wrap(entry):
    return b"**TI83F*\x1a\x0a\0" + bytes(42) + w(len(entry)) + entry + w(sum(entry) % 65536)


def make(body, *, name=b"TEST", n=13, kind=5):
    size = w(len(body) + 2)
    flags = b"" if n == 11 else b"\x00\x80"
    return wrap(
        w(n) + size + bytes([kind]) + name.ljust(8, b"\0") + flags + size + w(len(body)) + body
    )


class Containers(unittest.TestCase):
    def test_lengths_including_short_basic(self):
        for n in (11, 13):
            for kind in (5, 6):
                for body in (b"", b"\xce", b"\xef", b"\xef\x7b", b"\xff" * (65535 - n - 6)):
                    p = parse(make(body, n=n, kind=kind))
                    self.assertEqual((p.body, p.protected), (body, kind == 6))

    def test_recomputed_checksum_is_insufficient(self):
        for n in (11, 13):
            entry = make(b"ABC", n=n)[55:-2]
            for offset in (0, 2, 4, n + 2, n + 4):
                changed = bytearray(entry)
                changed[offset] ^= 0x40
                with self.assertRaises(ValueError):
                    parse(wrap(changed))
            for bad in (entry + entry, entry[:-1], entry[: n + 5], b""):
                with self.assertRaises(ValueError):
                    parse(wrap(bad))

    def test_malformed_name_does_not_resolve_to_normal_name(self):
        self.assertNotEqual(parse(make(b"", name=b"AB\0C")).name, "AB")
        self.assertEqual(parse(make(b"", name=b"[1")).name, "θ1")


class Identification(unittest.TestCase):
    def test_all_six_markers(self):
        for hex_prefix, kind in [
            ("bb6c", "mono-hex"),
            ("bb6d", "mono-asm"),
            ("ef68", "cse-hex"),
            ("ef69", "cse-asm"),
            ("ef7a", "ce-hex"),
            ("ef7b", "ce-asm"),
        ]:
            marker = bytes.fromhex(hex_prefix)
            self.assertEqual(classify(marker + b"0").kind, kind)
            self.assertEqual(classify(marker).kind, kind + "-empty")
            self.assertEqual(classify(b"X" + marker).kind, "unknown")

    def test_single_statement_only(self):
        self.assertEqual(classify(b"\xbb\x6a\x5f[1\x11\x3f").target, "θ1")
        self.assertEqual(classify(b"\xbb\x6a\x5fABCDEFGH").kind, "asm-call")
        self.assertEqual(classify(b"\x5fRUN\x3f").kind, "prgm-call")
        for bad in (
            b"\x5f1AAA",
            b"\x5fABCDEFGHI",
            b"\x5fRUN\x11",
            b"\x2a\x5fRUN\x2a",
            b"\x5fRUN\x3f\x5fNEXT",
            b"\xbb\x6a\x5f",
            b"\xbb\x6a\x5fA\x11\x11",
        ):
            self.assertEqual(classify(bad).kind, "unknown")

    def test_doors_cse_bounds(self):
        prefix = b"\xde\x2aX\x2a\x3f\xef\x12\x3f\xd5\x3f\xef\x68\x3f"
        fields = w(10) + b"\x03DoorsCSE\x08\x01" + w(0) + b"\xff"
        header = w(len(fields) + 2) + fields
        self.assertIn("8.1", classify(prefix + header + b"X").summary)
        for bad in (
            header,
            w(65535) + fields + b"X",
            header[:-1] + b"\x00X",
            header.replace(w(10), w(255)) + b"X",
            header.replace(b"CSE", b"XXX") + b"X",
        ):
            self.assertEqual(classify(prefix + bad).kind, "unknown")

    def test_libload_jump_records(self):
        head = b"\xef\x7b\xc0LibLoad\0\x1f"
        graphx = b"\xc0GRAPHX\0\x0b\xc3\x03\x00\x00"
        optional = b"\xc1KEYPADC\0\x02\xc3\x00\x00\x00"
        result = classify(head + graphx + optional)
        self.assertEqual(
            [(x.name, x.minimum, x.required) for x in result.libraries],
            [("LibLoad", 31, True), ("GRAPHX", 11, True), ("KEYPADC", 2, False)],
        )
        for invalid in (
            head,
            graphx,
            head + graphx[:-1],
            head + graphx[:-3] + b"\x01\0\0",
            b"\xef\x7bNeed LibLoad GRAPHX",
            b"\xef\x69" + head + graphx,
        ):
            self.assertFalse(classify(invalid).libraries)


class Batch(unittest.TestCase):
    def setUp(self):
        d = tempfile.TemporaryDirectory()
        self.addCleanup(d.cleanup)
        self.root = Path(d.name)
        self.launcher = self.root / "A.8xp"
        self.target = self.root / "B.8xp"
        self.launcher.write_bytes(make(b"\xbb\x6a\x5fGAME", name=b"START"))
        self.target.write_bytes(make(b"\xef\x7b\x00", name=b"GAME"))

    def test_resolve_by_internal_name(self):
        self.assertIn("Missing target", reports([self.launcher])[0]["resolution"])
        self.assertIn(
            "matches the entry format", reports([self.launcher, self.target])[0]["resolution"]
        )
        self.assertIn(
            "Multiple targets",
            reports([self.launcher, self.target, self.target])[0]["resolution"],
        )
        self.launcher.write_bytes(make(b"\x5fSTART", name=b"START"))
        self.assertIn("itself", reports([self.launcher])[0]["resolution"])

    def test_cli_json_read_only_and_errors(self):
        original = self.target.read_bytes()
        bad = self.root / "bad.8xp"
        bad.write_bytes(original[:-1])
        command = [
            sys.executable,
            str(Path(__file__).with_name("inspect8xp.py")),
            "--json",
            str(self.launcher),
            str(self.target),
        ]
        for extra in ([], [str(bad)], [str(self.root / "missing.8xp")]):
            result = subprocess.run(command + extra, capture_output=True)
            self.assertEqual(result.returncode, int(bool(extra)))
            rows = json.loads(result.stdout)
            self.assertEqual(rows[1]["kind"], "ce-asm")
            if extra:
                self.assertIn("error", rows[2])
        self.assertEqual(original, self.target.read_bytes())


if __name__ == "__main__":
    unittest.main()
