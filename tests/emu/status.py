"""Check the rendered LCD, next key and automatic exit in separate runs."""
from hashlib import sha256
import os
from PIL import ImageOps
from live import frame, keys, m, native_notice, out, read, records, state
from installer import PROGRAM_MENU
from upgrade import DISABLE


def boot():
    assert m.boot(os.fsencode(state), True)
    return records()


def forward():
    keys('46 +500')
    native_notice('next-prgm', PROGRAM_MENU)


def standard():
    for held in (30, 180):
        assert not boot()
        for enabled in (False, True):
            keys('36 70')
            m.keyEvent(60, 1)
            m.advance(held)
            m.keyEvent(60, 0)
            m.advance(300)
            assert not m.yzHome()
            assert bool(read(0xd000b6) & 2) == bool(read(0xd000b4) & 64) == enabled
            if enabled:
                native_notice('enabled', '22868458a1df023b')
            else:
                native_notice('disabled', 'e11a4ca36923f539')
            if held == 180 and enabled:
                forward()
            else:
                m.advance(950)
                assert m.yzHome() and not records()
        print('PASS both standard notices, ENTER held', held, 'ms')
    print('PASS automatic exit and PRGM during notice')


def activate():
    keys(DISABLE + ' 36 70')
    m.keyEvent(60, 1)
    peak = black = first = 0
    for elapsed in range(5, 4301, 5):
        m.advance(5)
        if elapsed == 30:
            m.keyEvent(60, 0)
        screen = frame()
        gray = screen.convert('L')
        black = black + 5 if gray.getextrema()[1] < 4 else 0
        peak = max(peak, black)
        if not first and elapsed > 1000:
            digest = sha256(screen.crop((0, 34, 320, 240)).tobytes()).hexdigest()[:16]
            if digest == 'eb236bbb849140fb':
                first = elapsed
                screen.save(out / 'restored.png')
                ink = ImageOps.invert(gray).point(lambda v: 255 if v > 128 else 0)
                for y in (35, 55, 175):
                    box = ink.crop((0, y, 320, y + 20)).getbbox()
                    # Odd ink widths center between two physical pixels.
                    assert box
                    width = box[2] - box[0]
                    assert abs(box[0] + box[2] - screen.width) == width % 2, box
                    print('PASS row', y, 'center', (box[0] + box[2])/2)
    print('First complete message at', first, 'ms, longest black interval', peak, 'ms (5 ms samples)')
    assert 1600 < first < 2500 and peak < 50 and m.yzHome()


if os.getenv('PARADOX_EDITION', 'Paradox-UI') == 'Paradox':
    standard()
else:
    initial = boot()
    activate()
    assert records() == initial
    keys(DISABLE + ' 36 70 60 +1780')
    forward()
    print('PASS UI return, guide marker preserved and PRGM during notice')
