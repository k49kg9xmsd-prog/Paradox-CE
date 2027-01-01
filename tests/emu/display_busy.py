"""Force a non-idle SPI controller in an isolated YuzuCE 0.4.0 guest."""
from live import m, read, start, keys, OPEN, BACKLIGHT, native_notice, frame, out, lower, records, APD
SPI_CTRL2 = 0xf80008


def hooks():
    return bool(read(0xd000b6)&2), bool(read(0xd000b4)&64)


def busy(route):
    saved = start()
    keys('15 73 +350')
    level = read(BACKLIGHT)
    keys(OPEN + ' 72 70 60 70 71')
    assert lower() and not read(APD)&4 and m.test_inverted()
    if route == 'shortcut':
        keys('66 +900 36 70')
        m.keyEvent(60, 1)
        m.advance(140)
    else:
        keys(('70 '* (3 if route == 'reset' else 5))+'60')
    assert not read(SPI_CTRL2)
    m.mem_poke_byte(SPI_CTRL2, 2)
    assert read(SPI_CTRL2) == 2
    if route == 'shortcut':
        m.keyEvent(17, 1)
        m.advance(130)
        m.keyEvent(17, 0)
        m.keyEvent(60, 0)
    else:
        keys('60')
    m.advance(4200)
    if route == 'reset':
        frame().save(out / 'busy-reset.png')
    else:
        native_notice('busy-'+route, '4162bdb96deb6931')
    assert not m.yzHome() and m.test_inverted() and read(SPI_CTRL2) == 2
    m.mem_poke_byte(SPI_CTRL2, 0)
    if route == 'reset':
        assert lower() and not read(APD)&4 and all(hooks())
        keys('66 +600 60 60 +500')
        assert not lower() and read(APD)&4 and all(hooks()) and not m.test_inverted()
    else:
        assert not lower() and read(APD)&4 and not any(hooks())
    keys('66 +900')
    assert m.yzHome() and records()==saved and read(BACKLIGHT)==level
    print('PASS busy', route, 'hooks', hooks(), 'brightness', 255-level, flush=True)


if __name__ == '__main__':
    for path in ('panel','shortcut','reset'):
        busy(path)
