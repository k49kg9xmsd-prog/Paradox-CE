"""Exercise partial and shared-slot states on paused disposable guests."""
import os
from live import OPEN, frame, keys, m, out, read, records, state

PARSER_FLAGS, CATALOG_FLAGS = 0xd000b6, 0xd000b4
PARSER, CATALOG1, CATALOG2 = 0xd025f9, 0xd025ff, 0xd0260b
ui = os.getenv('PARADOX_EDITION', 'Paradox-UI') == 'Paradox-UI'


def hooks():
    return bool(read(PARSER_FLAGS) & 2), bool(read(CATALOG_FLAGS) & 64)


def fresh():
    assert m.boot(os.fsencode(state), True) and m.yzHome() == 1
    assert hooks() == (True, True)
    return records()


for addr, mask in [(PARSER_FLAGS, 2), (CATALOG_FLAGS, 64)]:
    saved = fresh()
    m.mem_poke_byte(addr, read(addr) & ~mask)
    assert hooks().count(True) == 1
    keys(OPEN + ' +4300')
    assert hooks() == (ui, ui) and m.yzHome() == 1 and records() == saved
    print('PASS surviving hook', hex(addr), 'cleared bit', mask, 'result', hooks(), flush=True)

# Use a second slot to model a competing owner. No catalog is opened.
for name, address, donor, expected in [
    ('catalog1', CATALOG1, CATALOG2, (False, False)),
    ('catalog2', CATALOG2, PARSER, (False, True)),
    ('parser', PARSER, CATALOG2, (True, False)),
]:
    saved = fresh()
    pointer = bytes(read(donor + i) for i in range(3))
    for i, byte in enumerate(pointer):
        m.mem_poke_byte(address + i, byte)
    if address == CATALOG1:
        m.mem_poke_byte(PARSER_FLAGS, read(PARSER_FLAGS) | 8)
    keys(OPEN)
    frame().save(out / ('occupied-' + name + '.png'))
    assert hooks() == expected and not m.yzHome()
    keys('66 +700')
    assert hooks() == expected and m.yzHome() == 1
    assert address != CATALOG1 or read(PARSER_FLAGS) & 8
    assert bytes(read(address + i) for i in range(3)) == pointer
    assert records() == saved
    print('PASS occupied', name, 'left untouched, own callbacks released', flush=True)
