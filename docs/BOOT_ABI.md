# Bring-up interface

This is a host-tested reset-image prototype, not an RP2040 UF2 and not a loadable Neo6502 application. The current $8000 start address and $0200 state locations are prototype choices. Confirm the physical memory map and reset-vector handling before any hardware integration.

The console transport follows the documented Neo6502 messaging API: $FF00 group, $FF01 function, $FF02 error, $FF04 first parameter. Wait for a previous request to finish, write parameters/function, then trigger the group. Console group 2 functions 1, 6 and 12 implement key polling, output and clear respectively. A bounded wait prevents the native kernel from hanging indefinitely if the hardware service fails.

References: https://neo6502.com/reference/api/ and https://neo6502.com/reference/api-listing/ . See the exact Neo6502pc schematics at https://github.com/OLIMEX/Neo6502pc .

The existing firmware remains unchanged. The long-term goal is an original RP2040 hardware layer compatible with the native kernel; using documented API semantics during bring-up lets us test the OS independently. No upstream source copied into this prototype.

## Build

Install 64tass and Python, create a virtual environment, install requirements-dev.txt, then run make test PYTHON=.venv/bin/python. This tests actual assembled 65C02 instructions against a mock mailbox, not electrical bus timing.
