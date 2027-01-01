# Paradox 1.1 Beta 1 test summary

All 54 suites passed on the Beta 1 build in CEmu using the YuzuCE 0.4.0 core, a TI-84 Plus CE Python Rev M guest and English TI-OS 5.8.1.0012. The 24 names beginning with `base-` refer to Paradox. The remaining 30 refer to Paradox-UI.

The suites cover installation, upgrades, switching editions, active removal, low space, ASM calls, CATALOG, HELP, AsmComp, errors and program return. UI checks also cover guide records, live settings, garbage collection and power management. The upgrade inputs were 1.0 and Alphas 3–12, including both editions of Alphas 11 and 12.

These are the results of the original Beta 1 run. The Alpha 12 hardware trial and the historical native TI-OS 5.3 comparison are separate. These tests do not establish compatibility with other OS versions, languages, hardware revisions or real third-party hook combinations.

## Reproducing the checks

Run `make verify` from the [project root](../../../README.md) to build both editions and verify the [installer checksums](../../../SHA256SUMS). See [release checks](../../../docs/DEVELOPMENT.md#release-checks) for the required local emulator fixtures and the full test command.

The [input timing log](timing.txt) is referenced in the development guide. The [CATALOG reference](../catalog-1.1a1.txt) is an older baseline required by the comparison script. Screenshots and other generated logs are omitted from this repository snapshot.

## Original suite results

```text
PASS idle
PASS base-faults
PASS base-tight
PASS base-archive_full
PASS base-switch
PASS switch
PASS faults
PASS conflict
PASS markers
PASS tight
PASS live
PASS errors
PASS catalog
PASS basic
PASS archive_full
PASS gc
PASS onblock
PASS timing
PASS after_return
PASS demo
PASS base-basic
PASS base-catalog
PASS base-onblock
PASS base-errors
PASS base-after_return
PASS base-demo
PASS base-upgrade-1
PASS upgrade-1
PASS base-upgrade-3
PASS upgrade-3
PASS base-upgrade-4
PASS upgrade-4
PASS base-upgrade-5
PASS upgrade-5
PASS base-upgrade-6
PASS upgrade-6
PASS base-upgrade-7
PASS upgrade-7
PASS base-upgrade-8
PASS upgrade-8
PASS base-upgrade-9
PASS upgrade-9
PASS base-upgrade-10
PASS upgrade-10
PASS base-upgrade-11
PASS upgrade-11
PASS base-upgrade-12
PASS upgrade-12
PASS base-upgrade-base
PASS upgrade-base
PASS base-upgrade-base12
PASS upgrade-base12
PASS base-lifecycle
PASS lifecycle
```
