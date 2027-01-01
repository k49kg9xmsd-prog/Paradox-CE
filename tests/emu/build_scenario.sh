#!/usr/bin/env bash
# Build once for a batch or for a single scenario.
set -euo pipefail
dir=$(cd "$(dirname "$0")" && pwd)
src=$(realpath "${1:?YuzuCE source}")
output=$(realpath -m "${2:?temporary executable}")
cd "$src"
cc -std=gnu11 -O2 -DNDEBUG -I. -Icore -Icore/arm/samd21a/include \
  -Icore/arm/CMSIS/Core/Include "$dir/scenario.c" Machine.c core/*.c core/os/*.c \
  core/usb/{disconnected,dusb,msd,physical,usb}.c \
  core/arm/{arm,armcpu,armmem,spscqueue,sync,tinycthread}.c \
  -lm -pthread -o "$output"
