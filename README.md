<p align="center">
  <img src="docs/media/paradox.svg" width="100%" alt="Paradox 1.1 Beta 1 for TI-84 Plus CE Python">
</p>

# Paradox 1.1 Beta 1

**What if ASM had never been removed?** Paradox brings the classic ASM commands back to the TI-84 Plus CE Python. Run a program from PRGM, call ASM from TI-BASIC, or write and compile hexadecimal code on the calculator.

**Beta 1** includes two editions with the same ASM engine. Install only one. Back up your data before installing or switching editions. The installer requires an existing way to run ASM on your calculator.

[Installation](#installation) · [Upgrading](#upgrading-or-switching-editions) · [Examples](docs/GUIDE.md#asm-examples) · [Building](docs/DEVELOPMENT.md) · [Tests](tests/results/beta1/README.md) · [繁體中文](docs/README.zh-TW.md)

## Choose one edition

**Paradox** is a 5,451-byte installer. Open the app once to enable ASM and again to disable it. A brief message confirms the change. There are no settings, animations or saved preferences.

**Paradox-UI** is a 60,398-byte installer. It includes the introduction, animations, settings and About screen. Open the app again for Settings. Only tutorial completion is saved.

Both support direct PRGM launch, TI-BASIC calls, hexadecimal ASM, AsmComp, CATALOG and HELP. Both installers are named `PARADOX.8xp` and both apps appear as **Paradox** in APPS. Keep the edition ZIPs in separate folders.

<p align="center">
  <img src="docs/media/enabled-b1.png" width="31%" alt="Paradox activation message">
  <img src="docs/media/restored-b1.png" width="31%" alt="Paradox-UI after activation">
  <img src="docs/media/panel-b1.png" width="31%" alt="Live settings">
</p>

## Installation

1. If an earlier copy is installed, follow [Upgrading](#upgrading-or-switching-editions) first. Keep a backup of your files and your previous installer.
2. Extract either `Paradox-1.1-Beta1.zip` or `Paradox-UI-1.1-Beta1.zip`. Transfer the single `PARADOX.8xp` at the top of that folder. The four programs in `examples/` are optional. From source, [build](docs/DEVELOPMENT.md) and use `build/Paradox/` or `build/Paradox-UI/`.
3. Run **PARADOX** using your existing ASM environment. After a successful install, press **ENTER**, then **CLEAR** to keep the installer.
4. Open **APPS → Paradox**. In Paradox-UI, follow the guide if prompted and choose **Enjoy!** after the countdown. Look for **1.1b1**.
5. Open **2nd → 0 (CATALOG)** and check for `Asm(`, `AsmComp(` and `Asm84CEPrgm`. On standard Paradox, opening the app again turns it off.

## Upgrading or switching editions

Follow these steps for a working installation. After a failed install, follow [Troubleshooting](#troubleshooting) first. All versions use the same app name. Back up both settings AppVars if present. Keep them archived.

1. Disable the installed edition. For standard Paradox, check CATALOG first. If the commands are present, open Paradox once to disable it. For Paradox-UI or earlier versions, choose **Disable Paradox** and confirm. Resolve any warnings before continuing. If the app state is unclear, stop before deleting anything.
2. Open **2nd → + (MEM) → 2:Mem Management/Delete → A:Apps** and remove only **Paradox**. Under **7:Prgm**, remove the old **PARADOX** installer if present. Keep **YUZUCFGA** and **YUZUCFGB**.
3. Follow installation steps 2–5. Check your preferences before making changes. If you need to roll back, disable and remove Beta 1 the same way and reinstall the previous version from your backup.

In Paradox-UI, an archived completion record from either previous slot skips the guide. Old settings are never imported, replaced or deleted. Disable Paradox before removing or moving apps. On the tested OS, deleting the active app from MEM cleared its two hooks but left live changes to lowercase and auto power off in place.

## Troubleshooting

- **No clear app space** means the installer declined the write. On a clean guest, check Archive space and fragmentation. If an earlier installation failed, restore your backup. A different or incomplete image can also cause this warning.
- **App verification failed** means the installer stopped before writing the length. It leaves the affected area alone. Restore your clean emulator snapshot.
- **App length check failed** means the unwritten positions still appear blank. In a disposable emulator session, retry with the exact same installer. If this repeats, restore a clean snapshot.
- **App length invalid** or **Invalid app list** means you should stop and restore a backup. Do not run or delete an entry after a failed write, even if it appears in APPS.
- **Paradox already listed** reports only what TI-OS found. For a working copy, follow the upgrade steps above. After a write error or suspected power loss, restore your backup.
- **LCD busy** (Paradox-UI) after disabling means Paradox is inactive, but inversion may still be on. Once the LCD is available, reopen Paradox, enter Settings and press **←** on Invert colors. Disable again if needed.
- **Hook in use** identifies the first occupied slot. Paradox releases its own callbacks and stays inactive. Close or disable the competing feature before reopening Paradox.

## Using ASM

- Select **ORBIT** in PRGM and press **ENTER** twice to run it with direct launch enabled. Press a key to return.
- Open **2nd → 0 (CATALOG)** for `Asm(`, `AsmComp(` and `Asm84CEPrgm`. Press **+** on a command for HELP.
- Try **RUNORBIT** to see a BASIC caller resume, or use **PXHEX** with **PXCMP** to compile on the calculator. See [the example guide](docs/GUIDE.md).
- The program-specific OnBlock handling was removed in Alpha 3. In the tested loops, OnBlock blocked ON during arithmetic but not while polling `getKey`. Code relying on the earlier special wait can behave differently.

## Guide record and removal

Standard Paradox never reads, creates or deletes either guide record. The following guide and settings behavior applies only to Paradox-UI.

Paradox-UI uses **YUZUCFGB** or **YUZUCFGA** for a one-time guide marker. It prefers an empty B slot, then an empty A. Existing files stay untouched. The eight-byte marker uses the original v1 format and fixed compatibility values. It contains no brightness field. No current switch choice is copied to it.

- **Guide not saved** means completion could not be recorded. Check Archive space and both names. You may continue using Paradox. If you saw this message, the guide can return on the next activation.
- **Disable Paradox** releases the app's callbacks, resets lowercase and auto power off, and requests normal colors. Brightness stays at the current level.
- **Uninstall** by following upgrade steps 1–2. You may leave the marker in Archive. Back up your data before removing any files and check ownership, as earlier Yuzu versions also used those names.

## Compatibility and feedback

All 54 suites passed. The [regression suite](tests/results/beta1/README.md) uses the CEmu core with English TI-OS 5.8.1.0012 on an emulated TI-84 Plus CE Python Rev M. The author tested Alpha 12 on Rev AC. Beta 1 has not been tested on that physical unit. Other OS versions, languages, the TI-83 Premium CE and third-party hook combinations remain unverified.

Please report the edition, calculator model, hardware revision, OS version, language and steps to reproduce the problem in [Issues](https://github.com/k49kg9xmsd-prog/Paradox-CE/issues). Include other active utilities. Please omit ROMs and emulator states.

[Changes since 1.0](CHANGELOG.md) · [Credits and notices](THIRD_PARTY.md)

Created by [Tim_Lin](https://www.cemetech.net/users/Tim_Lin). Based on [AsmHook2](https://github.com/RoccoLoxPrograms/AsmHook2) by RoccoLox Programs and Jacobly.
