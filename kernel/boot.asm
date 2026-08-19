[org 0x7c00]
KERNEL_OFFSET equ 0x1000

start:
    mov [BOOT_DRIVE], dl
    mov bp, 0x9000
    mov sp, bp

    ; 1. Ativa o Modo VBE Gráfico (Ex: 1024x768x32 bpp ou 800x600x32)
    ; O modo 0x4118 (ou 0x118 com LFB ativo no bit 14 -> 0x4118) ativa VBE com Linear Framebuffer
    mov ax, 0x4F02
    mov bx, 0x4118
    int 0x10
    cmp ax, 0x004F      ; Verifica se a BIOS aceitou o comando VBE
    jne vbe_fallback

vbe_fallback:
    ; 2. Carrega os setores do Kernel em C do disco para RAM (0x1000)
    call load_kernel

    ; 3. Transição para Modo Protegido (32-bit)
    cli
    lgdt [gdt_descriptor]
    mov eax, cr0
    or eax, 0x1
    mov cr0, eax
    jmp CODE_SEG:init_pm

[bits 16]
load_kernel:
    mov bx, KERNEL_OFFSET
    mov dh, 30          ; Lê 30 setores para dar espaço ao Kernel e drivers
    mov ah, 0x02
    mov al, dh
    mov ch, 0x00
    mov dh, 0x00
    mov cl, 0x02
    mov dl, [BOOT_DRIVE]
    int 0x13
    ret

[bits 32]
init_pm:
    mov ax, DATA_SEG
    mov ds, ax
    mov ss, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ebp, 0x90000
    mov esp, ebp

    call KERNEL_OFFSET
    jmp $

gdt_start:
    gdt_null: dd 0x0, 0x0
    gdt_code: dw 0xffff, 0x0, db 0x0, db 10011010b, db 11001111b, db 0x0
    gdt_data: dw 0xffff, 0x0, db 0x0, db 10010010b, db 11001111b, db 0x0
gdt_end:

gdt_descriptor:
    dw gdt_end - gdt_start - 1
    dd gdt_start

CODE_SEG equ gdt_code - gdt_start
DATA_SEG equ gdt_data - gdt_start
BOOT_DRIVE: db 0

times 510-($-$$) db 0
dw 0xaa55
