# Neo/OS User Guide

Neo/OS is an early native W65C02 environment for the Olimex Neo6502pc.
The interesting part is exploring a different OS and programming tools
on a 6502 while leaving the original BASIC/firmware intact. It is not
an installer or a replacement RP2040 firmware. Host-model tests have passed. The owner confirmed the original RAM shell and console TesseraGrid running on the Neo6502pc on 2026-12-19; the owner also supplied video showing the graphical candidate running. Run/Pause still requires physical testing.

## Start on a computer, not with flashing

Install the 64tass assembler and Python, create a virtual environment
and install requirements-dev.txt. From the repository root:

    python3 -m venv .venv
    .venv/bin/pip install -r requirements-dev.txt
    make test PYTHON=.venv/bin/python

This assembles and tests real 65C02 instructions against simulated
mailbox hardware. It creates build/NEOOS.BIN (minimal session) and,
in the extended build, NEOAPPS.BIN. They are raw RAM payloads, not UF2
images. See [RAM bring-up](RAM_BRINGUP.md) and [universal apps](UNIVERSAL_APPS.md).

## Reversible physical experiment (not yet qualified)

Only attempt this on hardware after checking the exact Neo6502pc and its
installed firmware, saving BASIC work, and accepting the development
risk. Use a spare FAT32 USB stick and copy NEOOS.BIN as a regular file,
not to an RP2040 bootloader volume. Power down, select RUN, boot the
normal firmware, insert the stick, and use its BASIC prompt:

    clear $8000
    load "NEOOS.BIN",$8000
    sys $8000

Stop if any command fails; do not flash or overwrite the firmware.
These commands are the documented trial, not a validated physical
installation. Q or Escape returns to BASIC from NEO>. If necessary
restore the normal session with a power cycle after saving work.
H shows help, I requests firmware version, D lists the directory,
and C clears the display. There are no storage writes.

## Try the bundled applications

The extended NEOAPPS.BIN is another RAM-only candidate, qualified in
the instruction/mailbox model. Use the extended bundle in place of
the minimal payload only when its slot/firmware compatibility is
verified. From NEO>, P opens HB PILOT and T opens TesseraGrid.

In PILOT, type small source lines and use /RUN to execute,
/LIST to review, /NEW to start over and /QUIT to return. The portable
dialect has just 24 source lines and bounded strings/integers. It is
suited to small teaching programs, not desktop application compatibility.

In TesseraGrid, WASD moves the cursor, Space toggles a cell, G loads a
glider, N advances one generation, P toggles automatic Run/Pause (any other key pauses before acting), H cycles Life/HighLife/Seeds, T
toggles boundary behavior, and Q exits. Generation and population
are hexadecimal. Press V to switch between graphical and console views. The 16x16 grid defaults to native graphics: try a glider, step it
several times and compare wrapped and fixed edges. All state is in RAM;
nothing is saved when you go back to BASIC or power off.

## What Neo/OS is useful for today

Investigating 6502 assembly, how a mailbox separates CPU and peripheral
services, and experimenting with a small language and cellular automata.
General-purpose file editing, standalone RP2040
firmware and production installation are not available.

If the payload will not load, check that BASIC reserved the RAM region,
the filename and device are correct, and the installed firmware's API
matches. Preserve the original firmware and report the exact version and
steps. Do not guess a different memory address or flash a raw BIN.

See the [technical guide](TECHNICAL_GUIDE.md), [roadmap](ROADMAP.md) and
[companion scope](COMPANION_SCOPE.md) for internals and future milestones.
