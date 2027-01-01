"""Observe TI-OS deleting its only Flash app, without a prior disable."""
import ctypes as c
import os
from installer import expected, start, END
from live import APD, OPEN, direct_ptr, frame, keys, lower, m, out, read, records, state
from upgrade import MEMORY

CATALOG2 = 0xD0260B
CONFIRM = MEMORY + ' 73 73 73 60 17 70'


def owned():
    return (bool(read(0xd000b6) & 2), bool(read(0xd000b4) & 64),
            direct_ptr(), m.mem_peek_long(CATALOG2) & 0xffffff)


def live_settings():
    return lower(), bool(read(APD) & 4)


def check(edited):
    assert m.boot(os.fsencode(state), True)
    if edited:
        keys(OPEN + ' 70 72 70 71 70 71 66 +900')
    settings, files = live_settings(), records()
    assert settings == (edited, not edited)
    image = m.test_flash() + start

    def app():
        return c.string_at(image, END - start)

    keys(CONFIRM)
    parser, catalog, p, q = owned()
    assert parser and catalog and start <= p < END and start <= q < END
    assert app() == expected
    # Sample in guest time. No simulated Flash faults in this probe.
    detached = changed = None
    m.emu_set_run_rate(100000)
    m.keyEvent(60, 1)
    for tick in range(1, 65001):
        m.advance(1)
        if tick == 3000:
            m.keyEvent(60, 0)
        if detached is None and not any(owned()):
            detached = tick
        if changed is None and app() != expected:
            changed = tick
        if changed and tick >= 3000:
            break
    m.emu_set_run_rate(1000)
    assert detached and changed and detached < changed, (detached, changed)
    keys('+1350 16 66 +650')
    assert m.yzHome() and not any(owned()) and app() == b'\xff' * len(expected)
    assert records() == files and live_settings() == settings
    keys('36 +500')
    frame().save(out / ('removed-edited.png' if edited else 'removed.png'))
    print('PASS direct removal, hooks cleared at', detached*10, 'us, first image change at',
          changed*10, 'us, erased, records preserved, lowercase/APD', settings)


check(False)
if os.getenv('PARADOX_EDITION', 'Paradox-UI') == 'Paradox-UI':
    check(True)
