"""Supplementary readback and removal checks on the disposable lab guest."""
import ctypes as c
import os
from installer import (ADL, BAD_LENGTH, END, LAUNCHER, address, dropped, expected,
                       flash, keys, launch, m, mask, pending, program, send, size,
                       start, state, wait_screen)


def programs():
    files = {}

    @c.CFUNCTYPE(None, c.c_void_p, c.c_void_p, c.c_void_p)
    def collect(entry, data, _):
        name = c.string_at(entry + 1, 8).rstrip(b'\0')
        if name in (b'A', b'PARADOX'):
            assert name not in files
            length = c.c_uint16.from_address(entry + 16).value
            files[name] = c.c_bool.from_address(entry + 11).value, c.string_at(data, length)

    assert m.yzVisit(collect, None)
    return files


def removal(archive, choice, sequence):
    assert m.boot(os.fsencode(state), True)
    send(program, archive)
    original = programs()
    assert set(original) == {b'A', b'PARADOX'} and original[b'PARADOX'][0] == archive
    if archive:
        launch()
    else:
        keys('46')
        wait_screen('31e5310b7b0f81c4')  # PRGM shows a different archive indicator.
        keys('60 60 +500')
        wait_screen(LAUNCHER)
        keys('60 +1600')
    wait_screen('c68a8a08813da36e')
    keys('60 ' + sequence)
    if choice != 'yes':
        wait_screen(LAUNCHER)
    if not m.yzHome():
        keys('16 +700')
    if choice == 'yes':
        del original[b'PARADOX']
    assert m.yzHome() and programs() == original and flash()[start:END] == expected
    print('PASS', 'Archive' if archive else 'RAM', choice, 'programs and App verified', flush=True)


def sweep(index, bit):
    assert m.boot(os.fsencode(state), True)
    send(program, True)
    before = flash()
    keep = 1 << bit
    address.value, mask.value, dropped.value = start + size + index, keep, 0
    launch()
    address.value, mask.value = 0, 255
    data = pending(index, keep)
    wait_screen(BAD_LENGTH)
    assert dropped.value == 1 and flash() == before[:start] + data + before[END:]
    print('PASS retained bit', index, bit, data[size:].hex(), 'stop warning, exact Flash', flush=True)


if __name__ == '__main__':
    for archived in (True, False):
        for action, seq in [('yes', '71 60'), ('no', '60'), ('clear', '66')]:
            removal(archived, action, seq)
    for byte in range(ADL):
        for bit in range(8):
            if not expected[size+byte] & (1 << bit):
                sweep(byte, bit)
