# Neo/OS universal applications

The experimental RAM workstation now has two bundled native 65C02 apps plus shell utilities (see the user guide). NEODESK.BIN adds a 0.3 graphical launcher; NEOAPPS.BIN retains the 0.2 text-first workstation.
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
WASD navigation, Space editing, N step, P Run/Pause, G glider, C clear, R deterministic
random fill, T boundary toggle and Q exit. Generation and population
are displayed in hexadecimal. The graphical frontend uses native Morpheus rectangles and pixel-positioned text on its 320x240 display, with a large 16x16 grid, highlighted cursor, status and control panel. Press V to switch to the console view and back. Only changed cells are redrawn after initial rendering. The application falls back to the console view if a graphics API reports failure. Generation and population remain hexadecimal. P switches between automatic evolution and pause; any other key pauses before acting. Automatic evolution runs at native speed, checking for input between generations.

Qualification (2026-12-13): 17 PILOT cases, 30 cell-by-cell comparisons
across rules and boundary modes, glider evolution, repeat launch,
deterministic seed, bounds, register/stack/zero-page preservation and
existing boot/session checks pass on the py65 mailbox model.

On 2026-12-19 the owner observed the original console build launch and evolve on physical Neo6502pc hardware running Morpheus 1.0.0, after intermittent boot and USB issues. The graphical candidate is instruction/mailbox-model tested; the owner supplied video of the native LCD rendering. Run/Pause and hardware endurance are still pending physical testing. Combined distribution licensing review remains open. Do not flash the bundle.
See apps/NOTICE.md for per-component licenses.
