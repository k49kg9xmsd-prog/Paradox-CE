"""Shortened timeout paths. Use idle.c for the real countdown and wake test."""
import os
from live import APD, LCD, OPEN, keys, m, read, records, state

TIMER = 0xd00591


def check(label, steps, power_off=True):
    assert m.boot(os.fsencode(state), True) and m.yzHome()
    before = records()
    keys(OPEN + steps)
    assert read(LCD)==0x27
    if label=='second-on':
        keys('15 20 +1300')
    else:
        m.mem_poke_byte(TIMER,1)
        m.advance(1800)
    assert (not (read(LCD)&1)) == power_off, (label,read(LCD))
    if not power_off:
        assert not read(APD)&4 and read(LCD)==0x27
        keys('66 +900')
        assert m.yzHome()
    assert records()==before
    print('PASS', label, 'unchanged records, LCD enabled', int(not power_off), flush=True)


if __name__ == '__main__':
    if os.getenv('GUIDE_ONLY') == '1':
        check('guide',' +1000')
    else:
        check('about',' 73 73 60 +600')
        check('dialog',' 73 60 +500')
        check('apd-off',' 70 70 71',False)
        check('second-on','')
