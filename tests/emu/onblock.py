"""Regression test on English TI-OS. Supply the two external fixtures separately."""
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
from pathlib import Path
from subprocess import run
import sys
from PIL import Image
from upgrade import make


def check(kind, storage, arg, when):
    repeat = kind == 'repeat'
    label = f'{kind}-{storage}-{arg}-{when}'
    out = folder/label
    out.mkdir(exist_ok=True)
    if repeat:
        caller, name = entry, b'YENTRY'
    else:
        name = b'ONTEST'
        lines = [b'\xe1', b'\xde*ON)TEST*']
        if arg != 'ctrl':
            lines.extend([arg.encode(), b'\xbbj_ONBLOCK\x11'])
        lines.extend([b'\xde*RUNNING*', b'\xd3I+1+320\x11',
                      b'\xad\x04K' if kind == 'keys' else b'I\x701\x04K',
                      b'\xd4', b'\xde*FINISHED*'])
        caller = out/'ONTEST.8xp'
        caller.write_bytes(make(b'?'.join(lines),name=name))
    # Use the normal PRGM menu for every caller. The command is verified
    # before ENTER. Its 100 ms pulse counts toward the original interval.
    sample_at = (when or 650) if repeat else 450
    args = [exe, state, storage[0].lower()+str(caller), storage[1].lower()+str(block),
            '>'+name.decode(), 'k60', '+'+str(sample_at - 100), '?running']
    if repeat or when:
        args.append('k20' if when else 'k31')
    delay = 400 if repeat else 6640-(100 if when else 0)
    args += ['+'+str(delay), '@result', '?end', storage[0]+str(caller), storage[1]+str(block)]
    proc = run(args, cwd=out, capture_output=True, text=True, timeout=150)
    if proc.returncode or proc.stderr or 'running home=0' not in proc.stdout:
        raise ValueError((label,proc.stderr,proc.stdout))
    img = Image.frombytes('RGB',(320,240),(out/'result').read_bytes(),'raw','BGRX')
    img.save(out/'screen.png')
    digest = sha256(img.crop((0,34,320,117)).tobytes()).hexdigest()[:16]
    # Archived callers have no Goto option on the BREAK screen.
    done = not when or (kind == 'loop' and arg == '0')
    if done:
        expected = 'ac61a506940035cd' if repeat else '1c7b110531c6b849'
    else:
        expected = '08d0a9d76b2ea26a' if storage[0] == 'A' else 'e7785b35468733d7'
    if digest != expected or ('end home=1' in proc.stdout) != done:
        raise ValueError((label, digest, proc.stdout))
    return label, 'FINISHED' if done else 'BREAK', digest, 'PASS'


if __name__ == '__main__':
    exe, state, folder, block, entry = (Path(x).resolve() for x in sys.argv[1:])
    for file, digest in ((block, '2867e7c3feb6d346849178cb2d330eb3809b53e39d28feeb3e5152ed5e28c828'),
                         (entry, '5a2f9dc570e521733619ce26bc94a369b158c08e2e2a87e33367f2b0f6bf04bc')):
        if sha256(file.read_bytes()).hexdigest() != digest:
            raise ValueError(f"Unexpected fixture {file.name}")
    folder.mkdir(exist_ok=True, parents=True)
    tasks = [(kind,'RR',arg,when) for kind in ('loop','keys')
             for arg in ('0','1','ctrl') for when in (450,0)]
    tasks += [('repeat',loc,'0',when) for loc in ('RR','AR','RA','AA') for when in (650,5350,0)]
    with ThreadPoolExecutor(2) as pool:
        for row in pool.map(lambda args: check(*args), tasks):
            print(*row, flush=True)
