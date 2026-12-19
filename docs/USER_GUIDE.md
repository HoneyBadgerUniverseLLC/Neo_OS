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

## Graphical desktop (0.3 development candidate)

Use the same three BASIC commands with NEODESK.BIN:

    clear $8000
    load "NEODESK.BIN",$8000
    sys $8000

The desktop starts automatically with nine tiles. Use arrow keys or Tab
to move the blue selection border and Enter to open. Letter shortcuts
(F, P, T, A, N, M, X) launch the corresponding tools immediately. X
waits for a key after diagnostics. Quit an application to return to
the desktop. Esc or L opens the text shell; B returns to the desktop.
H, D, I and C from the desktop switch to the text shell to keep their
output visible. Q or the Exit to BASIC tile returns to BASIC; no OS
firmware is changed. Graphics errors fall back to the text shell.
Individual workstation tools remain text-based, except for TesseraGrid.
Mouse/touch, windows and multitasking are not implemented.

## Workstation utilities (0.2 development candidate)

The extended build shows its launcher at startup. Press a single letter:

| Key | Utility | How to use |
| --- | --- | --- |
| F | Files | D lists files, J changes directory (use .. to go up), S displays file size and attributes in hex, V previews up to 128 bytes of a file, Q returns. |
| A | Hex calculator | Type an expression such as FF+10 or ABCD&FF, then Enter. Operands are 1-4 hex digits without spaces; +, -, *, &, vertical bar and ^ are supported. Results wrap at 16 bits. Blank Enter or Escape exits. |
| N | Notes | A adds a line, L lists notes, D drops the last line, Q returns. Up to 16 lines of 48 characters, retained while the shell session runs. |
| M | Memory monitor | Enter four hex digits from 8000 through BFF0, for example 9000. Displays the next 16 bytes read-only; blank Enter exits. |
| X | Diagnostics | Displays timer ticks and console dimensions in hex and tests a dedicated 32-byte RAM scratch region. |
| P | HB PILOT | Native programming environment. |
| T | TesseraGrid | Native graphics, rules, editing, single-step and P Run/Pause. |

Text entry accepts printable ASCII and Backspace; Escape cancels a prompt.
Lines longer than 48 characters are rejected, not silently used as paths.
File previews sanitize nonprintable data other than CR/LF; they are not
full-screen editors. Files are never created, overwritten or deleted.
Changing directory changes the firmware's current working directory;
use J with an appropriate path to return. Start from a fresh BASIC session
with no files already open. Notes are not saved to USB.

The 0.2 development build is tested against a model, including channel
collision, read/close failure, missing/empty/oversize files, random
calculator cases and memory bounds. Physical qualification is pending.

## What Neo/OS is useful for today

Investigating 6502 assembly, how a mailbox separates CPU and peripheral
services, and experimenting with a small language and cellular automata.
Persistent file editing, standalone RP2040 firmware and production installation are not available.

If the payload will not load, check that BASIC reserved the RAM region,
the filename and device are correct, and the installed firmware's API
matches. Preserve the original firmware and report the exact version and
steps. Do not guess a different memory address or flash a raw BIN.

See the [technical guide](TECHNICAL_GUIDE.md), [roadmap](ROADMAP.md) and
[companion scope](COMPANION_SCOPE.md) for internals and future milestones.
