<p align="center">
  <img src="docs/media/paradox.svg" width="100%" alt="Paradox 1.0 for TI-84 Plus CE Python — What if ASM had never been removed?">
</p>

<p align="center">
  <strong><a href="download/PARADOX.8xp?raw=true">Download Paradox 1.0</a></strong> &nbsp; · &nbsp;
  <a href="#installation">Installation</a> &nbsp; · &nbsp;
  <a href="#saved-settings-and-removal">Saved settings &amp; removal</a> &nbsp; · &nbsp;
  <a href="docs/DEVELOPMENT.md">Build from source</a>
</p>

Remember picking a game from **PRGM** and pressing **ENTER**? Paradox brings that shortcut back to the TI-84 Plus CE Python. Launch compatible ASM programs straight from the familiar program menu.

<p align="center">
  <img src="docs/media/intro.gif" width="48%" alt="Four-page first launch ending with ASM Restored">
  <img src="docs/media/settings.gif" width="48%" alt="Turning on lowercase input, adjusting brightness and opening About">
  <br>
  <sub>First launch &nbsp; · &nbsp; Settings and About &nbsp; · &nbsp; Recorded in CEmu at 320 × 240</sub>
</p>

## Make the calculator yours

- **Run ASM directly.** Select a compatible program in **PRGM**, then press **ENTER** to run it. Direct launch is on by default.
- **Type lowercase letters.** Enable lowercase input, then try **ALPHA → ALPHA → MATH** on the home screen to type `a`.
- **Adjust the display.** Turn on inverted colors or use **← / →** to adjust brightness from 0 to 255. Hold a key for larger changes.
- **Choose when to power down.** Automatic power off starts enabled. If you switch it off, remember to turn off the calculator yourself.

## Installation

**Before you start** — Back up your calculator. The installer needs an existing CE environment that can run ASM programs. Only run programs you trust. Some older programs can crash or cause data loss.

1. Transfer [PARADOX.8xp](download/PARADOX.8xp) to the calculator. If another copy of the app is installed, follow the [replacement instructions](#saved-settings-and-removal) first.
2. Run **PARADOX** in your ASM environment. After installation, press **ENTER**, then **CLEAR** to keep the installer.
3. Open **APPS → Paradox**. Press **ENTER** to continue or **←** to go back. On the warning page, wait three seconds and press **ENTER** to acknowledge it.
4. Choose **Enjoy!** The screen goes black for about a second, then shows **ASM Restored**. You can start typing right away.

Open **APPS → Paradox** again to change settings. Use **↑ / ↓** to move, **ENTER** to select and **CLEAR** to save and exit. See the [illustrated guide](docs/GUIDE.md) for more examples.

## Saved settings and removal

Paradox saves your switches, brightness and first-launch progress in two archived AppVars named **`YUZUCFGA`** and **`YUZUCFGB`**. It alternates between them, so you may see only one. After a RAM clear, open **APPS → Paradox** once to reapply your preferences.

<p align="center">
  <img src="docs/media/memory.png" width="45%" alt="Memory Management menu with B:AppVars selected">
  <img src="docs/media/appvars.png" width="45%" alt="Archived YUZUCFGA and YUZUCFGB at the bottom of the AppVars list">
</p>

- **Pause** — In settings, choose **Disable Paradox** and confirm with **ENTER**. Opening Paradox again reactivates it.
- **Replace the app** — Disable it first. In **2nd → + (MEM) → 2:Mem Management/Delete**, choose **A:Apps** and delete only **Paradox**. Keep both AppVars, then run the installer again.
- **Remove everything** — Disable and remove the app as above. In **B:AppVars**, highlight **YUZUCFGA** and **YUZUCFGB** one at a time, press **DEL** and confirm **Yes** for each one present. Under **7:Prgm**, delete **PARADOX** if you kept the installer. Leave unrelated files alone.

Deleting both AppVars removes all saved preferences and brings back the introduction on the next activation. Deleting just one can bring back older settings. [More about backups and resets](docs/GUIDE.md#where-your-settings-live).

## Compatibility

Tested in the CEmu core with English TI-OS **5.8.1.0012** on an emulated **Rev M TI-84 Plus CE Python**. Physical hardware and other OS versions remain unverified. Display effects and timing can vary.

[Build and test notes](docs/DEVELOPMENT.md) · [SHA-256](SHA256SUMS) · [Source](src/main.asm)

---

Created by [Tim_Lin](https://www.cemetech.net/users/Tim_Lin). Based on [AsmHook2](https://github.com/RoccoLoxPrograms/AsmHook2) by RoccoLox Programs and Jacobly. [Credits and notices](THIRD_PARTY.md).
