# Companion OS scope

Neo/OS and Gizmo OS share a design philosophy, not a hardware-specific binary ABI. Keep portable application logic separate from platform drivers.

- Native W65C02 kernel, command shell, bounded memory and program loader.
- RP2040 services: bus timing, memory, display, USB host, touch/mouse, keyboard/gamepad, audio, FAT storage, UEXT and expansion I/O. Evaluate battery/power monitoring via documented board interface.
- Graphical desktop optimized for small displays; dirty-region updates and measured latency rather than full redraws.
- Native applications: file manager, editor, monitor, calculator, diagnostics, games including TesseraGrid, educational Iago Academy components.
- SDK: stable syscall ABI, assembly and C examples, BASIC/Forth evaluation, reproducible build and package manifests.
- Interoperability: HB Link over supported transports only; networking via suitable external hardware if feasible.
- Long-term FPGA adaptation via the separate HB_Sidi_FPGA project. Keep core interfaces portable and document timing assumptions.

Release gates: host tests, board-specific build, memory and timing budgets, verified recovery image, maintainer-approved flash and hardware test. No automated flashing.
