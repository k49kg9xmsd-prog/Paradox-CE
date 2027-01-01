#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
trap 'rm -f examples/orbit.bin' EXIT
node examples/orbit.cjs
"${FASMG:-fasmg}" examples/orbit.asm examples/ORBIT.8xp
"${FASMG:-fasmg}" -i "runorbit := 1" examples/programs.asm examples/RUNORBIT.8xp
"${FASMG:-fasmg}" -i "compile := 1" examples/programs.asm examples/PXCMP.8xp
"${FASMG:-fasmg}" examples/programs.asm examples/PXHEX.8xp
