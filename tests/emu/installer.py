"""Serial Flash fault tests for a disposable CE Python guest without Flash apps."""
import ctypes as c
import os
import sys

from hashlib import sha256
from live import frame, keys, m, native_notice as capture_notice, root, send, state
sys.path.insert(0, str(root / "tools"))
from check_image import ADL, CODE, RELOCATIONS, check_image, read24
from inspect8xp import parse

END = 0x3b0000  # App area boundary from include/app.inc, empty fixture only.
FLASH = 4 << 20
m.test_flash.restype = c.c_void_p
address = c.c_uint.in_dll(m, 'test_address')
dropped = c.c_uint.in_dll(m, 'test_dropped')
mask = c.c_ubyte.in_dll(m, 'test_mask')
DUPLICATE = '46f4d7b3d961a4c5'
INVALID_LIST = '760a59fa3cdf46a8'
NO_ROOM = '871b20712b11c58b'
BAD_LENGTH = '435a99f75af1f2a9'
LISTED = 'ea0c521dbc70b619'
PROGRAM_MENU = '6988218ac0dd3281'
LAUNCHER = '7cc386613642b228'
program = root / 'build' / os.getenv('PARADOX_EDITION', 'Paradox-UI') / 'PARADOX.8xp'
body = parse(program.read_bytes()).body
size, count = check_image(body)
start = END - ADL - size
expected = bytearray(body[-size-ADL:])
header = 256
code = header + read24(expected, header+CODE)
sites = []
for i in range(header+RELOCATIONS, code, 2*ADL):
    site = code + read24(expected, i)
    target = start + code + read24(expected, i+ADL)
    expected[site:site+ADL] = target.to_bytes(ADL, 'little')
    sites.append(site)


def flash():
    return c.string_at(m.test_flash(), FLASH)


def wait_screen(digest, bounds=(0, 34, 320, 117)):
    # A partial trailer can delay both app enumeration and installation.
    # Wait for the intended view, never feed keys into a pending redraw.
    for elapsed in range(0, 12001, 50):
        pixels = frame().crop(bounds).tobytes()
        if sha256(pixels).hexdigest()[:16] == digest:
            if elapsed:
                print('screen', digest, 'additional wait', elapsed, 'ms', flush=True)
            return pixels
        m.advance(50)
    raise AssertionError(f'Missing screen {digest}, saw {sha256(pixels).hexdigest()[:16]}')


def native_notice(tag, expected_digest):
    wait_screen(expected_digest)
    capture_notice(tag, expected_digest)


def menu(digest=None):
    keys('36')
    bounds = (0, 32, 320, 200)
    if digest is None:
        return frame().crop(bounds).tobytes()
    return wait_screen(digest, bounds)


def leave_menu():
    # The APPS list can be visible while TI-OS is still enumerating.
    # CLEAR is idempotent on this empty home line. Never repeat ENTER.
    for _ in range(12):
        keys('66')
        if m.yzHome() == 1:
            return
    raise AssertionError('APPS did not return to an idle home screen')


def launch():
    keys('46')
    wait_screen(PROGRAM_MENU)
    keys('60 60 +500')
    wait_screen(LAUNCHER)
    keys('60 +1600')


def duplicate(tag, installed):
    keys('60 66 +300')
    wait_screen(LAUNCHER)
    keys('60 +2400')
    native_notice('duplicate-' + tag, DUPLICATE)
    keys('60 16 +600')
    assert m.yzHome() and sha256(menu(LISTED)).hexdigest()[:16] == LISTED
    assert flash() == installed


def pending(failed_byte, keep=255):
    # Independent expected image. The middle byte precedes the low byte.
    image = expected.copy()
    order = (1, 0, 2)
    for index in order[order.index(failed_byte):]:
        image[size + index] = 255
    image[size + failed_byte] = expected[size + failed_byte] | keep
    return image


def run(tag, offset, restart=False):
    address.value = dropped.value = 0
    assert m.boot(os.fsencode(state), True) and m.yzHome()
    original = menu()
    leave_menu()
    send(program, True)
    before = flash()
    assert before[start:END] == b'\xff' * len(expected)
    if offset is not None:
        address.value = start + offset
    launch()
    prompt = ('c68a8a08813da36e' if offset is None else
              'db3b6bff18908003' if offset < size else '3e2f2acdde740caf')
    native_notice(tag, prompt)
    after = flash()
    assert before[:start] == after[:start] and before[END:] == after[END:]
    assert dropped.value == int(offset is not None), (tag, dropped.value)
    image = after[start:END]
    if offset is None:
        assert image == expected
        duplicate(tag, after)
    elif offset < size:
        assert image[offset] == 255 and image[size:] == b'\xff'*ADL
        keys('60 16 +600')
        assert m.yzHome() and menu(sha256(original).hexdigest()[:16]) == original
        if tag == 'last':
            leave_menu()
            launch()
            assert flash() == after  # Refuse the occupied region on retry.
    else:
        assert image == pending(offset-size)
        keys('60 16 +600')
        assert m.yzHome() and menu(sha256(original).hexdigest()[:16]) == original
        leave_menu()
        if restart:
            m.resetMachine()
            m.advance(7000)
            keys('66 66 +1000')
            assert m.yzHome() and flash() == after
        elif offset == size:
            launch()
            native_notice('persistent', prompt)
            assert dropped.value == 2 and flash() == after
            keys('60 16 +600')
            assert m.yzHome()
        address.value = 0
        launch()
        native_notice('retry-' + tag, 'c68a8a08813da36e')
        installed = before[:start] + bytes(expected) + before[END:]
        assert flash() == installed
        duplicate(tag, installed)
        print('PASS', tag, 'retry restored exact image, duplicate refused')
    print('PASS', tag, 'dropped', dropped.value, 'length', image[size:].hex(),
          'outside image unchanged', flush=True)


def partial(byte, keep, listed=False):
    """Leave one bit set in a length byte. Never launch the damaged entry."""
    tag = f'partial-{byte}-{keep:02x}'
    assert m.boot(os.fsencode(state), True) and m.yzHome()
    original = menu()
    leave_menu()
    send(program, True)
    before = flash()
    offset = size + byte
    address.value = start + offset
    dropped.value = 0
    mask.value = keep
    launch()
    mask.value = 255
    address.value = 0
    native_notice(tag, BAD_LENGTH)
    data = pending(byte, keep)
    after = before[:start] + data + before[start + len(data):]
    assert dropped.value == 1 and flash() == after
    keys('60 16 +600')
    assert m.yzHome()
    visible = menu(LISTED if listed else sha256(original).hexdigest()[:16])
    if listed:
        assert sha256(visible).hexdigest()[:16] == LISTED
    else:
        assert visible == original
    leave_menu()
    launch()
    native_notice('retry-' + tag, DUPLICATE if listed else INVALID_LIST)
    assert flash() == after
    print('PASS', tag, 'stop warning, listed', listed, 'retry left Flash intact', flush=True)


def staged(tag, sample, base=start, neighbour=False, notice=NO_ROOM):
    """Prepare a paused, disposable guest. Never run the synthetic app."""
    address.value = dropped.value = 0
    assert m.boot(os.fsencode(state), True) and m.yzHome()
    send(program, True)
    assert base + len(sample) == END
    assert flash()[base:END] == b'\xff' * len(sample)
    c.memmove(m.test_flash() + base, bytes(sample), len(sample))
    before = flash()
    if neighbour:
        # Force a retry at a different base, with all pointers shifted.
        address.value = start-1
    launch()
    if neighbour:
        lower = start - len(expected)
        other = expected.copy()
        for site in sites:
            target = read24(expected, site) - len(expected)
            other[site:site+ADL] = target.to_bytes(ADL, 'little')
        assert dropped.value == 1
        assert flash() == before[:lower] + bytes(other[:-1]) + bytes([255]) + before[start:]
        keys('60 16 +600')
        assert m.yzHome()
        address.value = 0
        launch()
        native_notice(tag, 'c68a8a08813da36e')
        assert flash() == before[:lower] + bytes(other) + before[start:]
        print('PASS', tag, 'adjacent app intact, exact relocated image on retry')
    else:
        native_notice(tag, notice)
        assert flash() == before, tag
        keys('60 16 +600')
        assert m.yzHome() and flash() == before, tag
        print('PASS', tag, 'refused, full Flash unchanged')


def staged_cases():
    partial = expected[:size] + b'\xff' * ADL
    for tag, index in [('literal', size-1), ('pointer', sites[-1]), ('table', header+RELOCATIONS)]:
        sample = partial.copy()
        sample[index] ^= 1
        staged(tag, sample)
    staged('sector-prefix', b'\x00' + partial, start-1)
    sample = partial.copy()
    sample[size] = expected[size]
    staged('out-of-order', sample, notice=INVALID_LIST)
    for i in range(ADL-1):
        sample = expected.copy()
        sample[size+i] = 255
        staged('legacy-gap-' + str(i), sample, notice=INVALID_LIST)
    sample = expected.copy()
    for pos in (sample.index(b'Paradox'), header+3):
        assert sample[pos:pos+7] == b'Paradox'
        sample[pos:pos+7] = b'Fixture'
    staged('neighbour', sample, neighbour=True)


if __name__ == '__main__':
    if os.getenv('ACTIVE_GUEST'):
        assert m.boot(os.fsencode(os.environ['ACTIVE_GUEST']), True)
        assert flash()[start:END] == expected
        print('PASS active snapshot matches the complete relocated image', flush=True)
    run('installed', None)
    run('body', 0)
    for tag, site in zip(('first','middle','last'), (sites[0], sites[count//2], sites[-1])):
        run(tag, next(i for i in range(site, site+ADL) if expected[i] != 255))
    for byte in range(ADL):
        if expected[size+byte] != 255:
            run('length-'+str(byte), size+byte)
            run('restart-'+str(byte), size+byte, restart=True)
            zeros = expected[size+byte] ^ 255
            partial(byte, zeros & -zeros)
    # On this TI-OS fixture, bit 7 of the high byte still allows enumeration.
    partial(ADL-1, 0x80, listed=True)
    staged_cases()
