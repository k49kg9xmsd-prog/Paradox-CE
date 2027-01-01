# Building Paradox 1.1 Beta 1

[Project overview](../README.md) · [User guide](GUIDE.md) · [Notices](../THIRD_PARTY.md)

## Build the installer

Run these commands from the repository root with GNU Make and `fasmg` on your path. The eZ80 include files and generated artwork are already in the tree.

```sh
make clean
make verify
```

Use a fresh tree. Run `make` for both, `make paradox` for the toggle or `make paradox-ui` for the panel. The output directories contain identically named calculator programs. Keep the two paths distinct. The assembler and switches below reproduce the builds without Make.

```sh
mkdir -p build/Paradox build/Paradox-UI
fasmg src/main.asm build/Paradox/PARADOX.8xp
fasmg -i 'PARADOX_UI := 1' src/main.asm build/Paradox-UI/PARADOX.8xp
```

This build used fasmg g.lexx. `make verify` also runs the Python 3 checks, verifies [SHA256SUMS](../SHA256SUMS) and inspects both containers. No ROM or fonts are required for normal builds. A previous flat `build/PARADOX.8xp` is intentionally left alone. Move any old output out of the distribution tree before running package-check.

## Build the examples

Run `make examples` with Bash, Node.js and fasmg available. The [point generator](../examples/orbit.cjs) produces the drawing data for [ORBIT](../examples/orbit.asm). The [TI-BASIC examples](../examples/programs.asm) build from the same source with different assembler flags.

The four outputs are `examples/ORBIT.8xp`, `examples/RUNORBIT.8xp`, `examples/PXHEX.8xp` and `examples/PXCMP.8xp`. See the [recorded examples](GUIDE.md#asm-examples) for the transfer and test steps.

Run `make package-check` in a clean distribution tree to verify both installers, the four example hashes and the exact set of .8xp paths. Remove local probes or other test programs first. `make clean` removes old copies of the four examples from build/ only when they match [the example checksums](../examples/SHA256SUMS). Other files in build/ are left alone apart from the two named installers and probe.

## Source map

- [control.asm](../src/control.asm) owns activation, slot checks and detachment. When neither hook is active, both builds attach the same parser and catalog. With only one owned hook left, the standard toggle releases it. The UI rebuilds the pair. An occupied slot owned by another program stops activation.
- [notice.asm](../src/notice.asm) shares the frame wait, key handling and return path. [status.asm](../src/ui/status.asm) adjusts the native text position for the English large font.
- The assembler symbol `PARADOX_UI` selects [status.asm](../src/ui/status.asm) and [panel.asm](../src/panel.asm) at assembly time. Leave it undefined for the standard build. The panel owns the explicit-launch-only adapter, UI data, graphics and guide storage. The installer and the program and catalog modules have no edition flag.


- [main.asm](../src/main.asm) brings the app and [installer](../src/installer.asm) together.
- [app.inc](../include/app.inc) builds the Flash image and installs it. A retry compares literal spans and relocated 24-bit pointers against the current installer. The length is committed in middle, low, high order. Retry requires a valid prefix of that order and blank remaining bytes. Already matched bytes are skipped. Keep the relocation table in ascending site order.
- [settings/panel.asm](../src/settings/panel.asm) dispatches actions. [input.asm](../src/settings/input.asm) handles key events and [rows.asm](../src/settings/rows.asm) draws the rows.
- [brightness.asm](../src/settings/brightness.asm) handles the slider. [dialogs.asm](../src/settings/dialogs.asm) handles confirmation and exit. [apply.asm](../src/settings/apply.asm) applies options. [preferences.asm](../src/settings/preferences.asm) recognizes legacy records and stores guide completion only.
- [settings/constants.inc](../src/settings/constants.inc) defines row numbers, key timing, preference flags and record offsets. [ui/memory.inc](../src/ui/memory.inc) lists shared buffers and scratch offsets in address order.
- [ui/display.asm](../src/ui/display.asm) manages the screen. Text, triangle rendering, logo animation, the splash screen, guides, slides and transitions have separate files in [src/ui](../src/ui).
- [tools/intro.py](../tools/intro.py) generates [ui/sprites.asm](../src/ui/sprites.asm). The normal build uses the checked-in data.

### Program and catalog modules

- [program.inc](../src/program.inc) describes CE program records, name sizes, marker widths and allocation overhead. [asmhook.asm](../src/asmhook.asm) and [asmcomp.asm](../src/asmcomp.asm) share these definitions.
- Since Alpha 3, Paradox handles compiled CE programs through the common execution path. The former OnBlock adapter and its wait loop have been removed. Handwritten hex still goes through the validator.
- [catalog.asm](../src/catalog.asm) handles navigation. [layout.inc](../src/catalog/layout.inc) derives offsets from labels in [the English prefix](../src/catalog/english_prefix.inc). [english_ce.inc](../src/catalog/english_ce.inc) records the remaining OS-specific assumptions. These constants describe a tested configuration and do not detect OS versions.
- [help.asm](../src/help.asm) handles cursor events. [geometry.inc](../src/catalog/geometry.inc) computes text widths, scanline stride and bounds for [help_body.asm](../src/catalog/help_body.asm). The OS title strings still need to match the English token names.
- [version.inc](../src/version.inc) supplies the activation string and artwork generator. When changing the version, regenerate the panel and About assets before building the release.

## Catalog and compiler regression tests

Use an active, English 5.8.1.0012 home snapshot with an empty command line and no PXHEX, PXCMP or PXSHOW programs. Run from the project root with Node.js, fasmg, a C compiler and the YuzuCE sources.

```sh
make catalog-test YUZUCE=/path/to/YuzuCE STATE=/path/to/active-home.state
```

The runner compares 23 screen hashes with the Alpha 1 baseline. For each HELP view it samples 15 frames at 75 ms intervals. Both complete cursor phases must match and changes outside the cursor cell fail the test. The log includes the first frame and both observed hashes. Compiler tests still run after a screen mismatch. It excludes the top 30 status rows. It then compiles the original example with the source and caller in all four RAM and Archive combinations. A second input covers every byte value and inserts whitespace between digits. The runner compares the compiled bytes without executing the generated test data. R denotes RAM and A denotes Archive, in source then caller order.

## Naming and layout

Use lowercase filenames and four spaces for instructions. Use lowerCamelCase with a subsystem prefix for routines and state. For example, `panelReadKey` handles input, `panelSelectedRow` tracks the active option and `panelDrawingRow` is the current rendering target. Keep short branch labels local to a routine. Constants use UPPER_SNAKE_CASE. Generated labels begin with `asset`. Keep TI symbols, upstream credits, saved AppVar names, record signatures and program names intact.

Before renaming symbols, save a copy of a verified build. After the change, run `make clean && make verify` and compare the build with the saved copy. Check the generator when changing an asset name.

## Settings timing

Use `bash tests/emu/settings.sh /path/to/YuzuCE /path/to/settings.state` with a private settings snapshot on the first row. The timing test uses its own snapshot, separate from the home snapshot used by the BASIC call test. [Recorded results](../tests/results/beta1/timing.txt) include all three starting phases.

## Regenerate artwork only when editing the UI

Use Python 3 with Pillow. Set these environment variables to local font files before running `make art`.

- `DISPLAY_FONT` — Space Grotesk Bold
- `LATIN_FONT` — Lato Bold
- `ARROW_FONT` — DejaVu Sans Bold

The Beta 1 artwork was generated with Pillow 13.0.0 and FreeType 2.14.3. Different rasterizers or versions of the fonts may change the generated bytes. Run `make` again after regenerating. A deliberate artwork change will make the comparison with the preview checksum fail.

## Host and optional tests

**Host tests** — `make test` runs nine tests for the read-only [program inspector](../tools/inspect8xp.py), including TI file lengths, checksums, markers and program references. [The image check](../tools/check_image.py) also parses the assembled app length, entry, data boundaries and relocation records. It rejects unordered sites, overlaps and nonblank relocation sites. Neither host check executes eZ80 code.

With both inputs set, `make test YUZUCE=/path/to/YuzuCE STATE=/path/to/active.state` also runs the BASIC, catalog, compiler and error suites. The other tests below need different starting states.

**On-screen sample** — `make probe` assembles [tests/probe.asm](../tests/probe.asm) into `build/YZPROBE.8xp`. With direct launch enabled, select YZPROBE in PRGM and run it. Press any key after the message appears.

<p align="center">
  <img width="45%" src="media/restored-b1.png" alt="Beta 1 activation notice">
  <img width="45%" src="media/probe.png" alt="Paradox ASM probe OK">
</p>

**Optional emulator suite** — The [test harness](../tests/emu/basic_calls.c) uses the external YuzuCE adapter for CEmu. It requires a compatible source checkout with `Machine.c`, `Machine.h` and `core/`, a C compiler, Bash, pthreads, and your own saved emulator state. A standalone CEmu installation does not supply that adapter. No emulator state or TI system software is included.

```sh
make emu YUZUCE=/path/to/YuzuCE STATE=/path/to/home.state
```

Start from the English TI-OS 5.8.1.0012 home screen with Paradox active and direct launch on. The state must be free of the nine test programs named in the harness. Each run loads a fresh copy. The suite checks six TI-BASIC call patterns across the four RAM and Archive placements of the caller and target. It checks the probe display, the return to BASIC, the result of 43 and the contents of all nine test programs.

## Release checks

Use a separate lab directory outside the source tree. The [release runner](../tests/emu/release.py) requires all inputs and a new report directory. It shares a temporary scenario executable between processes. Each test boots its own copy of the relevant state.

```sh
make release-test YUZUCE="$YZ" LAB="$LAB" REPORT="$LAB/run-b1" JOBS=4
```

The lab directory must contain the following fixtures, described below.

- `boot.state` (CLEAN), `guideb1.state` (INSTALLED), `activeb1.state` (ACTIVE), `panelb1.state` (PANEL) and `fullb1.state` (FULL).
- Standard `activebase.state` (both hooks enabled, no guide records) and `fullbase.state` (installed but inactive, zero Archive bytes). Start from the same CLEAN guest in each case. Keep the archived installer. The two full snapshots use different packing. For standard, use the smaller installer's byte count with `recovery.prepare` and the same transfer procedure as for FULL.
- OLD_ACTIVE states named `active1.state` for 1.0 and `active3.state` through `active12.state` for Alphas 3 through 12. Use Paradox-UI for Alphas 11 and 12. Include Alpha 11 standard as `oldbase.state` and Alpha 12 standard as `base12.state` with the same defaults as the current standard guest.
- The original `ONBLOCK.8xp` and `YENTRY.8xp` fixtures. The harness checks their hashes before transfer.

The target runs package-check first. The lifecycle suites check active deletion, including the order of hook removal and Flash changes, both standard notices, the UI text and the next key. The removal probe needs an otherwise empty APPS list. A separate timing comparison can use `python3 tests/emu/transitions.py LIBRARY ACTIVE OUTPUT` with a compatible YuzuCE shared library and an active UI guest. It samples the LCD every 5 ms. For the standard edition, use `python3 tests/emu/notice_timing.py LIBRARY ACTIVEBASE OUTPUT` to repeat the ENTER hold measurements. It runs separate standard (base- prefix) and UI suites. Both active images are verified against the relocated bytes of their installer. Each edition has its own upgrade tests, install faults and screens. The UI exercises guide storage, GC and the panel. The toggle is tested without settings writes. The standalone commands below default to Paradox-UI. For a standard scenario use `PARADOX_EDITION=Paradox` with its matching state. Missing fixtures stop the run. A failed suite leaves its log and makes the command fail. See summary.txt and individual logs in REPORT. Use the developer commands below for smaller runs. The native 5.3.0 comparison, physical hardware and supplemental manual checks are outside this target.

## Regressions

Use disposable CEmu Rev M snapshots from the English CE Python OS 5.8.1.0012 lab. The emulator adapter is YuzuCE 0.4.0. The optional live-state checks require Python 3 and Pillow. No ROM or snapshot is bundled.

```sh
make verify YUZUCE="$YZ" STATE="$ACTIVE" CLEAN_STATE="$CLEAN" GUIDE_STATE="$INSTALLED" FULL_STATE="$FULL"
make recovery-test YUZUCE="$YZ" GUIDE_STATE="$INSTALLED" CLEAN_STATE="$CLEAN" FULL_STATE="$FULL"
bash tests/emu/settings.sh "$YZ" "$PANEL" idle
bash tests/emu/settings.sh "$YZ" "$PANEL"
bash tests/emu/scenarios.sh "$YZ" "$OLD_ACTIVE" upgrade
bash tests/emu/scenarios.sh "$YZ" "$ACTIVE" after_return
make examples
bash tests/emu/scenarios.sh "$YZ" "$ACTIVE" demo
```

- ACTIVE is Paradox-UI Beta 1 at home after a fresh guide, with only the stock B marker. Direct launch and APD are on, lowercase is off and brightness is 106. APPS → down selects Paradox. PRGM contains A and PARADOX and no probe. The test creates AALCASE in a temporary guest, where it is the second program.
- INSTALLED is at home after installation, before first activation, with neither slot present. The marker tests create RAM, Archive and unrelated records in separate in-memory guests.
- CLEAN has no Paradox or settings files. It has the same menu layout as the English test image. The low-space test transfers the current installer and padding from scratch.
- FULL has the current archived installer and no marker, immediately before first activation, with zero Archive bytes. The first PF padding record follows eight other entries in the AppVar list. The gc and archive_full cases boot separate copies. On the lab image you can use gc_seed and archive_full_seed with INSTALLED instead. Padding sizes depend on the exact starting image. Do not run archive filling on hardware.
- PANEL is the first settings row before edits. OLD_ACTIVE is an older release with a single archived generation-1 B record or a completion marker from Alpha 7 through 12, default switches and brightness 106.
- The optional recovery cases report SKIPPED for missing inputs. The main test runner invokes these cases when supplied with YUZUCE and STATE. See [this build's evidence](../tests/results/beta1/README.md) for the separate runs.

### Fault tests and optional fixtures

```sh
make fault-test YUZUCE="$YZ" CLEAN_STATE="$CLEAN" STATE="$ACTIVE"
bash tests/emu/scenarios.sh "$YZ" "$CLEAN" conflict
bash tests/emu/scenarios.sh "$YZ" "$ACTIVE" onblock /path/to/ONBLOCK.8xp /path/to/YENTRY.8xp
```

The first command also runs under `make test` with all three arguments. [installer.sh](../tests/emu/installer.sh) compiles a temporary copy of the YuzuCE 0.4.0 serial Flash model with a configurable omitted byte or retained bit at a selected location in the disposable guest. The original emulator and the installer are unchanged. Menu checks use the English lab launcher and its original program order. Use a 4 MiB CE Python guest with no third-party Flash apps for CLEAN. The active fixture also exercises SPI contention. Set CAPTURES to an **absolute** directory to retain the screens. Never run fault or padding tests on a calculator.

The demo check expects all four example names and PXSHOW to be free. It runs ORBIT directly and through RUNORBIT, compiles PXHEX using PXCMP and runs PXSHOW. It compares the rendered pixels below the status bar, checks for a return to home and verifies the original files.

The installer suite drops one byte at each length position and repeats a failure on the low byte (the second write). Separate runs reset the emulator after an error before retrying. A retained bit must produce the stop warning. The tests check the duplicate notice and the complete Flash contents. It also tests nonmatching records and a renamed, inert image as a neighbour. The serial Flash model does not simulate a power cut.

The live runner includes short idle tests, with a separate guide check if GUIDE_STATE is set. The full-duration countdown still uses settings.sh. The OnBlock test checks both fixture hashes before transfer. The guest must use the English PRGM list with visible ASCII program names. The runner navigates by sorted name and verifies the full prgm token and name before pressing ENTER. Supply the archived OnBlock by Matt Waltz and example/YENTRY.8xp from Yuzu AsmHook 1.5 Alpha 1. The two input programs are excluded from this package. The [results](../tests/results/beta1/README.md) distinguish new runs from historical comparisons.

## Settings invariants

- Only the activation guide may call guideCommit. It restores native display mode before a possible OS garbage collection prompt.
- A completed, validated archive in either slot is sufficient. The marker encodes a single event with fixed legacy v1 bytes. No generation comparison is needed. Never overwrite an existing slot. An uncommitted RAM record is removed only during its own failed write, after an exact readback.
- The settings panel applies a row at a time. It has no commit on exit. Reset and disable are explicit multi-switch actions. Display inversion is known only after a successful command during the current visit.
- Only a timer armed by uiReadKey can restore brightness in idleStop. The shortcut does not need a brightness value. No code reloads a stored brightness.


## Supplemental installer checks

The recorded supplemental runs used [install_extra.py](../tests/emu/install_extra.py) with the same temporary test library built by [installer.sh](../tests/emu/installer.sh). To repeat them with the release suites, add the optional flag below. Use only disposable test guests.

```sh
EXTRA_INSTALL_TESTS=1 make release-test YUZUCE="$YZ" LAB="$LAB" REPORT="$LAB/run-b1-extra" JOBS=4
```

The test checks installer removal from RAM and Archive, then leaves each individual programmable length bit set in turn. The comparison covers the entire Flash contents. These checks are recorded separately from the main release suites.
