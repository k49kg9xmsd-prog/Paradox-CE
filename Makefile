# Adapted from the AsmHook2 Makefile by RoccoLox Programs and Jacobly
# Copyright 2025 - 2026

FASMG ?= fasmg
PYTHON ?= python3
APP := build/PARADOX.8xp
SOURCES := $(wildcard src/*.asm include/*.inc)

.PHONY: all prot verify test art probe emu clean
all prot: $(APP)

build:
	mkdir -p $@

$(APP): $(SOURCES) | build
	$(FASMG) src/main.asm $@

test:
	$(PYTHON) -B tools/test_compat.py

verify: $(APP) test
	cmp download/PARADOX.8xp $(APP)
	$(PYTHON) -B tools/inspect8xp.py $(APP)
	@echo "Paradox 1.0 matches the packaged installer."

art:
	$(PYTHON) -B tools/intro.py

probe: | build
	$(FASMG) tests/probe.asm build/YZPROBE.8xp

emu:
	bash tests/emu/basic_calls.sh "$(YUZUCE)" "$(STATE)" 1

clean:
	rm -f $(APP) build/YZPROBE.8xp
