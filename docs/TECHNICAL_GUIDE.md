# Neo/OS Technical Guide

Neo/OS investigates an independent W65C02 OS and, eventually, original
RP2040 hardware services for the Olimex Neo6502pc. This guide separates
the implemented RAM session from the host-only reset-image prototype.
The [user guide](USER_GUIDE.md) describes the experiment.

## Host model and build contracts

The active assembly is in kernel/, applications in apps/, build tools
and instruction/mailbox model tests in tools/ and tests/. Use 64tass,
Python and the pinned dependencies in requirements-dev.txt:

    python3 -m venv .venv
    .venv/bin/pip install -r requirements-dev.txt
    make test PYTHON=.venv/bin/python

The model executes assembled W65C02 instructions and simulates the
documented Neo6502 messaging API. This establishes instruction semantics
and register/stack preservation, not electrical timing or a particular
installed firmware revision. Check errors and exact built artifact names.

## Reset prototype versus RAM-session ABI

The host-only reset prototype uses provisional $8000 entry, $0200
state locations. It is not a loadable application or RP2040 UF2.
The RAM session is linked at $8000 and leaves reset vectors untouched,
preserves CPU registers/stack and keeps state private. Its return
path goes back to the existing BASIC caller on Q/Escape. Existing
firmware supplies hardware services; independence is a long-term goal.

| Address | Mailbox purpose |
| --- | --- |
| $FF00 | Group/trigger |
| $FF01 | Function |
| $FF02 | Error |
| $FF04 onward | Parameters |

Wait for a prior request to complete; write parameters and function,
then trigger the group. The console uses group 2 functions 1, 6 and 12
for key polling, output and clear. Bounded waits avoid indefinite hang
on a failed service. The [boot ABI](BOOT_ABI.md) documents the upstream
API references and prototype choices; confirm board memory and reset
behavior before hardware integration. Do not treat all memory under
$FC00 as available while BASIC holds allocations.

## Application slots

The minimal build emits NEOOS.BIN; NEOAPPS.BIN combines the shell at
$8000, PILOT at $9000 and TesseraGrid at $B000 with checked slot bounds.
The 0.2 extended shell implements a bounded read-only USB file browser:
group 3 functions 1, 4, 5, 8, 15 and 16; channel 7 is used only after
successful read-only open and never closed after a failed open. File
reads request at most 128 bytes into a private buffer; lengths are
validated and errors suppress preview. The implementation follows
the Morpheus v1.0.0 group3_fileio.inc and filesystem.h API definitions.
No persistent writes or external native program loader are implemented.
Diagnostics use system timer (1,1) and screen size (2,9); the scratch RAM
test touches only 32 dedicated bytes. Memory monitor reads only
16-byte blocks contained in $8000-$BFFF, reserved by BASIC CLEAR $8000.
The shell uses 3,752 bytes of its 4,096-byte slot, including buffers.
The 0.2 full bundle is 15,213 bytes ($8000-$BB6C inclusive).
NEODESK.BIN is a separate 0.3 desktop payload, 18,330 bytes
($8000-$C799). The extended desktop shell is 3,942 bytes; the desktop
module is linked at $C000 (1,946 bytes). PILOT and TesseraGrid still
occupy their original slots; the bundle tool bounds them explicitly.
The desktop uses Morpheus group 5 color, rectangle and text services and
group 2 input/clear/cursor services. Each navigation action redraws only
the old and new selection borders, and app teardown redraws the desktop.
The module returns a single ASCII command to the resident shell;
no application slots or zero page are used by the launcher. On a graphics
error it clears the screen and returns carry set to the shell. All app
state, text fallback and register/stack preservation remain model-tested.
Arrow codes and palette were checked against the upstream v1.0.0
firmware and documented console codes. Physical LCD and keyboard testing
are pending.
Applications preserve caller registers, stack and zero page according
to the documented contract. PILOT's portable 24-line dialect includes
arithmetic, short strings, subroutines and bounded runs; TesseraGrid
uses a 16x16 grid with three rules and fixed/wrapping boundaries.
[Universal app notes](UNIVERSAL_APPS.md) record the 17 PILOT cases,
30 cell-by-cell comparisons and additional lifecycle checks.

## Hardware and safety boundaries

The [RAM bring-up](RAM_BRINGUP.md) procedure relies on reserving high
memory using the existing BASIC CLEAR command before LOAD/SYS.
Use a fresh BASIC session and spare USB medium. It is not an image
for the Pico bootloader. Physical testing, native graphics, storage
loading and firmware replacement remain separate gates. Keep original
firmware and a recovery path. Report exact board/firmware, payload hash,
observed prompt and return behavior; never infer physical results
from the emulator. The [roadmap](ROADMAP.md) and [companion scope](COMPANION_SCOPE.md)
explain the relationship to Gizmo/OS and planned independent services.

Original kernel/shell code is GPLv3; independently authored TesseraGrid
source and the other applications retain their component terms as
recorded in [apps/NOTICE.md](../apps/NOTICE.md). Do not assume common
licensing or compatible binary ABIs across the OS family.

Desktop 0.3.1: physical 0.3 launch was observed on Dec 19. Solid text
forced black background pixels, hiding dark tile labels. The fix selects
transparent graphics text for both label groups; a model regression checks
all 21 glyph strings are sent with fill disabled. Physical recheck pending.
