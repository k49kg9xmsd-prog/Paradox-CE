#!/usr/bin/env bash
# Run with a disposable English active-home fixture and the YuzuCE 0.4.0 source.
set -euo pipefail
src=$(realpath "${1:?YuzuCE source}")
state=$(realpath "${2:?active home snapshot}")
guide=
if [[ -n ${3:-} ]]; then guide=$(realpath "$3"); fi
dir=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$src"
cc -std=gnu11 -shared -fPIC -O2 -DNDEBUG -I. -Icore -Icore/arm/samd21a/include \
  -Icore/arm/CMSIS/Core/Include Machine.c core/*.c core/os/*.c \
  core/usb/{disconnected,dusb,msd,physical,usb}.c \
  core/arm/{arm,armcpu,armmem,spscqueue,sync,tinycthread}.c \
  -lm -pthread -o "$tmp/libyz.so"
python3 -B "$dir/live.py" "$tmp/libyz.so" "$state" "$tmp/captures"

GUIDE_ONLY=0 python3 -B "$dir/idle_paths.py" "$tmp/libyz.so" "$state" "$tmp/captures"
if [[ -n $guide ]]; then
    GUIDE_ONLY=1 python3 -B "$dir/idle_paths.py" "$tmp/libyz.so" "$guide" "$tmp/captures"
fi
