"""Run the four shipped examples together in an active English CE guest."""
from hashlib import sha256
from pathlib import Path
from subprocess import run
from sys import argv

folder = Path(__file__).resolve().parents[2] / 'examples'
files = [str(folder / (name + '.8xp')) for name in ('ORBIT', 'RUNORBIT', 'PXHEX', 'PXCMP')]
steps = ('*ORBIT +4200 @curve 60 +1100 ?direct '
         '*RUNORBIT +1300 60 +4200 @caller 60 +1100 @back ?back '
         '*PXCMP +1500 ?compile *PXSHOW +1200 @show 60 +900 ?end')
screens = dict(curve='c23dac55f0db1c52', caller='c23dac55f0db1c52',
               back='f528a367f58c17d3', show='f489f577e9dd49f5')


def main(runner, state, work):
    work.mkdir(parents=True, exist_ok=True)
    result = run([runner, state, *('a'+f for f in files), *steps.split(),
                  *('A'+f for f in files)], check=True, cwd=work, text=True,
                 capture_output=True, timeout=180)
    rows = result.stdout.splitlines()
    if result.stderr or [row.split()[:2] for row in rows] != [[stage, 'home=1'] for stage in ('direct','back','compile','end')]:
        raise ValueError(rows)
    for name, digest in screens.items():
        pixels = (work / name).read_bytes()
        if len(pixels) != 320*240*4 or sha256(pixels[32*320*4:]).hexdigest()[:16] != digest:
            raise ValueError(f'Unexpected {name} display')
        print('PASS', name, digest)
    print('PASS four returns to home, all example files intact in Archive')


if __name__ == '__main__':
    main(*(Path(arg).resolve() for arg in argv[1:]))
