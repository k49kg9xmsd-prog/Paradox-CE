"""Measure complete notices on the standard edition. Use the active home guest."""
from hashlib import sha256
import os
from live import frame, keys, m, read, state

STEP = 5
SCREENS = ('e11a4ca36923f539', '22868458a1df023b')

for hold in (30, 100, 180, 400):
    assert m.boot(os.fsencode(state), True)
    for enabled in (False, True):
        keys('36 70')
        m.keyEvent(60, 1)
        samples = []
        for t in range(STEP, 1551, STEP):
            m.advance(STEP)
            if t == hold:
                m.keyEvent(60, 0)
            pixels = frame().crop((0, 34, 320, 117)).tobytes()
            if sha256(pixels).hexdigest()[:16] == SCREENS[enabled]:
                samples.append(t)
        assert m.yzHome() and bool(read(0xd000b6) & 2) == bool(read(0xd000b4) & 64) == enabled
        assert samples and samples == list(range(samples[0], samples[-1]+STEP, STEP))
        print('standard enabled', enabled, 'ENTER hold ms', hold,
              'first/last complete sample, 5ms intervals', samples[0], samples[-1], flush=True)
        assert 650 <= samples[-1] - samples[0] <= 950
