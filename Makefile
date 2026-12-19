ASM ?= 64tass
PYTHON ?= python3
.PHONY: all test clean
all: build/kernel.bin build/NEOOS.BIN build/NEOAPPS.BIN build/NEODESK.BIN
build/kernel.bin: kernel/boot.asm
	mkdir -p build
	$(ASM) -c -b -o $@ -L build/kernel.lst -l build/kernel.labels $<
build/NEOOS.BIN: kernel/session.asm
	mkdir -p build
	$(ASM) -c -a -b -D WITH_DESKTOP=0 -D WITH_APPS=0 -o $@ -L build/session.lst $<
build/session-apps.bin: kernel/session.asm kernel/workstation.inc
	mkdir -p build
	$(ASM) -c -a -B -b -D WITH_DESKTOP=0 -D WITH_APPS=1 -o $@ $<
build/pilot.bin: apps/pilot.asm apps/console.inc
	mkdir -p build
	$(ASM) -c -a -B -b -o $@ -l build/pilot.labels $<
build/tessera.bin: apps/tessera.asm apps/console.inc apps/graphics.inc
	mkdir -p build
	$(ASM) -c -a -B -b -o $@ -l build/tessera.labels $<
build/NEOAPPS.BIN: build/session-apps.bin build/pilot.bin build/tessera.bin tools/bundle.py
	$(PYTHON) tools/bundle.py
build/session-desktop.bin: kernel/session.asm kernel/workstation.inc
	mkdir -p build
	$(ASM) -c -a -B -b -D WITH_DESKTOP=1 -D WITH_APPS=1 -o $@ $<
build/desktop.bin: apps/desktop.asm apps/console.inc
	mkdir -p build
	$(ASM) -c -a -B -b -o $@ -l build/desktop.labels $<
build/NEODESK.BIN: build/session-desktop.bin build/pilot.bin build/tessera.bin build/desktop.bin tools/bundle.py
	$(PYTHON) tools/bundle.py --desktop
test: all
	$(PYTHON) tests/test_boot.py
	$(PYTHON) tests/test_session.py
	$(PYTHON) tests/test_apps.py
	$(PYTHON) tests/test_desktop.py
clean:
	rm -rf build
