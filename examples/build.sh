#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
node examples/orbit.cjs
"${FASMG:-fasmg}" examples/orbit.asm build/ORBIT.8xp
"${FASMG:-fasmg}" -i "runorbit := 1" examples/programs.asm build/RUNORBIT.8xp
"${FASMG:-fasmg}" -i "compile := 1" examples/programs.asm build/PXCMP.8xp
"${FASMG:-fasmg}" examples/programs.asm build/PXHEX.8xp
