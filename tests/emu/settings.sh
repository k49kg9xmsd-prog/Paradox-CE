#!/usr/bin/env bash
# Rebuild the panel timing test against the same emulator as basic_calls.sh.
set -eu
src=$(realpath "${1:?YuzuCE source}")
state=$(realpath "${2:?settings snapshot}")
dir=$(cd "$(dirname "$0")" && pwd)
suite=${3:-settings}
case "$suite" in settings|idle) ;; *) echo "Expected settings or idle" >&2; exit 2 ;; esac
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$src"
cc -std=gnu11 -O2 -DNDEBUG -I. -Icore -Icore/arm/samd21a/include \
  -Icore/arm/CMSIS/Core/Include "$dir/$suite.c" Machine.c core/*.c core/os/*.c \
  core/usb/{disconnected,dusb,msd,physical,usb}.c \
  core/arm/{arm,armcpu,armmem,spscqueue,sync,tinycthread}.c \
  -lm -pthread -o "$tmp/settings"
if [ "$suite" = idle ]; then
    "$tmp/settings" "$state"
    exit
fi
result=0
echo 'pattern period_ms hold_ms phase_ms moves final_row errors [delays_ms...]'
for phase in 0 7 14; do
    "$tmp/settings" "$state" 120 50 "$phase" down || result=1
    "$tmp/settings" "$state" 85 40 "$phase" down || result=1
    "$tmp/settings" "$state" 85 50 "$phase" down || result=1
done
"$tmp/settings" "$state" 120 50 0 alternate || result=1
"$tmp/settings" "$state" 1100 1000 0 hold || result=1
exit "$result"
