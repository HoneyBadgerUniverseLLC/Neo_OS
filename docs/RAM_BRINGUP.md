# RAM-resident hardware bring-up

This native development session is an intermediate step toward an independent OS. It relies on the existing RP2040 firmware's documented mailbox and is not a replacement firmware.

Build with make test PYTHON=.venv/bin/python. The artifact build/NEOOS.BIN is a raw W65C02 payload linked at $8000, not a UF2. The separate reset-image prototype remains host-only. The session preserves CPU registers and stack, uses private RAM for state, does not modify reset vectors, and returns with Q or Escape.

For a physical test, use a dedicated FAT32 USB stick and a fresh BASIC session with no valuable unsaved program. Copy NEOOS.BIN to the stick on the Mac (not to RPI-RP2). Turn the Neo6502pc off, switch to RUN, and power on normally. Connect the stick to its USB host port. At BASIC, type:

    clear $8000
    load "NEOOS.BIN",$8000
    sys $8000

Stop if a command errors; do not substitute a flash operation. Press H for help, I for firmware version (hex), D for directory listing, C for clear, Q or Escape to return. No storage writes are implemented. The owner must confirm these tests on hardware; the 2024 installed firmware's exact compatibility is not yet verified.

References: https://neo6502.com/reference/api/ , https://neo6502.com/reference/api-listing/ , https://www.neo6502.com/reference/memory/ , https://neo6502.com/reference/basic/ . The documented RAM below $FC00 is usable by native code subject to current BASIC allocations; CLEAR reserves the selected high-memory region. The mailbox is $FF00-$FF0F; the memory-map page has a typographical error in the start address, resolved by the API guide.
