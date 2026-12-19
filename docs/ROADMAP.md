# Neo/OS development milestones

## 0.1 — Bring-up

- Record the Neo6502pc schematic, exact board revision, memory/bus ownership, pin assignments and timing constraints from primary sources.
- Identify a repeatable cross-build toolchain for W65C02 and RP2040.
- Establish a host-side emulator or test harness. Test native reset, stack, interrupt handling and a small console kernel.
- Document a bounded mailbox protocol for native CPU requests to the RP2040. Implement a mock before accessing physical hardware.
- Build an independently authored minimal boot candidate, with exact toolchain versions, binary sizes and checksums.
- Obtain maintainer approval before the first flash. Keep the factory recovery image offline and separate.

## 0.2 — System services

Console and keyboard, launcher, read-only storage browsing, file metadata
and bounded preview, hexadecimal calculator, RAM notes, memory monitor
and basic diagnostics now implemented in the 0.2 RAM candidate.
Physical tests, write-safe storage, allocation and a native program loader
remain next milestones. Test with disposable images and synthetic data.

## 0.3 — Interactive environment

Native LCD graphics and a keyboard-driven nine-tile desktop launcher
are now implemented in the 0.3 RAM candidate with text fallback.
Physical desktop verification, persistent editing, mouse and touch input,
sound, gamepad support and a window system remain future milestones.

## 0.4 — Application development

Document the native ABI, SDK, assembly and C development workflows, application manifests, package management and examples. Evaluate BASIC and Forth implementations and licenses before integration.

## Later milestones

Port TesseraGrid and suitable educational applications from Iago Academy. Evaluate HB Link transport options based on actual hardware support; do not assume onboard Wi-Fi or network connectivity.

## Release gates

Reproducible build; relevant automated tests; documented memory usage; board-specific manifest; verified artifact checksums; owner-approved hardware smoke test and recovery procedure. Do not claim support for untested models or features. No release before owner approval.
