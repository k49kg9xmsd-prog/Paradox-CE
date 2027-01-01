"""Check the guide marker, both legacy formats and unrelated AppVars."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import subprocess
import sys

from panel_checks import DEFAULT_ROWS, LOWERCASE_ROWS, panel
from upgrade import OPEN, make

GUIDE = OPEN + ' +900 60 +450 60 +4200 60 +600 60 +4600'
ACTIVATE = '36 70 60 +5500'
MARKER = bytes.fromhex('595a434601011cb8')


def view(slots):
    return sorted(f'YUZUCFG{k}:{storage}:' + (len(data).to_bytes(2, 'little') + data).hex()
                  for k, (storage, data) in slots.items())


def matrix():
    # The flag and brightness are deliberately different from the live OS.
    v1 = b'YZCF' + bytes([1, 2, 30, 2 ^ 30 ^ 0xa5])
    v2 = b'YZCF' + bytes([2, 7, 18, 248, 7 ^ 18 ^ 248 ^ 0xa5])
    unseen = b'YZCF' + bytes([2, 9, 12, 4, 9 ^ 12 ^ 4 ^ 0xa5])
    yield 'new', {}, 'B'
    yield 'marker', {'B': ('A', MARKER)}, None
    for a, b in ('AB', 'BA'):
        for name, data in (('v1', v1), ('v2', v2)):
            yield name + a, {a: ('A', data)}, None
            yield 'ram-' + name + a, {a: ('R', data)}, b
        for name, data in (('other', b'1234'), ('checksum', v2[:-1]+b'!'),
                           ('unknown', v2[:4]+b'\x03'+v2[5:]), ('unseen', unseen)):
            yield name + a, {a: ('A', data)}, b
        yield 'mix-' + a, {a: ('A', v2), b: ('A', unseen)}, None
        yield 'occupied-' + a, {a: ('A', b'1234'), b: ('R', v1)}, 'blocked'


def run(case):
    name, files, target = case
    tmp = output / name
    tmp.mkdir(parents=True, exist_ok=True)
    cmd, keep = [exe, state], []
    for key, (storage, data) in files.items():
        path = key + '.8xv'
        (tmp/path).write_bytes(make(data, name=b'YUZUCFG'+key.encode(), kind=21))
        cmd.append(storage.lower()+path)
        keep.append(storage+path)
    expected = files.copy()
    cmd.append('?before')
    cmd.extend((GUIDE if target else ACTIVATE).split())
    if target == 'blocked':
        cmd.extend('^notice 66 +4400'.split())
    elif target:
        expected[target] = ('A', MARKER)
    cmd.extend(f'?active {OPEN} ^first 70 60 66 +900 {OPEN} ^again 66 +900 ?after'.split())
    proc = subprocess.run(cmd + keep, cwd=tmp, capture_output=True, text=True, timeout=200)
    if proc.returncode or proc.stderr:
        raise RuntimeError((name, proc.stdout, proc.stderr))
    stages = {}
    for row in proc.stdout.splitlines():
        tag, home, *items = row.split()
        if home != 'home=1':
            raise RuntimeError((name, row))
        stages[tag] = sorted(items)
    if stages != dict(before=view(files), active=view(expected), after=view(expected)):
        raise ValueError((name, stages))
    if target == 'blocked':
        panel(tmp/'notice', None)
    panel(tmp/'first', DEFAULT_ROWS[106], 106)
    panel(tmp/'again', LOWERCASE_ROWS[106], 106)
    return name + ' PASS ' + ' '.join(stages['after'])


if __name__ == '__main__':
    exe, state, output = map(lambda x: Path(x).resolve(), sys.argv[1:])
    with ThreadPoolExecutor(2) as pool:
        for result in pool.map(run, matrix()):
            print(result, flush=True)
