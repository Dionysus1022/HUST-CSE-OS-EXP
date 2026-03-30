; Build: nasm level2.asm -o level2.com
; Level 2:
; - set up two page directories / page tables
; - run task A under page set 1
; - switch to task B under page set 2
; - return to real mode

%include "pm.inc"

PageDirBase1    equ 200000h
PageTabBase1    equ 201000h
PageDirBase2    equ 202000h
PageTabBase2    equ 203000h

org 0100h
    jmp LABEL_BEGIN

[SECTION .gdt]
LABEL_GDT:
LABEL_DESC_NULL:         Descriptor 0, 0, 0
LABEL_DESC_NORMAL:       Descriptor 0, 0FFFFh, DA_DRW
LABEL_DESC_PD1:          Descriptor PageDirBase1, 4095, DA_DRW
LABEL_DESC_PT1:          Descriptor PageTabBase1, 4095, DA_DRW
LABEL_DESC_PD2:          Descriptor PageDirBase2, 4095, DA_DRW
LABEL_DESC_PT2:          Descriptor PageTabBase2, 4095, DA_DRW
LABEL_DESC_CODE32:       Descriptor 0, SegCode32Len - 1, DA_C + DA_32
LABEL_DESC_CODE16:       Descriptor 0, Code16Len - 1, DA_C
LABEL_DESC_DATA:         Descriptor 0, DataLen - 1, DA_DRW
LABEL_DESC_STACK0:       Descriptor 0, TopOfStack0, DA_DRWA + DA_32
LABEL_DESC_TASKA:        Descriptor 0, TaskALen - 1, DA_C + DA_32 + DA_DPL3
LABEL_DESC_TASKB:        Descriptor 0, TaskBLen - 1, DA_C + DA_32 + DA_DPL3
LABEL_DESC_STACKA:       Descriptor 0, TopOfStackA, DA_DRWA + DA_32 + DA_DPL3
LABEL_DESC_STACKB:       Descriptor 0, TopOfStackB, DA_DRWA + DA_32 + DA_DPL3
LABEL_DESC_TSS:          Descriptor 0, TSSLen - 1, DA_386TSS
LABEL_DESC_VIDEO:        Descriptor 0B8000h, 0FFFFh, DA_DRW + DA_DPL3
LABEL_GATE_SWITCH:       Gate SelectorCode32, GateSwitchToTaskB, 0, DA_386CGate + DA_DPL3
LABEL_GATE_EXIT:         Gate SelectorCode32, GateExitToReal, 0, DA_386CGate + DA_DPL3

GdtLen                  equ $ - LABEL_GDT
GdtPtr                  dw GdtLen - 1
                        dd 0

SelectorNormal          equ LABEL_DESC_NORMAL      - LABEL_GDT
SelectorPD1             equ LABEL_DESC_PD1         - LABEL_GDT
SelectorPT1             equ LABEL_DESC_PT1         - LABEL_GDT
SelectorPD2             equ LABEL_DESC_PD2         - LABEL_GDT
SelectorPT2             equ LABEL_DESC_PT2         - LABEL_GDT
SelectorCode32          equ LABEL_DESC_CODE32      - LABEL_GDT
SelectorCode16          equ LABEL_DESC_CODE16      - LABEL_GDT
SelectorData            equ LABEL_DESC_DATA        - LABEL_GDT
SelectorStack0          equ LABEL_DESC_STACK0      - LABEL_GDT
SelectorTaskA           equ LABEL_DESC_TASKA       - LABEL_GDT + SA_RPL3
SelectorTaskB           equ LABEL_DESC_TASKB       - LABEL_GDT + SA_RPL3
SelectorStackA          equ LABEL_DESC_STACKA      - LABEL_GDT + SA_RPL3
SelectorStackB          equ LABEL_DESC_STACKB      - LABEL_GDT + SA_RPL3
SelectorTSS             equ LABEL_DESC_TSS         - LABEL_GDT
SelectorVideo0          equ LABEL_DESC_VIDEO       - LABEL_GDT
SelectorVideo3          equ LABEL_DESC_VIDEO       - LABEL_GDT + SA_RPL3
SelectorGateSwitch      equ LABEL_GATE_SWITCH      - LABEL_GDT + SA_RPL3
SelectorGateExit        equ LABEL_GATE_EXIT        - LABEL_GDT + SA_RPL3

[SECTION .data1]
ALIGN 32
[BITS 32]
LABEL_DATA:
SPValueInRealMode   dw 0
szStart             db "Level 2: paging + task switch", 0
szPage1             db "CR3 -> page set 1", 0
szPage2             db "CR3 -> page set 2", 0
StartOffset         equ szStart - $$
Page1Offset         equ szPage1  - $$
Page2Offset         equ szPage2  - $$
DataLen             equ $ - LABEL_DATA

[SECTION .gs0]
ALIGN 32
[BITS 32]
LABEL_STACK0:
    times 512 db 0
TopOfStack0         equ $ - LABEL_STACK0 - 1

[SECTION .gsa]
ALIGN 32
[BITS 32]
LABEL_STACKA:
    times 512 db 0
TopOfStackA         equ $ - LABEL_STACKA - 1

[SECTION .gsb]
ALIGN 32
[BITS 32]
LABEL_STACKB:
    times 512 db 0
TopOfStackB         equ $ - LABEL_STACKB - 1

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
    add ebx, LABEL_TASK_A
    mov word [LABEL_DESC_TASKA + 2], bx
    shr ebx, 16
    mov byte [LABEL_DESC_TASKA + 4], bl
    mov byte [LABEL_DESC_TASKA + 7], bh

    mov ebx, eax
    add ebx, LABEL_TASK_B
    mov word [LABEL_DESC_TASKB + 2], bx
    shr ebx, 16
    mov byte [LABEL_DESC_TASKB + 4], bl
    mov byte [LABEL_DESC_TASKB + 7], bh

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
    add ebx, LABEL_STACKA
    mov word [LABEL_DESC_STACKA + 2], bx
    shr ebx, 16
    mov byte [LABEL_DESC_STACKA + 4], bl
    mov byte [LABEL_DESC_STACKA + 7], bh

    mov ebx, eax
    add ebx, LABEL_STACKB
    mov word [LABEL_DESC_STACKB + 2], bx
    shr ebx, 16
    mov byte [LABEL_DESC_STACKB + 4], bl
    mov byte [LABEL_DESC_STACKB + 7], bh

    mov ebx, eax
    add ebx, LABEL_TSS
    mov word [LABEL_DESC_TSS + 2], bx
    shr ebx, 16
    mov byte [LABEL_DESC_TSS + 4], bl
    mov byte [LABEL_DESC_TSS + 7], bh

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
    mov ax, SelectorVideo0
    mov gs, ax
    mov ax, SelectorStack0
    mov ss, ax
    mov esp, TopOfStack0

    mov edi, (80 * 8 + 0) * 2
    mov esi, StartOffset
    call DispString

    call SetupPaging1
    call SetupPaging2

    mov ax, SelectorTSS
    ltr ax

    mov eax, PageDirBase1
    mov cr3, eax
    mov eax, cr0
    or eax, 80000000h
    mov cr0, eax
    jmp short .paging_on
.paging_on:
    nop

    mov edi, (80 * 9 + 0) * 2
    mov esi, Page1Offset
    call DispString

    push dword SelectorStackA
    push dword TopOfStackA
    push dword SelectorTaskA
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

SetupPaging1:
    mov ax, SelectorPD1
    mov es, ax
    xor edi, edi
    xor eax, eax
    mov ecx, 1024
    rep stosd
    mov dword [es:0], PageTabBase1 | PG_P | PG_USU | PG_RWW

    mov ax, SelectorPT1
    mov es, ax
    xor edi, edi
    mov eax, PG_P | PG_USU | PG_RWW
    mov ecx, 1024
.fill:
    stosd
    add eax, 4096
    loop .fill
    ret

SetupPaging2:
    mov ax, SelectorPD2
    mov es, ax
    xor edi, edi
    xor eax, eax
    mov ecx, 1024
    rep stosd
    mov dword [es:0], PageTabBase2 | PG_P | PG_USU | PG_RWW

    mov ax, SelectorPT2
    mov es, ax
    xor edi, edi
    mov eax, PG_P | PG_USU | PG_RWW
    mov ecx, 1024
.fill:
    stosd
    add eax, 4096
    loop .fill
    ret

_GateSwitchToTaskB:
GateSwitchToTaskB       equ _GateSwitchToTaskB - $$
    mov ax, SelectorData
    mov ds, ax
    mov es, ax
    mov ax, SelectorVideo0
    mov gs, ax

    mov eax, PageDirBase2
    mov cr3, eax
    jmp short .flush
.flush:
    nop

    mov edi, (80 * 10 + 0) * 2
    mov esi, Page2Offset
    call DispString

    push dword SelectorStackB
    push dword TopOfStackB
    push dword SelectorTaskB
    push dword 0
    retf

_GateExitToReal:
GateExitToReal          equ _GateExitToReal - $$
    cli
    mov eax, cr0
    and eax, 7FFFFFFFh
    mov cr0, eax
    jmp short .paging_off
.paging_off:
    nop
    jmp SelectorCode16:0

SegCode32Len            equ $ - LABEL_SEG_CODE32

[SECTION .taska]
ALIGN 32
[BITS 32]
LABEL_TASK_A:
    mov ax, SelectorVideo3
    mov gs, ax
    mov edi, (80 * 12 + 0) * 2
    mov ah, 0Ah
    mov al, 'T'
    mov [gs:edi], ax
    add edi, 2
    mov al, 'A'
    mov [gs:edi], ax
    add edi, 2
    mov al, 'S'
    mov [gs:edi], ax
    add edi, 2
    mov al, 'K'
    mov [gs:edi], ax
    add edi, 2
    mov al, 'A'
    mov [gs:edi], ax

    call SelectorGateSwitch:0
    jmp $

TaskALen                equ $ - LABEL_TASK_A

[SECTION .taskb]
ALIGN 32
[BITS 32]
LABEL_TASK_B:
    mov ax, SelectorVideo3
    mov gs, ax
    mov edi, (80 * 13 + 0) * 2
    mov ah, 0Eh
    mov al, 'T'
    mov [gs:edi], ax
    add edi, 2
    mov al, 'A'
    mov [gs:edi], ax
    add edi, 2
    mov al, 'S'
    mov [gs:edi], ax
    add edi, 2
    mov al, 'K'
    mov [gs:edi], ax
    add edi, 2
    mov al, 'B'
    mov [gs:edi], ax

    call SelectorGateExit:0
    jmp $

TaskBLen                equ $ - LABEL_TASK_B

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

LABEL_GO_BACK_TO_REAL:
    jmp 0:LABEL_REAL_ENTRY

Code16Len               equ $ - LABEL_SEG_CODE16
