%include	"pm.inc"	; 常量, 宏, 以及一些说明

PageDirBase1	equ	200000h	; 页目录开始地址:	2M
PageTabBase1	equ	201000h	; 页表开始地址:		2M +  4K
PageDirBase2	equ	210000h	; 页目录开始地址:	2M + 64K
PageTabBase2	equ	211000h	; 页表开始地址:		2M + 64K + 4K
PageDirBase3	equ	220000h	; 页目录开始地址:	2M + 128K
PageTabBase3	equ	221000h	; 页表开始地址:		2M + 128K + 4K
PageDirBase4	equ	230000h	; 页目录开始地址:	2M + 192K
PageTabBase4	equ	231000h	; 页表开始地址:		2M + 192K + 4K
SchedTableLen	equ	10

LinearAddrDemo	equ	00401000h
TaskHUST		equ	00401000h
TaskIS19		equ	00501000h
TaskMRSU		equ	00601000h
TaskAI23		equ	00701000h

org	0100h
	jmp	LABEL_BEGIN

[SECTION .gdt]
; GDT
;                                      段基址,        段界限,            属性
LABEL_GDT:
	Descriptor      0,              0,              0				; 空描述符
LABEL_DESC_NORMAL:
	Descriptor      0,              0ffffh,         DA_DRW			        ; Normal 描述符
LABEL_DESC_FLAT_C:
	Descriptor      0,              0fffffh,        DA_CR | DA_32 | DA_LIMIT_4K     ; 0 ~ 4G
LABEL_DESC_FLAT_RW:
	Descriptor      0,              0fffffh,        DA_DRW | DA_LIMIT_4K	        ; 0 ~ 4G
LABEL_DESC_CODE32:
	Descriptor      0,              SegCode32Len-1, DA_CR | DA_32		        ; 非一致代码段, 32
LABEL_DESC_CODE16:
	Descriptor      0,              0ffffh,         DA_C			        ; 非一致代码段, 16
LABEL_DESC_DATA:
	Descriptor      0,              DataLen-1,      DA_DRW			        ; Data
LABEL_DESC_STACK:
	Descriptor      0,              TopOfStack,     DA_DRWA | DA_32		        ; Stack, 32 位
LABEL_DESC_LDT_A:
	Descriptor      0,              LDTALen-1,      DA_LDT		                ; LDTA
LABEL_DESC_LDT_B:
	Descriptor      0,              LDTBLen-1,      DA_LDT                          ; LDTB
LABEL_DESC_LDT_C:
	Descriptor      0,              LDTCLen-1,      DA_LDT                          ; LDTC
LABEL_DESC_LDT_D:
	Descriptor      0,              LDTDLen-1,      DA_LDT                          ; LDTD
LABEL_DESC_TSS_A:
	Descriptor      0,              TSSALen-1,      DA_386TSS	                ; TSSA
LABEL_DESC_TSS_B:
	Descriptor      0,              TSSBLen-1,      DA_386TSS                       ; TSSB
LABEL_DESC_TSS_C:
	Descriptor      0,              TSSCLen-1,      DA_386TSS                       ; TSSC
LABEL_DESC_TSS_D:
	Descriptor      0,              TSSDLen-1,      DA_386TSS                       ; TSSD
LABEL_DESC_VIDEO:
	Descriptor      0B8000h,        0ffffh,         DA_DRW			        ; 显存首地址
; GDT 结束

GdtLen		equ	$ - LABEL_GDT	; GDT长度
GdtPtr		dw	GdtLen - 1	; GDT界限
		dd	0		; GDT基地址

; GDT 选择子
SelectorNormal	        equ	LABEL_DESC_NORMAL	- LABEL_GDT
SelectorFlatC		equ	LABEL_DESC_FLAT_C	- LABEL_GDT
SelectorFlatRW		equ	LABEL_DESC_FLAT_RW	- LABEL_GDT
SelectorCode32		equ	LABEL_DESC_CODE32	- LABEL_GDT
SelectorCode16		equ	LABEL_DESC_CODE16	- LABEL_GDT
SelectorData		equ	LABEL_DESC_DATA		- LABEL_GDT
SelectorStack		equ	LABEL_DESC_STACK	- LABEL_GDT
SelectorLDTA		equ	LABEL_DESC_LDT_A	- LABEL_GDT
SelectorLDTB		equ	LABEL_DESC_LDT_B	- LABEL_GDT
SelectorLDTC		equ	LABEL_DESC_LDT_C	- LABEL_GDT
SelectorLDTD		equ	LABEL_DESC_LDT_D	- LABEL_GDT
SelectorTSSA		equ	LABEL_DESC_TSS_A	- LABEL_GDT
SelectorTSSB		equ	LABEL_DESC_TSS_B	- LABEL_GDT
SelectorTSSC		equ	LABEL_DESC_TSS_C	- LABEL_GDT
SelectorTSSD		equ	LABEL_DESC_TSS_D	- LABEL_GDT
SelectorVideo		equ	LABEL_DESC_VIDEO	- LABEL_GDT
; END of [SECTION .gdt]

[SECTION .data1]	 ; 数据段
ALIGN	32
[BITS	32]
LABEL_DATA:
; 实模式下使用这些符号
; 字符串
_szPMMessage:			db	"It is Protect Mode now.", 0Ah, 0Ah, 0	                        ; 进入保护模式后显示此字符串
_szMemChkTitle:			db	"BaseAddrL BaseAddrH LengthLow LengthHigh   Type", 0Ah, 0	; 进入保护模式后显示此字符串
_szRAMSize			db	"RAM size:", 0
_szReturn			db	0Ah, 0
; 变量
_wSPValueInRealMode		dw	0
_dwMCRNumber:			dd	0	                ; Memory Check Result
_dwDispPos:			dd	(80 * 6 + 0) * 2	; 屏幕第 6 行, 第 0 列。
_dwMemSize:			dd	0
_ARDStruct:		        ; Address Range Descriptor Structure
	_dwBaseAddrLow:		dd	0
	_dwBaseAddrHigh:	dd	0
	_dwLengthLow:		dd	0
	_dwLengthHigh:		dd	0
	_dwType:		dd	0
_PageTableNumber:		dd	0
_SavedIDTR:			dd	0	; 用于保存 IDTR
				dd	0
_SavedIMREG:			db	0	; 中断屏蔽寄存器值
_cur_task:                      db      0       ; 当前运行任务 0..3
_sched_idx:                     db      0       ; 调度序列索引
_sched_table:                   db      0,0,0,0, 1,1,1, 2,2, 3   ; 优先级权重 4:3:2:1
_MemChkBuf:	times	256	db	0

; 保护模式下使用这些符号
szPMMessage		equ	_szPMMessage	- $$
szMemChkTitle		equ	_szMemChkTitle	- $$
szRAMSize		equ	_szRAMSize	- $$
szReturn		equ	_szReturn	- $$
dwDispPos		equ	_dwDispPos	- $$
dwMemSize		equ	_dwMemSize	- $$
dwMCRNumber		equ	_dwMCRNumber	- $$
ARDStruct		equ	_ARDStruct	- $$
	dwBaseAddrLow	equ	_dwBaseAddrLow	- $$
	dwBaseAddrHigh	equ	_dwBaseAddrHigh	- $$
	dwLengthLow	equ	_dwLengthLow	- $$
	dwLengthHigh	equ	_dwLengthHigh	- $$
	dwType		equ	_dwType		- $$
MemChkBuf		equ	_MemChkBuf	- $$
SavedIDTR		equ	_SavedIDTR	- $$
SavedIMREG		equ	_SavedIMREG	- $$
PageTableNumber		equ	_PageTableNumber- $$
cur_task                equ     _cur_task       - $$
sched_idx               equ     _sched_idx      - $$
sched_table             equ     _sched_table    - $$

DataLen			equ	$ - LABEL_DATA
; END of [SECTION .data1]


; IDT
[SECTION .idt]
ALIGN	32
[BITS	32]
LABEL_IDT:
;      门           目标选择子,       偏移,    DCount, 属性
%rep 32
	Gate	SelectorCode32, ExceptionHandler, 0, DA_386IGate
%endrep
	Gate	SelectorCode32, ClockHandler,   0, DA_386IGate
%rep 222
	Gate	SelectorCode32, SpuriousHandler, 0, DA_386IGate
%endrep

IdtLen	equ	$ - LABEL_IDT
IdtPtr	dw	IdtLen - 1	; 段界限
	dd	0		; 基地址
; END of [SECTION .idt]


; 全局堆栈段
[SECTION .gs]
ALIGN	32
[BITS	32]
LABEL_STACK:
	times 512 db 0

TopOfStack	equ	$ - LABEL_STACK - 1

; END of [SECTION .gs]

; TSS_A --------------------------------------------------------------
[SECTION .tss_a]
ALIGN	32
[BITS	32]
LABEL_TSS_A:
        DD	0			; Back
        DD	0		        ; 0 级堆栈
        DD	0       		; 
        DD	0			; 1 级堆栈
        DD	0			; 
        DD	0			; 2 级堆栈
        DD	0			; 
        DD	PageDirBase1		; CR3，分页
        DD	0			; EIP
        DD	0200h		        ; EFLAGS
        DD	0			; EAX
        DD	0			; ECX
        DD	0			; EDX
        DD	0			; EBX
        DD	TopOfStackA		; ESP
        DD	0			; EBP
        DD	0			; ESI
        DD	PageDirBase1    	; EDI
        DD	SelectorFlatRW 		; ES
        DD	SelectorLDTCodeA	; CS
        DD	SelectorLDTStackA	; SS
        DD	SelectorData		; DS
        DD	0			; FS
        DD	0			; GS
        DD	SelectorLDTA		; LDT
        DW	0			; 调试陷阱标志
        DW	$ - LABEL_TSS_A + 2	; I/O位图基址
        DB	0ffh			; I/O位图结束标志
TSSALen		equ	$ - LABEL_TSS_A
; TSS_A --------------------------------------------------------------


; TSS_B --------------------------------------------------------------
ALIGN	32
[BITS	32]
LABEL_TSS_B:
		DD	0			; Back
		DD	0		        ; 0 级堆栈
		DD	0		        ; 
		DD	0			; 1 级堆栈
		DD	0			; 
		DD	0			; 2 级堆栈
		DD	0			; 
		DD	PageDirBase2		; CR3
		DD	0			; EIP
		DD	0200h			; EFLAGS
		DD	0			; EAX
		DD	0			; ECX
		DD	0			; EDX
		DD	0			; EBX
		DD	TopOfStackB		; ESP
		DD	0			; EBP
		DD	0			; ESI
		DD	PageDirBase2		; EDI
		DD	SelectorFlatRW          ; ES
		DD	SelectorLDTCodeB	; CS
		DD	SelectorLDTStackB	; SS
		DD	SelectorData		; DS
		DD	0			; FS
		DD	0			; GS
		DD	SelectorLDTB		; LDT
		DW	0			; 调试陷阱标志
		DW	$ - LABEL_TSS_B + 2	; I/O位图基址
		DB	0ffh			; I/O位图结束标志
TSSBLen		equ	$ - LABEL_TSS_B
; TSS_B --------------------------------------------------------------

; TSS_C --------------------------------------------------------------
ALIGN	32
[BITS	32]
LABEL_TSS_C:
		DD	0			; Back
		DD	0		        ; 0 级堆栈
		DD	0		        ;
		DD	0			; 1 级堆栈
		DD	0			;
		DD	0			; 2 级堆栈
		DD	0			;
		DD	PageDirBase3		; CR3
		DD	0			; EIP
		DD	0200h			; EFLAGS
		DD	0			; EAX
		DD	0			; ECX
		DD	0			; EDX
		DD	0			; EBX
		DD	TopOfStackC		; ESP
		DD	0			; EBP
		DD	0			; ESI
		DD	PageDirBase3		; EDI
		DD	SelectorFlatRW          ; ES
		DD	SelectorLDTCodeC	; CS
		DD	SelectorLDTStackC	; SS
		DD	SelectorData		; DS
		DD	0			; FS
		DD	0			; GS
		DD	SelectorLDTC		; LDT
		DW	0			; 调试陷阱标志
		DW	$ - LABEL_TSS_C + 2	; I/O位图基址
		DB	0ffh			; I/O位图结束标志
TSSCLen		equ	$ - LABEL_TSS_C
; TSS_C --------------------------------------------------------------

; TSS_D --------------------------------------------------------------
ALIGN	32
[BITS	32]
LABEL_TSS_D:
		DD	0			; Back
		DD	0		        ; 0 级堆栈
		DD	0		        ;
		DD	0			; 1 级堆栈
		DD	0			;
		DD	0			; 2 级堆栈
		DD	0			;
		DD	PageDirBase4		; CR3
		DD	0			; EIP
		DD	0200h			; EFLAGS
		DD	0			; EAX
		DD	0			; ECX
		DD	0			; EDX
		DD	0			; EBX
		DD	TopOfStackD		; ESP
		DD	0			; EBP
		DD	0			; ESI
		DD	PageDirBase4		; EDI
		DD	SelectorFlatRW          ; ES
		DD	SelectorLDTCodeD	; CS
		DD	SelectorLDTStackD	; SS
		DD	SelectorData		; DS
		DD	0			; FS
		DD	0			; GS
		DD	SelectorLDTD		; LDT
		DW	0			; 调试陷阱标志
		DW	$ - LABEL_TSS_D + 2	; I/O位图基址
		DB	0ffh			; I/O位图结束标志
TSSDLen		equ	$ - LABEL_TSS_D
; TSS_D --------------------------------------------------------------


[SECTION .s16]
[BITS	16]
LABEL_BEGIN:
	mov	ax, cs
	mov	ds, ax
	mov	es, ax
	mov	ss, ax
	mov	sp, 0100h

	mov	[LABEL_GO_BACK_TO_REAL+3], ax
	mov	[_wSPValueInRealMode], sp

	; 得到内存数
	mov	ebx, 0
	mov	di, _MemChkBuf
.loop:
	mov	eax, 0E820h
	mov	ecx, 20
	mov	edx, 0534D4150h
	int	15h
	jc	LABEL_MEM_CHK_FAIL
	add	di, 20
	inc	dword [_dwMCRNumber]
	cmp	ebx, 0
	jne	.loop
	jmp	LABEL_MEM_CHK_OK
LABEL_MEM_CHK_FAIL:
	mov	dword [_dwMCRNumber], 0
LABEL_MEM_CHK_OK:

	; # 段描述符结构如下：
        ; # |----------------------------64bits-----------------------------|
        ; # | BYTE7 | BYTE6 | BYTE5 | BYTE4 | BYTE3 | BYTE2 | BYTE1 | BYTE0 |
        ; # |段基址2|      属性     |        段基址1        |     段界限1   |

	; 初始化 16 位代码段描述符
	mov	ax, cs                                  ; # 段基址给ax
	movzx	eax, ax                                 ; # 零位扩展ax
	shl	eax, 4                                  ; # 段基址左移4位
	add	eax, LABEL_SEG_CODE16                   ; # 逻辑地址 = 段基址左移4位 + 段内偏移地址
	mov	word [LABEL_DESC_CODE16 + 2], ax        ; # 段基址低16位存在段基址1中
	shr	eax, 16
	mov	byte [LABEL_DESC_CODE16 + 4], al        ; # 段基址第16至23位存在段基址1高位中
	mov	byte [LABEL_DESC_CODE16 + 7], ah        ; # 段基址第24至31位存在段基址2中

	; 初始化 32 位代码段描述符
	xor	eax, eax
	mov	ax, cs
	shl	eax, 4
	add	eax, LABEL_SEG_CODE32
	mov	word [LABEL_DESC_CODE32 + 2], ax
	shr	eax, 16
	mov	byte [LABEL_DESC_CODE32 + 4], al
	mov	byte [LABEL_DESC_CODE32 + 7], ah

	; 初始化数据段描述符
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_DATA
	mov	word [LABEL_DESC_DATA + 2], ax
	shr	eax, 16
	mov	byte [LABEL_DESC_DATA + 4], al
	mov	byte [LABEL_DESC_DATA + 7], ah

	; 初始化堆栈段描述符
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_STACK
	mov	word [LABEL_DESC_STACK + 2], ax
	shr	eax, 16
	mov	byte [LABEL_DESC_STACK + 4], al
	mov	byte [LABEL_DESC_STACK + 7], ah

        ; 初始化 LDT_A 在 GDT 中的描述符
        ; code
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_LDT_A
	mov	word [LABEL_DESC_LDT_A + 2], ax
	shr	eax, 16
	mov	byte [LABEL_DESC_LDT_A + 4], al
	mov	byte [LABEL_DESC_LDT_A + 7], ah
        ; stack
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_LDT_STACK_A
	mov	word [LABEL_LDT_DESC_STACK_A + 2], ax
	shr	eax, 16
	mov	byte [LABEL_LDT_DESC_STACK_A + 4], al
	mov	byte [LABEL_LDT_DESC_STACK_A + 7], ah

	; 初始化 LDT_A 中的描述符
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_CODE_A
	mov	word [LABEL_LDT_DESC_CODE_A + 2], ax
	shr	eax, 16
	mov	byte [LABEL_LDT_DESC_CODE_A + 4], al
	mov	byte [LABEL_LDT_DESC_CODE_A + 7], ah

        ; 初始化 LDT_B 在 GDT 中的描述符
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_LDT_B
	mov	word [LABEL_DESC_LDT_B + 2], ax
	shr	eax, 16
	mov	byte [LABEL_DESC_LDT_B + 4], al
	mov	byte [LABEL_DESC_LDT_B + 7], ah

	; 初始化 LDT_B 中的描述符
        ; code
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_CODE_B
	mov	word [LABEL_LDT_DESC_CODE_B + 2], ax
	shr	eax, 16
	mov	byte [LABEL_LDT_DESC_CODE_B + 4], al
	mov	byte [LABEL_LDT_DESC_CODE_B + 7], ah
        ; stack        
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_LDT_STACK_B
	mov	word [LABEL_LDT_DESC_STACK_B + 2], ax
	shr	eax, 16
	mov	byte [LABEL_LDT_DESC_STACK_B + 4], al
	mov	byte [LABEL_LDT_DESC_STACK_B + 7], ah

        ; 初始化 LDT_C 在 GDT 中的描述符
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_LDT_C
	mov	word [LABEL_DESC_LDT_C + 2], ax
	shr	eax, 16
	mov	byte [LABEL_DESC_LDT_C + 4], al
	mov	byte [LABEL_DESC_LDT_C + 7], ah

	; 初始化 LDT_C 中的描述符
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_CODE_C
	mov	word [LABEL_LDT_DESC_CODE_C + 2], ax
	shr	eax, 16
	mov	byte [LABEL_LDT_DESC_CODE_C + 4], al
	mov	byte [LABEL_LDT_DESC_CODE_C + 7], ah
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_LDT_STACK_C
	mov	word [LABEL_LDT_DESC_STACK_C + 2], ax
	shr	eax, 16
	mov	byte [LABEL_LDT_DESC_STACK_C + 4], al
	mov	byte [LABEL_LDT_DESC_STACK_C + 7], ah

        ; 初始化 LDT_D 在 GDT 中的描述符
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_LDT_D
	mov	word [LABEL_DESC_LDT_D + 2], ax
	shr	eax, 16
	mov	byte [LABEL_DESC_LDT_D + 4], al
	mov	byte [LABEL_DESC_LDT_D + 7], ah

	; 初始化 LDT_D 中的描述符
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_CODE_D
	mov	word [LABEL_LDT_DESC_CODE_D + 2], ax
	shr	eax, 16
	mov	byte [LABEL_LDT_DESC_CODE_D + 4], al
	mov	byte [LABEL_LDT_DESC_CODE_D + 7], ah
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_LDT_STACK_D
	mov	word [LABEL_LDT_DESC_STACK_D + 2], ax
	shr	eax, 16
	mov	byte [LABEL_LDT_DESC_STACK_D + 4], al
	mov	byte [LABEL_LDT_DESC_STACK_D + 7], ah

        ; 初始化 TSS_A 描述符
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_TSS_A
	mov	word [LABEL_DESC_TSS_A + 2], ax
	shr	eax, 16
	mov	byte [LABEL_DESC_TSS_A + 4], al
	mov	byte [LABEL_DESC_TSS_A + 7], ah

        ; 初始化 TSS_B 描述符
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_TSS_B
	mov	word [LABEL_DESC_TSS_B + 2], ax
	shr	eax, 16
	mov	byte [LABEL_DESC_TSS_B + 4], al
	mov	byte [LABEL_DESC_TSS_B + 7], ah

        ; 初始化 TSS_C 描述符
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_TSS_C
	mov	word [LABEL_DESC_TSS_C + 2], ax
	shr	eax, 16
	mov	byte [LABEL_DESC_TSS_C + 4], al
	mov	byte [LABEL_DESC_TSS_C + 7], ah

        ; 初始化 TSS_D 描述符
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_TSS_D
	mov	word [LABEL_DESC_TSS_D + 2], ax
	shr	eax, 16
	mov	byte [LABEL_DESC_TSS_D + 4], al
	mov	byte [LABEL_DESC_TSS_D + 7], ah

	; 为加载 GDTR 作准备
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_GDT		; eax <- gdt 基地址
	mov	dword [GdtPtr + 2], eax	; [GdtPtr + 2] <- gdt 基地址

	; 为加载 IDTR 作准备
	xor	eax, eax
	mov	ax, ds
	shl	eax, 4
	add	eax, LABEL_IDT		; eax <- idt 基地址
	mov	dword [IdtPtr + 2], eax	; [IdtPtr + 2] <- idt 基地址

	; 保存 IDTR
	sidt	[_SavedIDTR]

	; 保存中断屏蔽寄存器(IMREG)值
	in	al, 21h
	mov	[_SavedIMREG], al

	; 加载 GDTR
	lgdt	[GdtPtr]

	; 关中断
	cli

	; 加载 IDTR
	lidt	[IdtPtr]

	; 打开地址线A20
	in	al, 92h
	or	al, 00000010b
	out	92h, al

	; 准备切换到保护模式
	mov	eax, cr0
	or	eax, 1
	mov	cr0, eax

	; 真正进入保护模式
	jmp	dword SelectorCode32:0	; 执行这一句会把 SelectorCode32 装入 cs, 并跳转到 Code32Selector:0  处

LABEL_REAL_ENTRY:		; 从保护模式跳回到实模式就到了这里
	mov	ax, cs
	mov	ds, ax
	mov	es, ax
	mov	ss, ax
	mov	sp, [_wSPValueInRealMode]

	lidt	[_SavedIDTR]	; 恢复 IDTR 的原值

	mov	al, [_SavedIMREG]	; ┓恢复中断屏蔽寄存器(IMREG)的原值
	out	21h, al			; ┛

	in	al, 92h		; ┓
	and	al, 11111101b	; ┣ 关闭 A20 地址线
	out	92h, al		; ┛

	sti			; 开中断

	mov	ax, 4c00h	; ┓
	int	21h		; ┛回到 DOS
; END of [SECTION .s16]


[SECTION .s32]; 32 位代码段. 由实模式跳入.
[BITS	32]
LABEL_SEG_CODE32:
	mov	ax, SelectorData
	mov	ds, ax			; 数据段选择子
	mov	es, ax
	mov	ax, SelectorVideo
	mov	gs, ax			; 视频段选择子

	mov	ax, SelectorStack
	mov	ss, ax			; 堆栈段选择子
	mov	esp, TopOfStack        

	; 显示进入保护模式的提示字符串
	push	szPMMessage
	call	DispStr
	add	esp, 4

	; # 显示内存信息表
	push	szMemChkTitle
	call	DispStr                 ; # 显示内存信息表表头
	add	esp, 4
	call	DispMemSize		; 显示内存信息        

        ; 复制代码到指定线性地址
        mov	ax, cs
	mov	ds, ax
	mov	ax, SelectorFlatRW
	mov	es, ax

	push	LenHUST
	push	OffsetHUST
	push	TaskHUST
	call	MemCpy
	add	esp, 12

	push	LenIS19
	push	OffsetIS19
	push	TaskIS19
	call	MemCpy
	add	esp, 12

	push	LenMRSU
	push	OffsetMRSU
	push	TaskMRSU
	call	MemCpy
	add	esp, 12

	push	LenAI23
	push	OffsetAI23
	push	TaskAI23
	call	MemCpy
	add	esp, 12
        
    mov	ax, SelectorData
	mov	ds, ax			; 数据段选择子
	mov	es, ax

	; 打开分页
	call    SetupPaging

	; # 初始进入任务 A(最高优先级)
	mov	byte [cur_task], 0
	mov	byte [sched_idx], 0

	; # 加载LDT
	mov     ax, SelectorLDTA
	lldt    ax

	; # 将任务 A 注册为当前任务
	mov	ax, SelectorTSSA
	ltr	ax

        ; # 配置可编程控制中断器
        call	Init8259A
        sti
	jmp	SelectorLDTCodeA:0      ; # 进入任务A

	;call	SetRealmode8259A

	; 到此停止
	jmp	SelectorCode16:0

; Init8259A ---------------------------------------------------------------------------------------------
Init8259A:
	mov	al, 011h
	out	020h, al	; 主8259, ICW1.
	call	io_delay

	out	0A0h, al	; 从8259, ICW1.
	call	io_delay

	mov	al, 020h	; IRQ0 对应中断向量 0x20
	out	021h, al	; 主8259, ICW2.
	call	io_delay

	mov	al, 028h	; IRQ8 对应中断向量 0x28
	out	0A1h, al	; 从8259, ICW2.
	call	io_delay

	mov	al, 004h	; IR2 对应从8259
	out	021h, al	; 主8259, ICW3.
	call	io_delay

	mov	al, 002h	; 对应主8259的 IR2
	out	0A1h, al	; 从8259, ICW3.
	call	io_delay

	mov	al, 001h
	out	021h, al	; 主8259, ICW4.
	call	io_delay

	out	0A1h, al	; 从8259, ICW4.
	call	io_delay

	;mov	al, 11111111b	; 屏蔽主8259所有中断
	mov	al, 11111110b	; 仅仅开启定时器中断
	out	021h, al	; 主8259, OCW1.
	call	io_delay

	mov	al, 11111111b	; 屏蔽从8259所有中断
	out	0A1h, al	; 从8259, OCW1.
	call	io_delay

	ret
; Init8259A ---------------------------------------------------------------------------------------------


; SetRealmode8259A ---------------------------------------------------------------------------------------------
SetRealmode8259A:
	mov	ax, SelectorData
	mov	fs, ax

	mov	al, 017h
	out	020h, al	; 主8259, ICW1.
	call	io_delay

	mov	al, 008h	; IRQ0 对应中断向量 0x8
	out	021h, al	; 主8259, ICW2.
	call	io_delay

	mov	al, 001h
	out	021h, al	; 主8259, ICW4.
	call	io_delay

	mov	al, [fs:SavedIMREG]	; ┓恢复中断屏蔽寄存器(IMREG)的原值
	out	021h, al		; ┛
	call	io_delay

	ret
; SetRealmode8259A ---------------------------------------------------------------------------------------------

io_delay:
	nop
	nop
	nop
	nop
	ret

_SpuriousHandler:
SpuriousHandler	equ	_SpuriousHandler - $$
	iretd

_ExceptionHandler:
ExceptionHandler	equ	_ExceptionHandler - $$
	mov	ax, SelectorVideo
	mov	gs, ax
	mov	ah, 4Ch
	mov	al, '!'
	mov	[gs:((80 * 3 + 5) * 2)], ax
.halt:
	hlt
	jmp	.halt

; int handler ---------------------------------------------------------------
_ClockHandler:
ClockHandler	equ	_ClockHandler - $$
	push	eax
	push	edx

	mov	al, 20h
	out	20h, al

	xor	eax, eax
	mov	al, [sched_idx]
	inc	al
	cmp	al, SchedTableLen
	jb	.idx_ok
	xor	al, al
.idx_ok:
	mov	[sched_idx], al

	xor	edx, edx
	mov	dl, al
	xor	eax, eax
	mov	al, [sched_table + edx]
	cmp	al, [cur_task]
	je	.resume

	mov	[cur_task], al

	cmp	al, 0
	je	.toA
	cmp	al, 1
	je	.toB
	cmp	al, 2
	je	.toC
	jmp	.toD

.resume:
	pop	edx
	pop	eax
	iretd

.toA:
	jmp	SelectorTSSA:0
	jmp	.resume
.toB:
	jmp	SelectorTSSB:0
	jmp	.resume
.toC:
	jmp	SelectorTSSC:0
	jmp	.resume
.toD:
	jmp	SelectorTSSD:0
	jmp	.resume

; ---------------------------------------------------------------------------

; 启动分页机制 --------------------------------------------------------------
SetupPaging:
	; 根据内存大小计算应初始化多少PDE以及多少页表
	xor	edx, edx
	mov	eax, [dwMemSize]
	mov	ebx, 400000h	; 400000h = 4M = 4096 * 1024, 一个页表对应的内存大小
	div	ebx
	mov	ecx, eax	; 此时 ecx 为页表的个数，也即 PDE 应该的个数
	test	edx, edx        ; # 测试页表除后是否有余数
	jz	.no_remainder   ; # 除尽了
	inc	ecx		; 如果余数不为 0 就需增加一个页表
.no_remainder:
	mov	[PageTableNumber], ecx	; 暂存页表个数

	; 为简化处理, 所有线性地址对应相等的物理地址. 并且不考虑内存空洞.

	; 首先初始化页目录
	mov	ax, SelectorFlatRW
	mov	es, ax
	mov	edi, PageDirBase1	; 此段首地址为 PageDirBase1
	xor	eax, eax
	mov	eax, PageTabBase1 | PG_P  | PG_USU | PG_RWW
.1:
	stosd
	add	eax, 4096		; 为了简化, 所有页表在内存中是连续的.
	loop	.1

	; 再初始化所有页表
	mov	eax, [PageTableNumber]	; 页表个数
	mov	ebx, 1024		; 每个页表 1024 个 PTE
	mul	ebx
	mov	ecx, eax		; PTE个数 = 页表个数 * 1024
	mov	edi, PageTabBase1	; 此段首地址为 PageTabBase1
	xor	eax, eax
	mov	eax, PG_P  | PG_USU | PG_RWW
.2:
	stosd
	add	eax, 4096		; 每一页指向 4K 的空间
	loop	.2

	mov	eax, PageDirBase1
	mov	cr3, eax
	mov	eax, cr0
	or	eax, 80000000h
	mov	cr0, eax
	jmp	short .3
.3:
	nop
        ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
        ; 初始化页目录(第二个)
	mov	ax, SelectorFlatRW
	mov	es, ax
	mov	edi, PageDirBase2	; 此段首地址为 PageDirBase2
	xor	eax, eax
	mov	eax, PageTabBase2 | PG_P  | PG_USU | PG_RWW
	mov	ecx, [PageTableNumber]
.4:
	stosd
	add	eax, 4096		; 为了简化, 所有页表在内存中是连续的.
	loop	.4

	; 再初始化所有页表
	mov	eax, [PageTableNumber]	; 页表个数
	mov	ebx, 1024		; 每个页表 1024 个 PTE
	mul	ebx
	mov	ecx, eax		; PTE个数 = 页表个数 * 1024
	mov	edi, PageTabBase2	; 此段首地址为 PageTabBase2
	xor	eax, eax
	mov	eax, PG_P  | PG_USU | PG_RWW
.5:
	stosd
	add	eax, 4096		; 每一页指向 4K 的空间
	loop	.5

        ; 在此假设内存是大于 8M 的
	mov	eax, LinearAddrDemo
	shr	eax, 22
	mov	ebx, 4096
	mul	ebx
	mov	ecx, eax
	mov	eax, LinearAddrDemo
	shr	eax, 12
	and	eax, 03FFh	; 1111111111b (10 bits)
	mov	ebx, 4
	mul	ebx
	add	eax, ecx
	add	eax, PageTabBase2
	mov	dword [es:eax], TaskIS19 | PG_P | PG_USU | PG_RWW

        ; ----------- PageDirBase3 : LinearAddrDemo -> TaskMRSU -----------
	mov	ax, SelectorFlatRW
	mov	es, ax
	mov	edi, PageDirBase3
	xor	eax, eax
	mov	eax, PageTabBase3 | PG_P | PG_USU | PG_RWW
	mov	ecx, [PageTableNumber]
.6:
	stosd
	add	eax, 4096
	loop	.6

	mov	eax, [PageTableNumber]
	mov	ebx, 1024
	mul	ebx
	mov	ecx, eax
	mov	edi, PageTabBase3
	xor	eax, eax
	mov	eax, PG_P  | PG_USU | PG_RWW
.7:
	stosd
	add	eax, 4096
	loop	.7

	mov	eax, LinearAddrDemo
	shr	eax, 22
	mov	ebx, 4096
	mul	ebx
	mov	ecx, eax
	mov	eax, LinearAddrDemo
	shr	eax, 12
	and	eax, 03FFh
	mov	ebx, 4
	mul	ebx
	add	eax, ecx
	add	eax, PageTabBase3
	mov	dword [es:eax], TaskMRSU | PG_P | PG_USU | PG_RWW

        ; ----------- PageDirBase4 : LinearAddrDemo -> TaskAI23 -----------
	mov	ax, SelectorFlatRW
	mov	es, ax
	mov	edi, PageDirBase4
	xor	eax, eax
	mov	eax, PageTabBase4 | PG_P | PG_USU | PG_RWW
	mov	ecx, [PageTableNumber]
.8:
	stosd
	add	eax, 4096
	loop	.8

	mov	eax, [PageTableNumber]
	mov	ebx, 1024
	mul	ebx
	mov	ecx, eax
	mov	edi, PageTabBase4
	xor	eax, eax
	mov	eax, PG_P  | PG_USU | PG_RWW
.9:
	stosd
	add	eax, 4096
	loop	.9

	mov	eax, LinearAddrDemo
	shr	eax, 22
	mov	ebx, 4096
	mul	ebx
	mov	ecx, eax
	mov	eax, LinearAddrDemo
	shr	eax, 12
	and	eax, 03FFh
	mov	ebx, 4
	mul	ebx
	add	eax, ecx
	add	eax, PageTabBase4
	mov	dword [es:eax], TaskAI23 | PG_P | PG_USU | PG_RWW

        nop

	ret
; 分页机制启动完毕 ----------------------------------------------------------


; HUST -----------------------------------------------------------------------
HUST:
OffsetHUST	equ	HUST - $$
	mov	ax, SelectorVideo
	mov	gs, ax			; 视频段选择子(目的)

	mov	ah, 0Ch				; 0000: 黑底    1100: 红字
	mov	al, 'H'
	mov	[gs:((80 * 3 + 0) * 2)], ax	; 屏幕第 3 行, 第 0 列。
	mov	al, 'U'
	mov	[gs:((80 * 3 + 1) * 2)], ax	; 屏幕第 3 行, 第 1 列。
	mov	al, 'S'
	mov	[gs:((80 * 3 + 2) * 2)], ax	; 屏幕第 3 行, 第 2 列。
	mov	al, 'T'
	mov	[gs:((80 * 3 + 3) * 2)], ax	; 屏幕第 3 行, 第 3 列。
	mov	al, ' '
	mov	[gs:((80 * 3 + 4) * 2)], ax
	mov	[gs:((80 * 3 + 5) * 2)], ax
	mov	[gs:((80 * 3 + 6) * 2)], ax
	mov	[gs:((80 * 3 + 7) * 2)], ax

	retf
LenHUST	equ	$ - HUST
; ---------------------------------------------------------------------------


; MRSU -----------------------------------------------------------------------
IS19:
OffsetIS19	equ	IS19 - $$
	mov	ax, SelectorVideo
	mov	gs, ax			; 视频段选择子(目的)

	mov	ah, 0Ch				; 0000: 黑底    1100: 红字
	mov	al, 'M'
	mov	[gs:((80 * 3 + 0) * 2)], ax	; 屏幕第 3 行, 第 0 列。
	mov	al, 'R'
	mov	[gs:((80 * 3 + 1) * 2)], ax	; 屏幕第 3 行, 第 1 列。
	mov	al, 'S'
	mov	[gs:((80 * 3 + 2) * 2)], ax	; 屏幕第 3 行, 第 2 列。
	mov	al, 'U'
	mov	[gs:((80 * 3 + 3) * 2)], ax	; 屏幕第 3 行, 第 3 列。
	mov	al, ' '
	mov	[gs:((80 * 3 + 4) * 2)], ax
	mov	[gs:((80 * 3 + 5) * 2)], ax
	mov	[gs:((80 * 3 + 6) * 2)], ax
	mov	[gs:((80 * 3 + 7) * 2)], ax

	retf
LenIS19	equ	$ - IS19
; ---------------------------------------------------------------------------


; DIONYSUS -------------------------------------------------------------------
MRSU:
OffsetMRSU	equ	MRSU - $$
	mov	ax, SelectorVideo
	mov	gs, ax			; 视频段选择子(目的)

	mov	ah, 0Ch				; 0000: 黑底    1100: 红字
	mov	al, 'D'
	mov	[gs:((80 * 3 + 0) * 2)], ax	; 屏幕第 3 行, 第 0 列。
	mov	al, 'I'
	mov	[gs:((80 * 3 + 1) * 2)], ax	; 屏幕第 3 行, 第 1 列。
	mov	al, 'O'
	mov	[gs:((80 * 3 + 2) * 2)], ax	; 屏幕第 3 行, 第 2 列。
	mov	al, 'N'
	mov	[gs:((80 * 3 + 3) * 2)], ax	; 屏幕第 3 行, 第 3 列。
	mov	al, 'Y'
	mov	[gs:((80 * 3 + 4) * 2)], ax
	mov	al, 'S'
	mov	[gs:((80 * 3 + 5) * 2)], ax
	mov	al, 'U'
	mov	[gs:((80 * 3 + 6) * 2)], ax
	mov	al, 'S'
	mov	[gs:((80 * 3 + 7) * 2)], ax

	retf
LenMRSU	equ	$ - MRSU
; ---------------------------------------------------------------------------


; HELLO ----------------------------------------------------------------------
AI23:
OffsetAI23	equ	AI23 - $$
	mov	ax, SelectorVideo
	mov	gs, ax			; 视频段选择子(目的)

	mov	ah, 0Ch				; 0000: 黑底    1100: 红字
	mov	al, 'H'
	mov	[gs:((80 * 3 + 0) * 2)], ax	; 屏幕第 3 行, 第 0 列。
	mov	al, 'E'
	mov	[gs:((80 * 3 + 1) * 2)], ax	; 屏幕第 3 行, 第 1 列。
	mov	al, 'L'
	mov	[gs:((80 * 3 + 2) * 2)], ax	; 屏幕第 3 行, 第 2 列。
	mov	al, 'L'
	mov	[gs:((80 * 3 + 3) * 2)], ax	; 屏幕第 3 行, 第 3 列。
	mov	al, 'O'
	mov	[gs:((80 * 3 + 4) * 2)], ax
	mov	al, ' '
	mov	[gs:((80 * 3 + 5) * 2)], ax
	mov	[gs:((80 * 3 + 6) * 2)], ax
	mov	[gs:((80 * 3 + 7) * 2)], ax

	retf
LenAI23	equ	$ - AI23
; ---------------------------------------------------------------------------


; 显示内存信息 --------------------------------------------------------------
DispMemSize:
	push	esi
	push	edi
	push	ecx

	mov	esi, MemChkBuf
	mov	ecx, [dwMCRNumber]	;for(int i=0;i<[MCRNumber];i++) // 每次得到一个ARDS(Address Range Descriptor Structure)结构
.loop:					;{
	mov	edx, 5			;	for(int j=0;j<5;j++)	// 每次得到一个ARDS中的成员，共5个成员
	mov	edi, ARDStruct		;	{			// 依次显示：BaseAddrLow，BaseAddrHigh，LengthLow，LengthHigh，Type
.1:					;
	push	dword [esi]		;
	call	DispInt			;		DispInt(MemChkBuf[j*4]); // 显示一个成员
	pop	eax			;
	stosd				;		ARDStruct[j*4] = MemChkBuf[j*4];
	add	esi, 4			;
	dec	edx			;
	cmp	edx, 0			;
	jnz	.1			;	}
	call	DispReturn		;	printf("\n");
	cmp	dword [dwType], 1	;	if(Type == AddressRangeMemory) // AddressRangeMemory : 1, AddressRangeReserved : 2
	jne	.2			;	{
	mov	eax, [dwBaseAddrLow]	;
	add	eax, [dwLengthLow]	;
	cmp	eax, [dwMemSize]	;		if(BaseAddrLow + LengthLow > MemSize)
	jb	.2			;
	mov	[dwMemSize], eax	;			MemSize = BaseAddrLow + LengthLow;
.2:					;	}
	loop	.loop			;}
					;
	call	DispReturn		;printf("\n");
	push	szRAMSize		;
	call	DispStr			;printf("RAM size:");
	add	esp, 4			;
					;
	push	dword [dwMemSize]	;
	call	DispInt			;DispInt(MemSize);
	add	esp, 4			;

	pop	ecx
	pop	edi
	pop	esi
	ret
; ---------------------------------------------------------------------------
%include	"lib.inc"	; 库函数
SegCode32Len	equ	$ - LABEL_SEG_CODE32
; END of [SECTION .s32]


; 16 位代码段. 由 32 位代码段跳入, 跳出后到实模式
[SECTION .s16code]
ALIGN	32
[BITS	16]
LABEL_SEG_CODE16:
	; 跳回实模式:
	mov	ax, SelectorNormal
	mov	ds, ax
	mov	es, ax
	mov	fs, ax
	mov	gs, ax
	mov	ss, ax

	mov	eax, cr0
	and	al, 11111110b
	mov	cr0, eax

LABEL_GO_BACK_TO_REAL:
	jmp	0:LABEL_REAL_ENTRY	; 段地址会在程序开始处被设置成正确的值

Code16Len	equ	$ - LABEL_SEG_CODE16

; END of [SECTION .s16code]


; LDT_A
[SECTION .ldt_a]
ALIGN	32
LABEL_LDT_A:
;                                   段基址,         段界限,      属性
LABEL_LDT_DESC_CODE_A:
	Descriptor      0,      CodeALen-1,     DA_C + DA_32	; Code, 32 位
LABEL_LDT_DESC_STACK_A:
	Descriptor      0,      TopOfStackA,    DA_DRWA | DA_32 ; Stack
; LDT_A 结束
LDTALen		equ	$ - LABEL_LDT_A

; LDT_A 选择子
SelectorLDTCodeA	equ	LABEL_LDT_DESC_CODE_A - LABEL_LDT_A + SA_TIL
SelectorLDTStackA       equ     LABEL_LDT_DESC_STACK_A - LABEL_LDT_A + SA_TIL
; END of [SECTION .ldt_a]

; StackA 堆栈段
[SECTION .lstack_a]
ALIGN	32
[BITS	32]
LABEL_LDT_STACK_A:
	times 512 db 0
TopOfStackA	equ	$ - LABEL_LDT_STACK_A - 1
; END of [SECTION .lstack_a]

; CodeA (LDT, 32 位代码段)
[SECTION .lcode_a]
ALIGN	32
[BITS	32]
LABEL_CODE_A:
.loop:
	call	SelectorFlatC:LinearAddrDemo
	jmp	.loop
CodeALen	equ	$ - LABEL_CODE_A
; END of [SECTION .lcode_a]


; LDT_B
[SECTION .ldt_b]
ALIGN	32
LABEL_LDT_B:
;                                   段基址,         段界限,      属性
LABEL_LDT_DESC_CODE_B:
	Descriptor      0,      CodeBLen-1,     DA_C + DA_32	; Code, 32 位
LABEL_LDT_DESC_STACK_B:
	Descriptor      0,      TopOfStackB,    DA_DRWA | DA_32 ; Stack 
; LDT_B 结束 
LDTBLen		equ	$ - LABEL_LDT_B

; LDT_B 选择子
SelectorLDTCodeB	equ	LABEL_LDT_DESC_CODE_B - LABEL_LDT_B + SA_TIL
SelectorLDTStackB       equ     LABEL_LDT_DESC_STACK_B - LABEL_LDT_B + SA_TIL
; END of [SECTION .ldt_b]

; StackA 堆栈段
[SECTION .lstack_b]
ALIGN	32
[BITS	32]
LABEL_LDT_STACK_B:
	times 512 db 0
TopOfStackB	equ	$ - LABEL_LDT_STACK_B - 1
; END of [SECTION .lstack_b]

; CodeB (LDT, 32 位代码段)
[SECTION .lcode_b]
ALIGN	32
[BITS	32]
LABEL_CODE_B:
.loop:
	call	SelectorFlatC:LinearAddrDemo
	jmp	.loop
CodeBLen	equ	$ - LABEL_CODE_B
; END of [SECTION .lcode_b]


; LDT_C
[SECTION .ldt_c]
ALIGN	32
LABEL_LDT_C:
LABEL_LDT_DESC_CODE_C:
	Descriptor      0,      CodeCLen-1,     DA_C + DA_32
LABEL_LDT_DESC_STACK_C:
	Descriptor      0,      TopOfStackC,    DA_DRWA | DA_32
LDTCLen		equ	$ - LABEL_LDT_C

SelectorLDTCodeC	equ	LABEL_LDT_DESC_CODE_C - LABEL_LDT_C + SA_TIL
SelectorLDTStackC       equ     LABEL_LDT_DESC_STACK_C - LABEL_LDT_C + SA_TIL
; END of [SECTION .ldt_c]

[SECTION .lstack_c]
ALIGN	32
[BITS	32]
LABEL_LDT_STACK_C:
	times 512 db 0
TopOfStackC	equ	$ - LABEL_LDT_STACK_C - 1
; END of [SECTION .lstack_c]

[SECTION .lcode_c]
ALIGN	32
[BITS	32]
LABEL_CODE_C:
.loop:
	call	SelectorFlatC:LinearAddrDemo
	jmp	.loop
CodeCLen	equ	$ - LABEL_CODE_C
; END of [SECTION .lcode_c]


; LDT_D
[SECTION .ldt_d]
ALIGN	32
LABEL_LDT_D:
LABEL_LDT_DESC_CODE_D:
	Descriptor      0,      CodeDLen-1,     DA_C + DA_32
LABEL_LDT_DESC_STACK_D:
	Descriptor      0,      TopOfStackD,    DA_DRWA | DA_32
LDTDLen		equ	$ - LABEL_LDT_D

SelectorLDTCodeD	equ	LABEL_LDT_DESC_CODE_D - LABEL_LDT_D + SA_TIL
SelectorLDTStackD       equ     LABEL_LDT_DESC_STACK_D - LABEL_LDT_D + SA_TIL
; END of [SECTION .ldt_d]

[SECTION .lstack_d]
ALIGN	32
[BITS	32]
LABEL_LDT_STACK_D:
	times 512 db 0
TopOfStackD	equ	$ - LABEL_LDT_STACK_D - 1
; END of [SECTION .lstack_d]

[SECTION .lcode_d]
ALIGN	32
[BITS	32]
LABEL_CODE_D:
.loop:
	call	SelectorFlatC:LinearAddrDemo
	jmp	.loop
CodeDLen	equ	$ - LABEL_CODE_D
; END of [SECTION .lcode_d]
