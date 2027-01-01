"""Check packaged programs or remove unchanged examples from the old layout."""
from argparse import ArgumentParser
from hashlib import sha256
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / 'build'
EXAMPLES = ROOT / 'examples'


def main(clean):
    editions = ('Paradox', 'Paradox-UI')
    expected = {BUILD / edition / 'PARADOX.8xp' for edition in editions}
    if not clean:
        for name in editions:
            data = (BUILD / name / 'PARADOX.8xp').read_bytes()
            for marker in (b'YUZUCFGA', b'YUZUCFGB'):
                if (marker in data) != (name == 'Paradox-UI'):
                    raise ValueError(f'Check guide storage in {name}')
    for line in (EXAMPLES / 'SHA256SUMS').read_text().splitlines():
        digest, relative = line.split()
        current = ROOT / relative
        if current.parent != EXAMPLES or current.suffix != '.8xp':
            raise ValueError(relative)
        expected.add(current)
        if clean:
            old = BUILD / current.name
            if old.is_file() and not old.is_symlink() and not BUILD.is_symlink():
                if sha256(old.read_bytes()).hexdigest() == digest:
                    old.unlink()
                    print('Removed old generated example', old.name)
                else:
                    print('Kept modified file', old.name)
        elif sha256(current.read_bytes()).hexdigest() != digest:
            raise ValueError(f'Unexpected example content in {relative}')
    if not clean:
        actual = {p for p in ROOT.rglob('*') if p.suffix.lower() == '.8xp'}
        if len(expected) != 6 or expected != actual:
            raise ValueError(f'Check the distribution manifest and files: {actual ^ expected}')
        print('PASS two installers and four verified examples')


if __name__ == '__main__':
    parser = ArgumentParser()
    parser.add_argument('--clean-legacy', action='store_true')
    main(parser.parse_args().clean_legacy)
