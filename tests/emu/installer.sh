#!/usr/bin/env bash
# Build an isolated CEmu test library. Only a temporary copy of flash.c is changed.
set -euo pipefail
src=$(realpath "${1:?YuzuCE source}")
state=$(realpath "${2:?clean English guest}")
active=$(realpath "${3:?active English guest}")
dir=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$src"
python3 - "$tmp/flash.c" <<'PY'
from pathlib import Path
import sys
source = Path("core/flash.c").read_text()
write = "mem.flash.block[flash.commandAddress & (mem.flash.size - 1)] &= byte;"
if source.count(write) != 1:
    sys.exit("Expected the YuzuCE 0.4.0 serial Flash model")
defs = """
#include "panel.h"
int test_inverted(void) { return panel.invert; }
unsigned test_address, test_dropped;
uint8_t test_mask = 0xff;
const uint8_t *test_flash(void) { return mem.flash.block; }
"""
fault = """
            unsigned address = flash.commandAddress & (mem.flash.size - 1);
            if (test_address && address == test_address && byte != 0xff) {
                test_dropped++;
                mem.flash.block[address] &= (byte | test_mask);
            } else {
                mem.flash.block[address] &= byte;
            }
"""
source = source.replace("flash_state_t flash;", "flash_state_t flash;" + defs)
Path(sys.argv[1]).write_text(source.replace(write, '{' + fault + '}'))
PY
core=()
for file in core/*.c; do
    if [[ $file != core/flash.c ]]; then core+=("$file"); fi
done
cc -std=gnu11 -shared -fPIC -O2 -DNDEBUG -I. -Icore -Icore/arm/samd21a/include \
  -Icore/arm/CMSIS/Core/Include Machine.c "${core[@]}" "$tmp/flash.c" core/os/*.c \
  core/usb/{disconnected,dusb,msd,physical,usb}.c \
  core/arm/{arm,armcpu,armmem,spscqueue,sync,tinycthread}.c \
  -lm -pthread -o "$tmp/libfault.so"
if [[ ${5:-faults} == lifecycle ]]; then
    for probe in removal status; do
        python3 -B "$dir/$probe.py" "$tmp/libfault.so" "$active" "${4:-$tmp}"
    done
    exit 0
fi
ACTIVE_GUEST="$active" python3 -B "$dir/installer.py" "$tmp/libfault.so" "$state" "${4:-$tmp}"
if [[ ${PARADOX_EDITION:-Paradox-UI} == Paradox-UI ]]; then
    python3 -B "$dir/display_busy.py" "$tmp/libfault.so" "$active" "${4:-$tmp}"
else
    python3 -B "$dir/toggle.py" "$tmp/libfault.so" "$active" "$tmp"
    if [[ -n ${4:-} ]]; then cp "$tmp/on.png" "$tmp/off.png" "$4/"; fi
fi
python3 -B "$dir/ownership.py" "$tmp/libfault.so" "$active" "${4:-$tmp}"
if [[ ${EXTRA_INSTALL_TESTS:-0} == 1 ]]; then
    python3 -B "$dir/install_extra.py" "$tmp/libfault.so" "$state" "$tmp"
fi
