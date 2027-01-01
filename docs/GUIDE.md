# Using Paradox 1.1 Beta 1

[Back to Paradox](../README.md) · [Installation](../README.md#installation) · [Removal](../README.md#guide-record-and-removal)

## ASM examples

After [installing Beta 1](../README.md#installation), transfer only the desired examples from the ZIP’s [examples](../examples) folder. If building from source, run `make examples`. The GIFs show the 1.0 workflow. The current status screens are shown in the README. Settings and About screenshots show Paradox-UI Beta 1. Check the names first so you don’t overwrite your own programs. Paradox always allows direct launch while active. On Paradox-UI, leave **Run ASM directly** on for the direct launch and TI-BASIC examples.

### Two ways to launch ORBIT

<p align="center">
  <img width="48%" src="media/orbit.gif" alt="Running prgmORBIT directly">
  <img width="48%" src="media/explicit.gif" alt="Choosing Asm( in CATALOG and running Asm(prgmORBIT)">
</p>

Transfer `ORBIT.8xp`. On the left, **PRGM → ORBIT → ENTER → ENTER** runs the program directly. On the right, **2nd → 0** opens **CATALOG**. Select `Asm(`, insert `prgmORBIT` from **PRGM**, close the parenthesis and press **ENTER**. Both paths draw the same curve. Once it finishes, press a key to return.

For command help, highlight an ASM command in **CATALOG** and press **+**. Use the arrow keys to browse the entries.

### Call ASM from TI-BASIC

<p align="center">
  <img width="60%" src="media/basic.gif" alt="RUNORBIT displays BEFORE ASM, draws ORBIT, then displays BACK IN BASIC">
</p>

Transfer `RUNORBIT.8xp` and `ORBIT.8xp`. Run **RUNORBIT**, then press **ENTER** at the pause. Press a key after the drawing finishes. The last line confirms that control returned to TI-BASIC.

```text
Disp "BEFORE ASM"
Pause
prgmORBIT
Disp "BACK IN BASIC"
```

### Compile a program on the calculator

<p align="center">
  <img width="60%" src="media/compiler.gif" alt="Editing PXHEX, compiling it with PXCMP and running the generated PXSHOW program">
</p>

1. Transfer `PXHEX.8xp` and `PXCMP.8xp`. Make sure the name **PXSHOW** is free.
2. Open **PRGM → EDIT → PXHEX** to see the `Asm84CEPrgm` header and hex digits. Exit with **2nd → MODE**.
3. Run **PXCMP**. Its single line, `AsmComp(prgmPXHEX,prgmPXSHOW)`, creates **PXSHOW** on the calculator.
4. Run **PXSHOW** from **PRGM**. It prints **ASM** and waits for a key.

To clean up, remove only the example programs you transferred and the **PXSHOW** you created under **2nd → + (MEM) → 2:Mem Management/Delete → 7:Prgm**. The examples are independent of your Paradox settings.

[Example sources](../examples/programs.asm) · [Build the examples](DEVELOPMENT.md#build-the-examples)

## From the home screen

<p align="center">
  <img width="47%" src="media/launch.gif" alt="Running prgmYZPROBE directly and returning to the home screen">
  <img width="47%" src="media/lower.gif" alt="Typing and displaying the lowercase string paradox">
</p>

The left recording shows the [sample ASM program](../tests/probe.asm) after selecting it in **PRGM**. Press **ENTER** to run it and any key to return. The sample is optional and separate from the installer.

The right recording shows lowercase input on the UI edition. Turn on **Lowercase input**, exit with **CLEAR**, then press **ALPHA** twice before a letter key. Try typing inside quotation marks to display a string.

## Settings and About

The rest of this guide applies to Paradox-UI. With standard Paradox, open APPS → Paradox once to enable it and again to disable it. A brief notice shows the new state. The next key goes to the home screen, or you can wait for automatic return.

<p align="center">
  <img width="31%" src="media/panel-b1.png" alt="Live settings">
  <img width="31%" src="media/edited-b1.png" alt="Lowercase enabled with direct launch and automatic power off disabled">
  <img width="31%" src="media/about-b1.png" alt="About Paradox 1.1b1 and replay option">
</p>

Move with **↑** and **↓**. Press **ENTER** to toggle a switch, **←** to turn it off or **→** to turn it on. Changes apply immediately. **CLEAR** closes the panel.

**Invert colors** shows a dash on entry. Paradox cannot reliably query the LCD. Use the arrows for an explicit choice. The first **ENTER** requests inversion. After a successful command, the row shows that choice until you close Settings. No inversion command is sent just by opening or closing the panel.

**Lowercase input** and **Auto power off** follow TI-OS. If you change either outside Paradox, the next visit shows that change. **Run ASM directly** reflects the active parser. After reactivation, direct launch starts on.

**Brightness** starts at the current backlight level. Tap an arrow for one step or hold it to adjust faster. If the screen becomes too dark, hold **→** on that row. TI-OS can change brightness later. The emulator may not show the physical effect of backlight or inversion changes.

When **Auto power off** is on, an idle panel or guide can power down. **2nd** then **ON** requests power off even with the timer disabled. After waking, dismiss any TI-OS tip and reopen Paradox.

**Restore defaults** resets the four switches, keeping brightness and introduction progress. Confirm with **ENTER**.

**About Paradox** includes credits and a link to the author. Press **ENTER** there to replay the guide without the countdown. Press **CLEAR** to leave the replay. Replaying never writes a marker.

## Turning Paradox on and off

<p align="center">
  <img width="47%" src="media/restored-b1.png" alt="Reopening Paradox after disabling it">
  <img width="47%" src="media/about-b1.png" alt="About and tutorial replay">
</p>

After completing the introduction, activation shows a short animation. **ASM Restored** does not clear RAM. Select **Disable Paradox** and confirm to turn off inversion and lowercase, enable automatic power off and release Paradox. Leave the app closed to keep it disabled. If the LCD was busy, Paradox warns that colors may still be inverted. The hooks are already inactive. See [troubleshooting](../README.md#troubleshooting).

## Introduction marker

An archived, valid v1 or v2 record with a completed guide in **YUZUCFGA** or **YUZUCFGB** is enough. Older brightness and switch values are ignored. Existing RAM files are never treated as committed records. Both old names are reserved if occupied.

If no completion marker exists, finishing the guide tries to create one in an unused slot. If TI-OS asks **Garbage Collect?**, choose Yes to continue or No to cancel. A failed attempt can cause the guide to appear again next time. You can still use Settings even with a full Archive.

See the [removal checklist](../README.md#guide-record-and-removal). All images here are captures from the CEmu core.

