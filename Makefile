# Adapted from the AsmHook2 Makefile by RoccoLox Programs and Jacobly
# Copyright 2025 - 2026

FASMG ?= fasmg
PYTHON ?= python3
BASE := build/Paradox/PARADOX.8xp
UI := build/Paradox-UI/PARADOX.8xp
APPS := $(BASE) $(UI)
SOURCES := $(wildcard src/*.asm src/*.inc src/*/*.asm src/*/*.inc include/*.inc)

.PHONY: all prot verify test art probe emu examples clean
.PHONY: paradox paradox-ui
all prot: paradox paradox-ui
paradox: $(BASE)
paradox-ui: $(UI)

build:
	mkdir -p $@

$(APPS): $(SOURCES) Makefile
	mkdir -p $(@D)
	$(FASMG) $(if $(filter $(UI),$@),-i 'PARADOX_UI := 1') src/main.asm $@

host-test: $(APPS)
	$(PYTHON) -B tools/test_compat.py
	$(PYTHON) -B tools/check_image.py $(BASE)
	$(PYTHON) -B tools/check_image.py $(UI)

test: host-test
ifdef YUZUCE
ifdef STATE
	$(MAKE) emu catalog-test
	bash tests/emu/scenarios.sh "$(YUZUCE)" "$(STATE)" demo
	bash tests/emu/scenarios.sh "$(YUZUCE)" "$(STATE)" errors
	bash tests/emu/live.sh "$(YUZUCE)" "$(STATE)" "$(GUIDE_STATE)"
	$(MAKE) recovery-test
ifdef CLEAN_STATE
	$(MAKE) fault-test
else
	@echo "SKIPPED fault-test (requires CLEAN_STATE)"
endif
else
	@echo "No STATE supplied. Emulator tests skipped."
endif
else
	@echo "Host checks only. Supply YUZUCE and STATE to run the active-home suites."
endif

verify: $(APPS) test
	sha256sum -c SHA256SUMS
	$(PYTHON) -B tools/inspect8xp.py $(BASE)
	$(PYTHON) -B tools/inspect8xp.py $(UI)
	@echo "Paradox matches the preview checksum."

art:
	$(PYTHON) -B tools/intro.py

probe: | build
	$(FASMG) tests/probe.asm build/YZPROBE.8xp

emu:
	bash tests/emu/basic_calls.sh "$(YUZUCE)" "$(STATE)" 1

examples:
	FASMG="$(FASMG)" bash examples/build.sh

clean:
	$(PYTHON) -B tools/distribution.py --clean-legacy
	rm -f $(APPS) build/YZPROBE.8xp examples/ORBIT.8xp examples/RUNORBIT.8xp examples/PXHEX.8xp examples/PXCMP.8xp examples/orbit.bin

.PHONY: catalog-test
catalog-test: examples
	bash tests/emu/catalog.sh "$(YUZUCE)" "$(STATE)"

# Extra fixtures are independent of the active-home snapshot.
.PHONY: recovery-test
recovery-test: $(APPS)
	@set -e; run_case() { \
	  if [ -n "$(YUZUCE)" ] && [ -n "$$2" ]; then \
	    bash tests/emu/scenarios.sh "$(YUZUCE)" "$$2" "$$1"; \
	  else echo "SKIPPED $$1 (requires YUZUCE and $$3)"; fi; \
	}; \
	run_case preferences "$(GUIDE_STATE)" GUIDE_STATE; \
	run_case tight_seed "$(CLEAN_STATE)" CLEAN_STATE; \
	run_case archive_full "$(FULL_STATE)" FULL_STATE; \
	run_case gc "$(FULL_STATE)" FULL_STATE

.PHONY: fault-test
fault-test: $(APPS)
	bash tests/emu/installer.sh "$(YUZUCE)" "$(CLEAN_STATE)" "$(STATE)" "$(CAPTURES)"

.PHONY: host-test package-check release-test
package-check: host-test examples
	sha256sum -c SHA256SUMS
	$(PYTHON) -B tools/distribution.py

# Unlike the optional developer suites, the release run requires all fixtures.
release-test: package-check
	$(PYTHON) -B tests/emu/release.py "$(YUZUCE)" "$(LAB)" "$(REPORT)" --jobs "$(or $(JOBS),2)"
