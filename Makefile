ASM ?= 64tass
PYTHON ?= python3
.PHONY: all test clean
all: build/kernel.bin
build/kernel.bin: kernel/boot.asm
	mkdir -p build
	$(ASM) -c -b -o $@ -L build/kernel.lst -l build/kernel.labels $<
test: all
	$(PYTHON) tests/test_boot.py
clean:
	rm -rf build
