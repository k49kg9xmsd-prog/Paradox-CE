# Credits and notices

Paradox was developed by [Tim_Lin](https://www.cemetech.net/users/Tim_Lin) for the TI-84 Plus CE Python.

## Calculator software

- Paradox builds on Yuzu AsmHook and [AsmHook2](https://github.com/RoccoLoxPrograms/AsmHook2) by RoccoLox Programs and Jacobly. See also [Jacobly’s asmhook](https://github.com/jacobly0/asmhook). Original copyright notices remain in the assembly sources and Makefile.
- [app.inc](include/app.inc) and the relocation macro credit Matt “MateoConLechuga” Waltz. The [app.inc redistribution notice](licenses/app.inc.txt) accompanies the installer.
- [ti84pceg.inc](include/ti84pceg.inc) credits BrandonW, calc84, MateoConLechuga, Runer112, tr1p1ea, Kerm Martian and Texas Instruments. The assembler includes are preserved with their source notices.

## Artwork and testing

Paradox uses rasterized [Space Grotesk](licenses/Space-Grotesk.txt), [Lato](licenses/Lato.txt) and [DejaVu Sans](licenses/DejaVu.txt) lettering. Font files are separate build inputs.

Screens and recordings were captured from the [CEmu](https://github.com/CE-Programming/CEmu) core. The [emulator test harness](tests/emu/basic_calls.c) carries its own [GPL-3.0-or-later notice](licenses/GPL-3.0.txt). That notice applies to the harness. The emulator, OS, ROM and saved states are excluded.

These notices apply to their respective components. This repository does not grant a blanket license for third-party code. Paradox is an independent project unaffiliated with Texas Instruments.

## Upstream terms

The [AsmHook2 v2.2 tree](https://github.com/RoccoLoxPrograms/AsmHook2/tree/d58ddc4cd5899985863461cc65f49d3686f14614) contains separate terms for app.inc. We found no project-wide redistribution grant in the tagged tree. Confirm the remaining terms with the authors before public distribution. This build adds no new project license.

[OnBlock](https://www.cemetech.net/downloads/files/1364/x1364) by Matt Waltz, based on Justin Wales's original program, was an external test input. Its binary and source are not included.
