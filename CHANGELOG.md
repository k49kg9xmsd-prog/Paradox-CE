# Paradox 1.1 Beta 1

This is the first public beta build of 1.1. Alphas 1–12 were development builds. The calculator displays **1.1b1**.

## Changes since 1.0

- Choose a small toggle app or the original interface with Settings and About. Both editions share the same ASM, TI-BASIC, AsmComp, CATALOG, HELP and error handling code.
- Check available app space, verify installation writes and warn about occupied hook slots. Back up first. An interrupted Flash write can still require recovery.
- In Paradox-UI, read lowercase and automatic power off from TI-OS on entry. Brightness starts at the current level. Only tutorial completion is saved. Existing YUZUCFGA and YUZUCFGB files are preserved.
- Use the common execution path for all ASM programs. OnBlock no longer has a special delay. A program containing only an ASM header returns INVALID.
- Improve CATALOG navigation and error handling. Put the four optional examples in their own folder.

## Changes since Alpha 12

The runtime code is unchanged. The version string and its generated UI artwork now read **1.1b1**. The two installers were rebuilt, the documentation was updated and the test matrix now includes upgrades from both Alpha 12 editions.

See [installation and compatibility](README.md) and [test records](tests/results/beta1/README.md).
