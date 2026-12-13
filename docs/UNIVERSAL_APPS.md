# Neo/OS universal applications

The experimental RAM session now has two bundled native 65C02 apps.
P launches HB PILOT; T launches TesseraGrid. Each returns to NEO> on
exit; Q or Escape at NEO> returns to the BASIC caller.

Build: make test (requires 64tass and py65). The original NEOOS.BIN
remains the minimal session. NEOAPPS.BIN is the extended RAM bundle,
not firmware, with the shell at 0x8000, PILOT at 0x9000, and TesseraGrid
at 0xb000. The build checks slot bounds. All application state is RAM
only; no filesystem writes or firmware flash are implemented.

PILOT implements the portable 24-line dialect with arithmetic,
strings, comparisons, subroutines, random numbers and bounded runs.
Use /RUN, /LIST, /NEW, /DROP, /QUIT.

TesseraGrid provides a 16x16 grid, Life/HighLife/Seeds (H cycles rules),
WASD navigation, Space editing, N step, G glider, C clear, R deterministic
random fill, T boundary toggle and Q exit. Generation and population
are displayed in hexadecimal. The current frontend is console-based.

Qualification (2026-12-13): 17 PILOT cases, 30 cell-by-cell comparisons
across rules and boundary modes, glider evolution, repeat launch,
deterministic seed, bounds, register/stack/zero-page preservation and
existing boot/session checks pass on the py65 mailbox model.

Physical compatibility, native graphics, storage loading and combined
distribution licensing review remain open. Do not flash the bundle.
See apps/NOTICE.md for per-component licenses.
