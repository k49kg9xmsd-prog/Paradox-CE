#!/usr/bin/env bash
# Compare the English catalog with the recorded Alpha 1 baseline.
set -eu
src=$(realpath "${1:?YuzuCE source}")
state=$(realpath "${2:?active home snapshot}")
dir=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$src"
cc -std=gnu11 -O2 -DNDEBUG -I. -Icore -Icore/arm/samd21a/include \
  -Icore/arm/CMSIS/Core/Include -c Machine.c -o "$tmp/Machine.o"
(
    cd "$tmp"
    cc -std=gnu11 -O2 -DNDEBUG -I"$src" -I"$src/core" -I"$src/core/arm/samd21a/include" \
      -I"$src/core/arm/CMSIS/Core/Include" -c "$src"/core/*.c "$src"/core/os/*.c \
      "$src"/core/usb/{disconnected,dusb,msd,physical,usb}.c \
      "$src"/core/arm/{arm,armcpu,armmem,spscqueue,sync,tinycthread}.c
    for suite in catalog compiler; do
        cc -std=gnu11 -O2 -I"$src" "$dir/$suite.c" ./*.o -lm -pthread -o "$suite"
    done
)
cd "$tmp"
status=0
for row in 0 1 2 3 4; do
    ./catalog "$state" "$row" >> catalog.txt || status=1
done
cat catalog.txt
diff -u "$dir/../results/catalog-1.1a1.txt" catalog.txt || status=1
if [ "$status" = 0 ]; then echo "Catalog and help match on all 23 screens"; fi
cp "$dir"/../../examples/{PXHEX,PXCMP}.8xp .
for pair in RR RA AR AA; do
    ./compiler "$state" "$pair" || status=1
done
python3 -B "$dir/hex_data.py"
for pair in RR AA; do
    ./compiler "$state" "$pair" || status=1
done
exit "$status"
