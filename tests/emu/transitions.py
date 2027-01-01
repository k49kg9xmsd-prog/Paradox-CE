"""Compare LCD handoffs on a disposable active UI guest with the guide completed."""
import os
from live import OPEN, frame, keys, m, out, read, state


def sample(tag, duration, enabled):
    m.keyEvent(60, 1)
    peak = black = first_native = home = last_indexed = 0
    for t in range(5, duration + 1, 5):
        m.advance(5)
        if t == 30:
            m.keyEvent(60, 0)
        image = frame()
        if read(0xe30018) == 0x27:
            last_indexed = t
        elif last_indexed and not first_native:
            first_native = t
        dark = image.convert('L').getextrema()[1] < 4
        black = black + 5 if dark else 0
        peak = max(peak, black)
        if first_native and not home and m.yzHome():
            home = t
    print(tag, 'ms: longest black', peak, 'first native mode after animation', first_native,
          'first Home flag after switch', home, flush=True)
    assert first_native and home
    assert bool(read(0xd000b6) & 2) == bool(read(0xd000b4) & 64) == enabled


assert m.boot(os.fsencode(state), True)
keys(OPEN + ' 73 60')
sample('disable', 3300, False)
keys('36 70')
sample('enable', 5000, True)
