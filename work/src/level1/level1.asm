; Build: nasm level1.asm -o level1.com
; Level 1:
; - enter protected mode
; - load TSS
; - transfer from ring 0 to ring 3
; - use a call gate back into ring 0
; - jump into LDT-local code

%include "pm.inc"

org 0100h
    jmp LABEL_BEGIN

[SECTION .gdt]
LABEL_GDT:
LABEL_DESC_NULL:       Descriptor 0, 0, 0
LABEL_DESC_NORMAL:     Descriptor 0, 0FFFFh, DA_DRW
LABEL_DESC_CODE32:     Descriptor 0, SegCode32Len - 1, DA_C + DA_32
LABEL_DESC_CODE16:     Descriptor 0, Code16Len - 1, DA_C
LABEL_DESC_CODE_DEST:  Descriptor 0, SegCodeDestLen - 1, DA_C + DA_32
LABEL_DESC_CODE_RING3: Descriptor 0, SegCodeRing3Len - 1, DA_C + DA_32 + DA_DPL3
LABEL_DESC_DATA:       Descriptor 0, DataLen - 1, DA_DRW
LABEL_DESC_STACK0:     Descriptor 0, TopOfStack0, DA_DRWA + DA_32
LABEL_DESC_STACK3:     Descriptor 0, TopOfStack3, DA_DRWA + DA_32 + DA_DPL3
LABEL_DESC_LDT:        Descriptor 0, LDTLen - 1, DA_LDT
LABEL_DESC_TSS:        Descriptor 0, TSSLen - 1, DA_386TSS
LABEL_DESC_VIDEO:      Descriptor 0B8000h, 0FFFFh, DA_DRW + DA_DPL3
LABEL_CALL_GATE_TEST:  Gate SelectorCodeDest, 0, 0, DA_386CGate + DA_DPL3

GdtLen              equ $ - LABEL_GDT
GdtPtr              dw GdtLen - 1
                    dd 0

SelectorNormal          equ LABEL_DESC_NORMAL     - LABEL_GDT
SelectorCode32          equ LABEL_DESC_CODE32     - LABEL_GDT
SelectorCode16          equ LABEL_DESC_CODE16     - LABEL_GDT
SelectorCodeDest        equ LABEL_DESC_CODE_DEST  - LABEL_GDT
SelectorCodeRing3       equ LABEL_DESC_CODE_RING3 - LABEL_GDT + SA_RPL3
SelectorData            equ LABEL_DESC_DATA       - LABEL_GDT
SelectorStack0          equ LABEL_DESC_STACK0     - LABEL_GDT
SelectorStack3          equ LABEL_DESC_STACK3     - LABEL_GDT + SA_RPL3
SelectorLDT             equ LABEL_DESC_LDT        - LABEL_GDT
SelectorTSS             equ LABEL_DESC_TSS        - LABEL_GDT
SelectorVideo           equ LABEL_DESC_VIDEO      - LABEL_GDT
SelectorCallGateTest    equ LABEL_CALL_GATE_TEST  - LABEL_GDT + SA_RPL3

[SECTION .data1]
ALIGN 32
[BITS 32]
LABEL_DATA:
SPValueInRealMode  dw 0
szPMMessage        db "Level 1: protected mode", 0
szRing3Message     db "Ring3 -> CallGate", 0
szGateMessage      db "Back in Ring0", 0
szLDTMessage       db "LDT local code", 0
PMMessageOffset    equ szPMMessage    - $$
Ring3Offset        equ szRing3Message - $$
GateOffset         equ szGateMessage  - $$
LDTOffset          equ szLDTMessage   - $$
DataLen            equ $ - LABEL_DATA

[SECTION .gs0]
ALIGN 32
[BITS 32]
LABEL_STACK0:
    times 512 db 0
TopOfStack0        equ $ - LABEL_STACK0 - 1

[SECTION .gs3]
ALIGN 32
[BITS 32]
LABEL_STACK3:
    times 512 db 0
TopOfStack3        equ $ - LABEL_STACK3 - 1

[SECTION .tss]
ALIGN 32
[BITS 32]
LABEL_TSS:
    dd 0
    dd TopOfStack0
    dd SelectorStack0
    dd 0
    dd 0
    dd 0
    dd 0
    dd 0
    dd 0
    dd 0
    dd 0
    dd 0
    dd 0
    dd 0
    dd 0
    dd 0
    dd 0
    dd 0
    dd 0
    dd 0
    dd 0
    dd 0
    dd 0
    dd 0
    dd 0
    dd 0
    dw 0
    dw $ - LABEL_TSS + 2
    db 0FFh
TSSLen              equ $ - LABEL_TSS

[SECTION .s16]
[BITS 16]
LABEL_BEGIN:
    mov ax, cs
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0100h

    mov [LABEL_GO_BACK_TO_REAL + 3], ax
    mov [SPValueInRealMode], sp

    mov ax, cs
    movzx eax, ax
    shl eax, 4

    mov ebx, eax
    add ebx, LABEL_SEG_CODE16
    mov word [LABEL_DESC_CODE16 + 2], bx
    shr ebx, 16
    mov byte [LABEL_DESC_CODE16 + 4], bl
    mov byte [LABEL_DESC_CODE16 + 7], bh

    mov ebx, eax
    add ebx, LABEL_SEG_CODE32
    mov word [LABEL_DESC_CODE32 + 2], bx
    shr ebx, 16
    mov byte [LABEL_DESC_CODE32 + 4], bl
    mov byte [LABEL_DESC_CODE32 + 7], bh

    mov ebx, eax
    add ebx, LABEL_SEG_CODE_DEST
    mov word [LABEL_DESC_CODE_DEST + 2], bx
    shr ebx, 16
    mov byte [LABEL_DESC_CODE_DEST + 4], bl
    mov byte [LABEL_DESC_CODE_DEST + 7], bh

    mov ebx, eax
    add ebx, LABEL_CODE_RING3
    mov word [LABEL_DESC_CODE_RING3 + 2], bx
    shr ebx, 16
    mov byte [LABEL_DESC_CODE_RING3 + 4], bl
    mov byte [LABEL_DESC_CODE_RING3 + 7], bh

    xor eax, eax
    mov ax, ds
    shl eax, 4

    mov ebx, eax
    add ebx, LABEL_DATA
    mov word [LABEL_DESC_DATA + 2], bx
    shr ebx, 16
    mov byte [LABEL_DESC_DATA + 4], bl
    mov byte [LABEL_DESC_DATA + 7], bh

    mov ebx, eax
    add ebx, LABEL_STACK0
    mov word [LABEL_DESC_STACK0 + 2], bx
    shr ebx, 16
    mov byte [LABEL_DESC_STACK0 + 4], bl
    mov byte [LABEL_DESC_STACK0 + 7], bh

    mov ebx, eax
    add ebx, LABEL_STACK3
    mov word [LABEL_DESC_STACK3 + 2], bx
    shr ebx, 16
    mov byte [LABEL_DESC_STACK3 + 4], bl
    mov byte [LABEL_DESC_STACK3 + 7], bh

    mov ebx, eax
    add ebx, LABEL_LDT
    mov word [LABEL_DESC_LDT + 2], bx
    shr ebx, 16
    mov byte [LABEL_DESC_LDT + 4], bl
    mov byte [LABEL_DESC_LDT + 7], bh

    mov ebx, eax
    add ebx, LABEL_TSS
    mov word [LABEL_DESC_TSS + 2], bx
    shr ebx, 16
    mov byte [LABEL_DESC_TSS + 4], bl
    mov byte [LABEL_DESC_TSS + 7], bh

    mov ebx, eax
    add ebx, LABEL_CODE_A
    mov word [LABEL_LDT_DESC_CODEA + 2], bx
    shr ebx, 16
    mov byte [LABEL_LDT_DESC_CODEA + 4], bl
    mov byte [LABEL_LDT_DESC_CODEA + 7], bh

    mov ebx, eax
    add ebx, LABEL_GDT
    mov dword [GdtPtr + 2], ebx

    lgdt [GdtPtr]
    cli

    in al, 92h
    or al, 00000010b
    out 92h, al

    mov eax, cr0
    or eax, 1
    mov cr0, eax

    jmp dword SelectorCode32:0

LABEL_REAL_ENTRY:
    mov ax, cs
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, [SPValueInRealMode]

    in al, 92h
    and al, 11111101b
    out 92h, al

    sti
    mov ax, 4C00h
    int 21h

[SECTION .s32]
[BITS 32]
LABEL_SEG_CODE32:
    mov ax, SelectorData
    mov ds, ax
    mov es, ax
    mov ax, SelectorVideo
    mov gs, ax
    mov ax, SelectorStack0
    mov ss, ax
    mov esp, TopOfStack0

    mov edi, (80 * 8 + 0) * 2
    mov esi, PMMessageOffset
    call DispString

    mov ax, SelectorTSS
    ltr ax

    push dword SelectorStack3
    push dword TopOfStack3
    push dword SelectorCodeRing3
    push dword 0
    retf

DispString:
    mov ah, 0Ch
.next:
    lodsb
    test al, al
    jz .done
    mov [gs:edi], ax
    add edi, 2
    jmp .next
.done:
    ret

SegCode32Len         equ $ - LABEL_SEG_CODE32

[SECTION .sdest]
[BITS 32]
LABEL_SEG_CODE_DEST:
    mov ax, SelectorVideo
    mov gs, ax
    mov edi, (80 * 10 + 0) * 2
    mov esi, GateOffset
    call DispString

    mov ax, SelectorLDT
    lldt ax
    jmp SelectorLDTCodeA:0

SegCodeDestLen       equ $ - LABEL_SEG_CODE_DEST

[SECTION .s16code]
ALIGN 32
[BITS 16]
LABEL_SEG_CODE16:
    mov ax, SelectorNormal
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax

    mov eax, cr0
    and eax, 0FFFFFFFEh
    mov cr0, eax
    jmp short .pm_off

.pm_off:
    nop

LABEL_GO_BACK_TO_REAL:
    jmp 0:LABEL_REAL_ENTRY

Code16Len           equ $ - LABEL_SEG_CODE16

[SECTION .ldt]
ALIGN 32
LABEL_LDT:
LABEL_LDT_DESC_CODEA:    Descriptor 0, CodeALen - 1, DA_C + DA_32

LDTLen                  equ $ - LABEL_LDT
SelectorLDTCodeA        equ LABEL_LDT_DESC_CODEA - LABEL_LDT + SA_TIL

[SECTION .la]
ALIGN 32
[BITS 32]
LABEL_CODE_A:
    mov ax, SelectorVideo
    mov gs, ax
    mov edi, (80 * 12 + 0) * 2
    mov esi, LDTOffset
    call DispString

    jmp SelectorCode16:0

CodeALen            equ $ - LABEL_CODE_A

[SECTION .ring3]
ALIGN 32
[BITS 32]
LABEL_CODE_RING3:
    mov ax, SelectorVideo
    mov gs, ax
    mov edi, (80 * 9 + 0) * 2
    mov esi, Ring3Offset
    call DispString

    call SelectorCallGateTest:0
    jmp $

SegCodeRing3Len     equ $ - LABEL_CODE_RING3
