global _start

org 0x7C00

bits 16
_start:
    mov ah, 0
    mov al, 0x13
    int 0x10

    mov ah, 0x2
    mov al, 0x20
    mov ch, 0x0
    mov cl, 0x2
    mov dh, 0x0
    mov bx, 0x0000
    mov es, bx
    mov bx, 0x7E00
    int 0x13

    call check_A20

    cmp ax,1
    jne set_A20
    lgdt [GDT_PTR]
    cli
    mov eax, cr0
    or eax,1
    mov cr0, eax
    jmp CODE_SEG:init

check_A20:
    pushf
    push di
    push si
    push ds
    push es

    cli

    xor ax,ax
    mov es,ax

    not ax
    mov ds,ax

    mov si,0x0500
    mov di,0x0510

    mov al,[es:si]
    push ax

    mov al,[ds:di]
    push ax

    mov byte [es:si],0x00
    mov byte [ds:di],0xFF

    cmp byte [es:si],0x00

    pop ax
    mov [ds:di],al

    pop ax
    mov [es:si],al

    mov ax,1
    je check_A20_exit

    mov ax,0

check_A20_exit:
    sti
    pop es
    pop ds
    pop si
    pop di
    popf

    ret

set_A20:
    mov ax,0x2403
    int 0x15

bits 32
init:
    mov al, 0x11
    out 0x20, al
    out 0xA0, al
  
    mov al, 0x20
    out 0x21, al
    mov al, 0x28
    out 0xA1, al

    mov al, 0x04
    out 0x21, al
    mov al, 0x02
    out 0xA1, al

    mov al, 0x01
    out 0x21, al
    out 0xA1, al
  
    mov ax, 0xAD
    out 0x64, al
    mov al, 0xA7
    out 0x64, al
  
    in al, 0x60

    mov al, 0x20  
    out 0x64, al
 
    waitForConfigInput:
        in al, 0x64
        bt ax, 0
        jnc waitForConfigInput
    
    in al, 0x60
    and al, 0b00000100
    or al, 0b01010011
    mov bl, al
    
    mov al, 0x60
    out 0x64, al
       
    mov al, bl
    out 0x60, al
    
    this:
    
    mov al, 0xAE
    out 0x64, al

    mov eax, DATA_SEG
    mov ds, eax
    mov ss, eax
    mov es, eax
    mov fs, eax
    mov gs, eax

    mov ebp, 0xF0000
    mov esp, ebp
    
    xor eax, eax
    xor ebx, ebx
    xor ecx, ecx
    xor edx, edx
  
    jmp main
  
main:
    xor eax, eax

    mov ax, 0x80
    out 0x224, ax
    mov ax, 0x02
    out 0x225, ax

    lea eax, [handleKeyboard]
    mov word [IDT.keyboardAddressLo], ax
    and eax, 0xFFFF0000
    shr eax, 16
    mov word [IDT.keyboardAddressHi], ax

    lidt [IDT_PTR]
    sti

    push ebp
    mov ebp, esp

    push keystates
    push API_AUDIO_BUFFER
    push RELOAD_BUFFER
    call 0x8400
    add esp, 4
    pop ebp

;print:
    ;xor eax, eax
    ;mov al, byte [edi]
    ;mov ah, 0b00001111
    ;mov word [esi], ax

    ;inc edi
    ;add esi, 2
    ;inc ebx
    ;cmp ebx, len
    ;jl print

loop:
    jmp loop

keystates: times 58 db 0
  
GDT:
.sdt_null:
db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00

.sd_code:
db 0xff, 0xff
db 0x00, 0x00, 0x00
db 0b10011010
db 0b11001111
db 0x00

.sd_data:
db 0xff, 0xff
db 0x00, 0x00, 0x00
db 0b10010010
db 0b11001111
db 0x00

.gdt_end:

CODE_SEG equ GDT.sd_code - GDT
DATA_SEG equ GDT.sd_data - GDT

GDT_PTR:
dw GDT.gdt_end - GDT - 1
dd GDT

string db "Hello World!", 0
len equ $ - string

times 510 - ($-$$) db 0
dw 0xAA55

%macro handler 1
handle%1:
    pusha

    mov esi, 0xB8000
    mov al, %1
    add al, 0x30
    mov ah, 0b00001111
    mov word [esi], ax
    mov al, 0x20
    out 0x20, al

    popa
    iretd
%endmacro

handler 0
handler 1
handler 2
handler 3
handler 4
handler 5
handler 6
handler 7
handler 8
handler 9
handler 10
handler 11
handler 12
handler 13
handler 14
handler 16
handler 17
handler 18
handler 19
handler 20
handler 21
handler 22
handler 23
handler 24
handler 25
handler 26
handler 27
handler 28
handler 29
handler 30
handler 31
handler 32
handler 33
handler 34
handler 35
handler 36
handler 37

%macro exceptiongate 1
dw (handle%1)
dw CODE_SEG
db 0
db 0b11001110
dw 0
%endmacro

handleKeyboard:
    pusha

    xor eax, eax
    xor ebx, ebx
    cli

    readStatus:
        in al, 0x60
        cmp al, 0xFA
        ja exit
        cmp al, 0x80
        ja released

        pressed:
            lea ebx, [keystates]
            add ebx, eax
            mov byte [ebx], 1
            jmp exit

        released:
            sub al, 0x80
            lea ebx, [keystates]
            add ebx, eax
            mov byte [ebx], 0

        exit:
            mov al, 0x20
            out 0x20, al

            sti

            popa
            iretd

handleSoundBlaster:
    pusha

    xor eax, eax

    mov ecx, 128
    mov esi, API_AUDIO_BUFFER
    mov edi, INTERNAL_AUDIO_BUFFER
    rep movs

    mov [RELOAD_BUFFER], 1

    popa


IDT:
exceptiongate 0
exceptiongate 1
exceptiongate 2
exceptiongate 3
exceptiongate 4
exceptiongate 5
exceptiongate 6
exceptiongate 7
exceptiongate 8
exceptiongate 9
exceptiongate 10
exceptiongate 11
exceptiongate 12
exceptiongate 13
exceptiongate 14
exceptiongate 16
exceptiongate 17
exceptiongate 18
exceptiongate 19
exceptiongate 20
exceptiongate 21
exceptiongate 22
exceptiongate 23
exceptiongate 24
exceptiongate 25
exceptiongate 26
exceptiongate 27
exceptiongate 28
exceptiongate 29
exceptiongate 30
exceptiongate 31
exceptiongate 32

.keyboardAddressLo: dw handleKeyboard
dw CODE_SEG
db 0
db 0b11001110
.keyboardAddressHi: dw 0

exceptiongate 34
exceptiongate 36
exceptiongate 37

.keyboardAddressLo: dw handleKeyboard
dw CODE_SEG
db 0
db 0b11001110
.keyboardAddressHi: dw 0

.idt_end:

IDT_PTR:
dw IDT.idt_end - IDT
dd IDT

INTERNAL_AUDIO_BUFFER:
db 0 times 128

API_AUDIO_BUFFER:
db 0 times 128

RELOAD_BUFFER:
db 1
