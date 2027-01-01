# Paradox 1.1 Beta 1 test records

[Full run](summary.txt) · [Build log](build.txt) · [Alpha 12 comparison](source-check.txt) · [Reproduction instructions](../../../docs/DEVELOPMENT.md#release-checks)

The test guest is a TI-84 Plus CE Python Rev M running English TI-OS 5.8.1.0012 in the CEmu core from YuzuCE 0.4.0. Each case starts from a disposable snapshot. The runs here use the [Beta 1 binaries](../../../SHA256SUMS). The two active guest images were compared with the relocated payloads from those installers. The author tested Alpha 12 on Rev AC separately. Beta 1 physical behavior remains unverified.

## Reading the logs

All 54 suites passed, 24 for Paradox and 30 for Paradox-UI. The prefix `base-` means Paradox. Other suite names refer to Paradox-UI. A suite can run several cases. Setup traces and supplemental checks are separate from the main suite count.

- [Standard setup](seedbase.txt) and [UI setup](seedb1.txt) start from a clean guest. [About, guide replay and edits](views.txt) use the UI edition.
- [Standard lifecycle](base-lifecycle.txt) and [UI lifecycle](lifecycle.txt) cover active deletion, visible messages and the next key. The [hold sweep](durations.txt) uses four ENTER hold times. The [UI transition](transition.txt) was sampled at 5 ms intervals. A zero duration means no black sample was seen. The version label has an odd ink width, so its nearest pixel center differs by half a pixel from the center of the LCD. The test checks this parity and the full screen crop.
- [Standard installer](base-faults.txt) and [UI installer](faults.txt) include simulated write faults, verification, adjacent data and occupied hook slots. The supplemental [standard](base-extra.txt) and [UI](extra.txt) logs cover RAM and Archive, installer removal choices, and each programmable bit of the length field.
- [Standard](refillb.txt) and [UI](refill.txt) guest preparation each reached zero free Archive bytes. See [standard toggling](base-archive_full.txt), [UI guide storage](archive_full.txt), [garbage collection](gc.txt), [legacy records](markers.txt), [live settings](live.txt), [key timing](timing.txt) and [auto power off](idle.txt).
- The remaining suites cover BASIC callers, CATALOG and HELP, AsmComp, error messages and Goto, program return, examples and OnBlock. Only the CATALOG reference file outside this folder is a historical screen baseline.
- Upgrade inputs include 1.0, Alphas 3–10 and both editions of Alphas 11 and 12. The suffixes `upgrade-base` and `upgrade-base12` identify standard Alpha 11 and 12 as the starting versions. [Standard to UI](switch.txt) and [UI to standard](base-switch.txt) are same-version switches.

The emulator tests do not cover other languages or OS releases, the TI-83 Premium CE, an actual Cesium installation or hardware power loss. The native OS 5.3 comparison was not rerun. No ROM, emulator state or external program fixture is distributed here.
