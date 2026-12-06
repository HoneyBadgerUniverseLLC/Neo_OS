ASM ?= 64tass
PYTHON ?= python3
.PHONY: all test clean
all: build/kernel.bin build/NEOOS.BIN
build/kernel.bin: kernel/boot.asm
	mkdir -p build
	$(ASM) -c -b -o $@ -L build/kernel.lst -l build/kernel.labels $<
build/NEOOS.BIN: kernel/session.asm
	mkdir -p build
	$(ASM) -c -a -b -o $@ -L build/session.lst $<
test: all
	$(PYTHON) tests/test_boot.py
	$(PYTHON) tests/test_session.py
clean:
	rm -rf build
