# Depencencies
 * NASM
 * make
 * standard posix utilities
 * qemu (optional, only used for emulation)
# Build Instructions
Simply run `make`.
If you want you can also switch to branch [`ugly`](https://git.sr.ht/~xalfer/gameoflife/tree/ugly) and compile that version.
The code itself is way worse but the resulting binary takes up just one sector
which means that it's directly bootable, no bootloader needed.
# Running
If you want to emulate run `make emu`, otherwise flash `system.img` onto 
a storage device and boot off it (this method supports only x86 systems).
# Controls
 * Use WASD to move around the cursor.
 * Use U to change the cell state.
 * Use I to advance the game.
 * Use J to clear the board.
