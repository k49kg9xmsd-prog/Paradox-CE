#!/usr/bin/env bash
# Inputs: YuzuCE source, clean English CE Python OS 5.8.1.0012
# home state with the desired hook active, optional number of repetitions.
set -eu
src=$(realpath "${1:?YuzuCE source}")
state=$(realpath "${2:?enabled home state}")
dir=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$dir/../.."
fasmg tests/probe.asm "$tmp/YZPROBE.8xp"
fasmg tests/call.asm "$tmp/YZCALL.8xp"
python3 -B tests/emu/basic_calls.py "$tmp"
cd "$src"
cc -std=gnu11 -O2 -DNDEBUG -I. -Icore -Icore/arm/samd21a/include \
  -Icore/arm/CMSIS/Core/Include "$dir/basic_calls.c" Machine.c core/*.c core/os/*.c \
  core/usb/{disconnected,dusb,msd,physical,usb}.c \
  core/arm/{arm,armcpu,armmem,spscqueue,sync,tinycthread}.c \
  -lm -pthread -o "$tmp/basic_calls"
cd "$tmp"
for pair in RR AR RA AA; do
    ./basic_calls "$state" "$pair" "${3:-2}"
done
