system.img: bootloader.img game.img
	cat bootloader.img game.img > $@
game.img: game.asm
	nasm game.asm -o $@
bootloader.img: bootloader.asm
	nasm bootloader.asm -o $@
emu: system.img
	qemu-system-i386 -drive file=system.img,format=raw
clean:
	rm bootloader.img game.img system.img
