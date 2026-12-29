# Using Paradox 1.0

[Back to Paradox](../README.md) · [Installation](../README.md#installation) · [Removal](../README.md#saved-settings-and-removal)

## ASM examples

The optional examples are available as [source code](../examples). Follow the [build instructions](DEVELOPMENT.md#build-the-examples) to generate the `.8xp` files in the `build/` folder. After [installing Paradox](../README.md#installation), transfer only the examples you want to try. Check the names first so you don’t overwrite your own programs. Leave **Run ASM directly** on for the direct launch and TI-BASIC examples.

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

The right recording shows lowercase input. Turn on **Lowercase input**, save with **CLEAR**, then press **ALPHA** twice before a letter key. Try typing inside quotation marks to display a string.

## Settings and About

<p align="center">
  <img width="31%" src="media/settings.png" alt="Default switches">
  <img width="31%" src="media/brightness.png" alt="Brightness set to 128">
  <img width="31%" src="media/about.png" alt="About Paradox 1.0 and replay option">
</p>

The first two switches start off. **Auto power off** and **Run ASM directly** start on. Press **ENTER**, **←** or **→** to toggle a switch. The highlight moves with **↑** and **↓**.

**Brightness** starts at the current system level. A tap changes it by one. If the display becomes too dark while adjusting it, hold **→** on the brightness row. TI-OS may later change the backlight. Opening Paradox reapplies your saved setting. Some emulators do not display inversion or backlight changes.

**Restore defaults** resets the four switches and keeps brightness and introduction progress. Confirm with **ENTER** and press **CLEAR** to save.

**About Paradox** includes credits and a link to the author. Press **ENTER** there to replay the guide without the countdown. Press **CLEAR** to leave the replay.

## Turning Paradox on and off

<p align="center">
  <img width="47%" src="media/active.gif" alt="Reopening Paradox after disabling it">
  <img width="47%" src="media/disable.gif" alt="Confirming Disable Paradox and returning quietly to the home screen">
</p>

After the first setup, activation shows a short animation. **ASM Restored** is an activation notice. It does not clear RAM. Select **Disable Paradox** and confirm to save your preferences and return to the home screen. Leave the app closed to keep it disabled.

## Where your settings live

Press **2nd**, then **+** to open **MEM**. Choose **2:Mem Management/Delete**. Scroll to **B:AppVars** and press **ENTER**.

<p align="center">
  <img width="47%" src="media/appvars.png" alt="The two Paradox preference records, marked with archive stars">
</p>

Look for **YUZUCFGA** and **YUZUCFGB**. The asterisk marks an archived entry. Keep these files archived. Paradox keeps the original YuzuHook file names for compatibility. If you still use that app, deleting these records can also remove its preferences. Keep only one app active at a time.

Each time settings change, Paradox saves to the alternate slot. It loads the newest valid archived copy on the next launch. Seeing just one file after the first save is normal. To back up your preferences, copy both entries if present.

- **After clearing RAM**, open Paradox manually once. A saved, completed introduction stays completed.
- **For a fresh start**, disable Paradox, then use **DEL** on each of its two AppVars and confirm **Yes**. Open Paradox again to repeat setup. The app can stay installed.
- **For a full uninstall**, follow the [removal checklist](../README.md#saved-settings-and-removal). Removing the installer alone leaves the installed app and preferences in place.
- **If saving fails**, check free Archive space and the two file names. Back up existing data before removing anything. An Archive erase or full memory reset also erases preferences and can remove unrelated data.

All images on this page are recordings or LCD captures from the CEmu core. The brightness example uses a saved setting of 128.
