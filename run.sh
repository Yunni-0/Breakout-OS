rm out.bin out.img main.o main.bin
nasm -f bin boot.s -o out.bin
dd if=out.bin of=out.img bs=512 count=4
gcc -m32 -masm=intel -fno-pie -c -g -O2 -nostdlib -ffreestanding -fstack-protector -mno-sse -o main.o main.c
ld -m elf_i386 --oformat=binary -o main.bin -Ttext=0x8400 -fno-stack-protector -e main  -nostdlib -shared -ffreestanding main.o
dd if=main.bin of=out.img bs=512 seek=4
qemu-system-x86_64 -S -device pvpanic -vga qxl -no-reboot -drive file=out.img,format=raw,if=ide
