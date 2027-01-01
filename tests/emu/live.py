"""Check live settings on a disposable active-home CEmu image."""
import ctypes as c
import os
from pathlib import Path
from hashlib import sha256
import subprocess
import sys
from PIL import Image

root = Path(__file__).resolve().parents[2]
lib, state, out = map(lambda p: Path(p).resolve(), sys.argv[1:])
out.mkdir(exist_ok=True, parents=True)
m = c.CDLL(str(lib))
m.boot.restype = m.transfer.restype = m.yzVisit.restype = c.c_bool
APD, LOWER, LCD, BACKLIGHT = 0xD00088, 0xD000A4, 0xE30018, 0xF60024
PARSER = 0xD025F9
OPEN = '36 70 60 +900'
EXIT = '66 +900'


def read(addr):
    return m.mem_peek_byte(addr) & 255


def send(output, archive):
    path = c.c_char_p(os.fsencode(output))
    assert m.transfer(c.byref(path), 1, archive)
    status = c.c_int.in_dll(m, 'transferState')
    for _ in range(1800):
        if status.value:
            break
        m.advance(17)
    assert status.value == 1
    m.disconnectCable()
    m.advance(1100)


def lower():
    return bool(read(LOWER) & 8)


def direct_ptr():
    return m.mem_peek_long(PARSER) & 0xffffff


def keys(sequence):
    for key in sequence.split():
        if key.startswith('+'):
            m.advance(int(key[1:]))
            continue
        code = int(key)
        m.keyEvent(code, 1)
        m.advance(30 if code == 60 else 90)
        m.keyEvent(code, 0)
        m.advance(350)


def records():
    slots = []
    # Pointer-free YZFile in Machine.h. Read the full payload and archive bit.
    @c.CFUNCTYPE(None, c.c_void_p, c.c_void_p, c.c_void_p)
    def collect(entry, data, _):
        name = c.string_at(entry + 1, 8)
        if name in (b'YUZUCFGA', b'YUZUCFGB'):
            size = c.c_uint16.from_address(entry + 16).value
            slots.append((name, c.c_bool.from_address(entry + 11).value, c.string_at(data, size)))
    assert m.yzVisit(collect, None)
    return sorted(slots)


def start():
    assert m.boot(os.fsencode(state), True) and m.yzHome() == 1
    assert read(APD) & 4 and not lower() and read(BACKLIGHT) == 0x95
    assert records() == [(b'YUZUCFGB', True, bytes.fromhex('0800595a434601011cb8'))]
    return records()


def frame():
    pixels = c.create_string_buffer(320 * 240 * 4)
    m.renderLCD(pixels)
    return Image.frombytes('RGB', (320, 240), pixels.raw, 'raw', 'BGRX')


def native_notice(name, expected):
    image = frame()
    image.save(out / (name + '.png'))
    # Check native text only. The status icons and caret can change.
    digest = sha256(image.crop((0,34,320,117)).tobytes()).hexdigest()[:16]
    assert digest == expected, (name, digest)


def screen(name):
    assert read(LCD) == 0x27
    img = frame()
    img.save(out / (name + '.png'))
    return img


def switch(img, row):
    # The dot lies on the left for OFF and the right for ON.
    y = 49 + row * 22
    left, right = (sum(img.getpixel((x, y))) for x in (253, 290))
    if abs(left - right) < 60:
        return None
    return right > left


def send_probe(op, archive):
    prefix = out / op
    source = prefix.with_suffix('.asm')
    output = prefix.with_suffix('.8xp')
    source.write_text("include 'include/ez80.inc'\ninclude 'include/tiformat.inc'\n"
                      "format ti executable protected program 'AALCASE'\n"
                      "include 'include/ti84pceg.inc'\n"
                      f"    {op} ti.lwrCaseActive,(iy+ti.appLwrCaseFlag)\n    ret\n")
    subprocess.run([os.getenv('FASMG','fasmg'), str(source), str(output)],
                   cwd=root, check=True, stdout=subprocess.DEVNULL)
    send(output, archive)


def outside(archive, op):
    saved = start()
    enable = op == 'set'
    if not enable:
        keys(f'{OPEN} 70 60 {EXIT}')
    send_probe(op, archive)
    assert lower() != enable
    # The fixture lists A, AALCASE and PARADOX, in that order.
    keys('46 70 60 60 +800')
    assert m.yzHome() == 1 and lower() == enable
    keys(OPEN)
    tag = ('archive-' if archive else 'ram-') + op
    img = screen(tag)
    assert switch(img, 1) == enable == lower()
    keys(EXIT)
    assert m.yzHome() == 1 and lower() == enable and records() == saved
    print('PASS', tag, 'OS, displayed switch and OS after CLEAR =', int(enable), flush=True)


def edit():
    saved = start()
    ptr = direct_ptr()
    keys('15 73 +500')
    bright = read(BACKLIGHT)
    assert bright != 0x95
    keys(OPEN)
    img = screen('initial')
    assert read(BACKLIGHT) == bright and switch(img, 0) is None
    assert [switch(img, i) for i in (1, 2, 3)] == [False, True, True]
    for key, value in [('72', True), ('71', False)]:
        keys(key)
        assert switch(screen('inversion-' + str(value)), 0) == value
    keys('70 72 70 71 70 71 70 71')
    explicit = direct_ptr()
    assert explicit != ptr and lower() and not read(APD) & 4
    assert read(BACKLIGHT) == bright + 1
    keys(f'{EXIT} {OPEN}')
    img = screen('edited')
    assert [switch(img, i) for i in range(4)] == [None, True, False, False]
    assert direct_ptr() == explicit and read(BACKLIGHT) == bright + 1
    keys('73 73 73 60 66')
    assert lower() and direct_ptr() == explicit and not read(APD) & 4
    keys('60 60')
    img = screen('reset')
    assert not lower() and read(APD) & 4 and direct_ptr() == ptr
    assert [switch(img, i) for i in range(4)] == [False, False, True, True]
    assert read(BACKLIGHT) == bright + 1
    keys(EXIT)
    assert m.yzHome() == 1 and records() == saved
    print('PASS live OS brightness, switches, reopen, reset cancel/confirm, unchanged marker', flush=True)


def disable(apd, mode):
    saved = start()
    if not apd:
        keys(f'{OPEN} 70 70 71 {EXIT}')
    assert bool(read(APD) & 4) == apd
    keys('15 73 +350')
    level = read(BACKLIGHT)
    if mode == 'panel':
        keys(OPEN + ' 73 60')
        m.keyEvent(60, 1)
        white = 0
        for i in range(160):
            if i == 30:
                m.keyEvent(60, 0)
            m.advance(1)
            white += frame().getextrema() == ((255, 255),) * 3
        assert white == 0, white
    else:
        keys('36 70')
        m.keyEvent(60, 1)
        m.advance(140)
        if mode == 'forced':
            # Only this case injects an inherited timer in the disposable guest.
            m.mem_poke_byte(APD, read(APD) | 8)
        m.keyEvent(17, 1)
        m.advance(130)
        m.keyEvent(17, 0)
        m.keyEvent(60, 0)
    m.advance(4200)
    assert m.yzHome() == 1 and read(BACKLIGHT) == level
    assert not (read(0xD000B6) & 2 or read(0xD000B4) & 64)
    timer = read(0xD00591)
    m.advance(3200)
    assert read(APD) & 12 == 12 and read(0xD00591) < timer
    keys('36 70 60 +5600')
    assert m.yzHome() == 1 and (read(0xD000B6) & 2) and (read(0xD000B4) & 64)
    assert read(BACKLIGHT) == level and records() == saved
    print('PASS', mode, 'APD', int(apd), 'disable, countdown, reactivation, brightness', 255-level, flush=True)


if not __debug__:
    raise RuntimeError('Run with assertions enabled')
if __name__ == "__main__":
    for storage in (False, True):
        for action in ('set', 'res'):
            outside(storage, action)
    edit()
    for enabled in (True, False):
        for route in ('panel', 'shortcut', 'forced'):
            disable(enabled, route)
