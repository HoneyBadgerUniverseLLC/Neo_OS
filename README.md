# Neo/OS

An independent operating system project for the Olimex Neo6502pc, developed as part of Honey Badger Universe LLC.

This is an early-stage hobby project. The goal is to write a native W65C02 operating environment with an RP2040 hardware-services layer, rather than just rename an existing operating system.

## Target hardware

- W65C02 at 6.25 MHz
- RP2040 coprocessor (memory and peripheral services)
- Built-in LCD and touch panel, USB host peripherals, audio and expansion connectors

## Direction

Start with a documented hardware abstraction, an independently authored native kernel and shell, and a reproducible test environment. Add storage, graphics, input, sound, a native application SDK and package management incrementally. TesseraGrid, Iago Academy and HB Link are future integration targets, subject to hardware constraints.

The original firmware has been backed up and verified privately. No replacement firmware has been installed. There is no Neo/OS release or hardware-qualified build yet.

## References

- [Olimex Neo6502pc](https://www.olimex.com/Products/Retro-Computers/Neo6502pc/open-source-hardware)
- [Neo6502 documentation](https://neo6502.com/)
- [Olimex hardware repository](https://github.com/OLIMEX/Neo6502)

Neo/OS is an independent project and is not affiliated with Olimex. Respect upstream licenses and attribution; do not include private firmware backups in this repository.

## Native kernel prototype

The first W65C02 reset-image prototype builds with 64tass and runs in a host-side CPU emulator. It includes a boot banner, keyboard polling, help/version/clear commands, and bounded mailbox error handling. This is not an installable firmware image.

See [bring-up notes](docs/BOOT_ABI.md) and [companion OS scope](docs/COMPANION_SCOPE.md).

```sh
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements-dev.txt
make test PYTHON=.venv/bin/python
```

A separate RAM-resident shell is available for controlled hardware bring-up. See [RAM bring-up](docs/RAM_BRINGUP.md) for the build, test and non-flashing procedure. Physical testing remains pending.
