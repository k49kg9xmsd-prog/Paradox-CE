# Adapted from the AsmHook2 Makefile by RoccoLox Programs and Jacobly
# Copyright 2025 - 2026

FASMG ?= fasmg
PYTHON ?= python3
APP := build/PARADOX.8xp
SOURCES := $(wildcard src/*.asm include/*.inc)

.PHONY: all prot verify test art probe emu examples clean
all prot: $(APP)

build:
	mkdir -p $@

$(APP): $(SOURCES) | build
	$(FASMG) src/main.asm $@

test:
	$(PYTHON) -B tools/test_compat.py

verify: $(APP) test
	sha256sum -c SHA256SUMS
	$(PYTHON) -B tools/inspect8xp.py $(APP)
	@echo "Paradox 1.0 matches the release checksum."

art:
	$(PYTHON) -B tools/intro.py

probe: | build
	$(FASMG) tests/probe.asm build/YZPROBE.8xp

emu:
	bash tests/emu/basic_calls.sh "$(YUZUCE)" "$(STATE)" 1

examples: | build
	FASMG="$(FASMG)" bash examples/build.sh

clean:
	rm -f $(APP) build/YZPROBE.8xp build/ORBIT.8xp build/RUNORBIT.8xp build/PXHEX.8xp build/PXCMP.8xp build/orbit.bin
