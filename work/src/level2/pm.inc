DA_32          EQU 4000h
DA_LIMIT_4K    EQU 8000h

DA_DPL0        EQU 00h
DA_DPL1        EQU 20h
DA_DPL2        EQU 40h
DA_DPL3        EQU 60h

DA_DR          EQU 90h
DA_DRW         EQU 92h
DA_DRWA        EQU 93h
DA_C           EQU 98h
DA_CR          EQU 9Ah

DA_LDT         EQU 82h
DA_386TSS      EQU 89h
DA_386CGate    EQU 8Ch
DA_386IGate    EQU 8Eh

SA_RPL0        EQU 0
SA_RPL1        EQU 1
SA_RPL2        EQU 2
SA_RPL3        EQU 3

SA_TIG         EQU 0
SA_TIL         EQU 4

PG_P           EQU 001h
PG_RWW         EQU 002h
PG_USU         EQU 004h

%macro Descriptor 3
    dw %2 & 0FFFFh
    dw %1 & 0FFFFh
    db (%1 >> 16) & 0FFh
    dw ((%2 >> 8) & 0F00h) | (%3 & 0F0FFh)
    db (%1 >> 24) & 0FFh
%endmacro

%macro Gate 4
    dw (%2 & 0FFFFh)
    dw %1
    dw (%3 & 1Fh) | ((%4 << 8) & 0FF00h)
    dw ((%2 >> 16) & 0FFFFh)
%endmacro
