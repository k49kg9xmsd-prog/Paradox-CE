"""Check state changes on the standard build in disposable CE guests."""
import ctypes as c
import os
import sys
from live import (APD, BACKLIGHT, LCD, OPEN, frame, keys, lower, m, out,
                  read, records, root, send, send_probe, state)

sys.path.insert(0, str(root / "tools"))
from test_compat import make

m.test_flash.restype = c.c_void_p


def flash():
    return c.string_at(m.test_flash(), 4 << 20)


def check(active):
    assert m.yzHome() == 1
    assert bool(read(0xd000b6) & 2) == active
    assert bool(read(0xd000b4) & 64) == active
    return (lower(), read(APD) & 4, read(BACKLIGHT), read(LCD), records())


for edited in (False, True):
    assert m.boot(os.fsencode(state), True) and not records()
    if edited:
        send_probe('set', False)
        keys('46 70 60 60 +800')
        assert lower()
        for slot in (b'A', b'B'):
            path = out / (slot.decode() + '.8xv')
            path.write_bytes(make(b'foreign', name=b'YUZUCFG' + slot, kind=21))
            send(path, slot == b'B')
        assert len(records()) == 2
        keys('15 73 +500')
        assert read(BACKLIGHT) != 0x95
    initial = check(True)
    before = flash()
    for i in range(12):
        keys(OPEN)
        assert check(bool(i % 2)) == initial
        assert flash() == before
        if i < 2 and not edited:
            frame().save(out / ('on.png' if i else 'off.png'))
    print('PASS 12 toggles, Flash and live settings unchanged', initial)
