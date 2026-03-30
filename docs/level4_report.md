# Level4 实现总结与设计说明

## 1. 目标与最终效果

Level4 的目标是在同一屏幕位置周期性闪烁显示 4 个字符串，并让高优先级字符串出现更频繁。当前实现中，调度采用加权轮转表：

```asm
_sched_table: db 0,0,0,0, 1,1,1, 2,2, 3
```

这表示 10 个调度片中，任务 0/1/2/3 的分配次数分别为 4/3/2/1。当前字符串内容对应为：

- 任务 0: `HUST`
- 任务 1: `MRSU`（标签名沿用 `IS19`）
- 任务 2: `DIONYSUS`（标签名沿用 `MRSU`）
- 任务 3: `HELLO`（标签名沿用 `AI23`）

## 2. 参考资料与实现路径

本实现主要参考了工程内以下资料并结合当前代码演进：

- `docs/task1_level4.asm`：四任务基础框架（GDT/LDT/TSS/分页/中断）。
- `docs/level4_fixed.asm`：用于对比和校正中断调度思路。
- `work/src/level4/level4.asm`：最终可运行实现。

总体思路不是“在 ISR 里直接硬件切换”，而是：

1. 时钟中断只负责更新“目标任务号”；
2. 每个任务在自己的循环安全点主动 `yield`；
3. `yield` 处再执行 `jmp SelectorTSSx:0` 完成硬件任务切换。

这样能避免在 ISR 内部切换导致的 `iret` 栈帧破坏问题。

## 3. 总体架构与关键原理

### 3.1 启动与初始化

实模式入口完成以下初始化后跳入保护模式：

- 构造 GDT（代码段、数据段、视频段、4 个 LDT 描述符、4 个 TSS 描述符）；
- 构造 IDT；
- 开 A20，置位 `CR0.PE`；
- 跳转到 32 位代码段执行。

在 32 位阶段：

- 复制 4 段字符串显示代码到 4 个物理页；
- 建立 4 套页目录/页表；
- 初始化任务寄存器 `TR`、本地描述符表寄存器 `LDTR`；
- 初始化 8259A，仅打开 IRQ0；
- `sti` 后进入任务 A。

### 3.2 中断驱动调度 + 安全点切换

IRQ0 中断处理只做“调度决策”，不做任务跳转：

```asm
ClockHandler:
    push eax
    push edx
    mov  al, 20h
    out  20h, al          ; EOI

    mov  al, [sched_idx]
    inc  al
    cmp  al, 10
    jb   .idx_ok
    xor  al, al
.idx_ok:
    mov  [sched_idx], al
    mov  dl, al
    mov  al, [sched_table + edx]
    mov  [cur_task], al

    pop  edx
    pop  eax
    iretd
```

任务切换发生在任务代码循环内，属于“安全点”：

```asm
YieldIfNeeded:
    cmp al, [cur_task]
    je  .ret_now
    mov al, [cur_task]
    cmp al, 0
    je  .toA
    cmp al, 1
    je  .toB
    cmp al, 2
    je  .toC
    jmp .toD
.toA: jmp SelectorTSSA:0
.toB: jmp SelectorTSSB:0
.toC: jmp SelectorTSSC:0
.toD: jmp SelectorTSSD:0
.ret_now:
    retf
```

任务循环模式：

```asm
; 以任务 A 为例
.loop:
    mov  al, 0
    call SelectorCode32:YieldIfNeeded
    call SelectorFlatC:LinearAddrDemo
    jmp  .loop
```

### 3.3 同一线性地址显示不同字符串的机制

核心是“同一线性地址 + 不同 CR3”：

- `LinearAddrDemo = 0x00401000` 固定；
- 4 个任务代码分别放在不同物理页（`TaskHUST/TaskIS19/TaskMRSU/TaskAI23`）；
- 每个任务对应的 TSS 有不同 `CR3`（`PageDirBase1..4`）；
- `SetupPaging` 中把每套页表的 `LinearAddrDemo` 映射到不同物理页。

示意（逻辑）：

```text
CR3=PD1: 0x00401000 -> TaskHUST
CR3=PD2: 0x00401000 -> TaskIS19(实际显示 MRSU)
CR3=PD3: 0x00401000 -> TaskMRSU(实际显示 DIONYSUS)
CR3=PD4: 0x00401000 -> TaskAI23(实际显示 HELLO)
```

因此每个任务都执行 `call SelectorFlatC:LinearAddrDemo`，但因为地址空间不同，最终运行的是不同代码，屏幕同一位置出现不同字符串。

## 4. 关键代码模块解读

### 4.1 IDT 策略

当前 IDT 并未把全部向量都指向时钟处理器，而是分流：

- `0..31`：`ExceptionHandler`（异常时在屏幕打 `!` 并停机）；
- `0x20`：`ClockHandler`（仅调度）；
- 其余：`SpuriousHandler`（直接 `iretd`）。

这能避免异常和 IRQ 共用处理器导致的栈帧错乱。

### 4.2 分页映射关键点

`SetupPaging` 对四套页目录重复以下动作：

1. 初始化 PDE、PTE；
2. 计算 `LinearAddrDemo` 对应 PTE 位置；
3. 写入目标物理页地址（4 个任务页分别对应 4 套 CR3）。

这一段是“同址异页”机制成立的根本。

### 4.3 字符串任务实现

每个任务代码本质都是向显存 `0xB8000` 的同一坐标写字。当前已统一补空格到 8 列，避免长短字符串切换时残影。

## 5. 优先级调度证明（加权轮转）

调度序列：`0,0,0,0,1,1,1,2,2,3`，周期长度 10。

- 任务 0 每周期出现 4 次；
- 任务 1 每周期出现 3 次；
- 任务 2 每周期出现 2 次；
- 任务 3 每周期出现 1 次。

故长期频率比为 `4:3:2:1`。  
若机器保持默认 PIT 频率（约 18.2Hz）且每个 tick 都更新一次 `cur_task`，则每秒大约会完成 `18.2/10 ≈ 1.82` 个周期，对应粗略出现次数：

- 任务 0: `~7.3` 次/秒
- 任务 1: `~5.5` 次/秒
- 任务 2: `~3.6` 次/秒
- 任务 3: `~1.8` 次/秒

## 6. 实现难点与解决方法

### 难点 1：在 ISR 内直接 `jmp TSS` 容易导致三重故障

问题：任务恢复点可能落在 ISR 中间，破坏 `pop/iretd` 栈帧，出现回 BIOS/FreeDOS 现象。  
解决：ISR 只更新调度状态；任务在循环安全点调用 `YieldIfNeeded` 主动切换。

### 难点 2：异常与时钟共用处理器会放大故障

问题：异常带错误码，栈布局与 IRQ 不一致，若共用处理器容易错栈。  
解决：IDT 分流（`ExceptionHandler`/`ClockHandler`/`SpuriousHandler`）。

### 难点 3：TSS 栈指针配置错误会导致任务切换后崩溃

问题：`TSS_B/C/D` 的 `ESP` 若为 0，任务内 `call` 立即写坏栈。  
解决：确保 `TSS_B/C/D` 的 `ESP` 分别指向 `TopOfStackB/C/D`。

### 难点 4：字符串长度不同导致屏幕残影

问题：从长字符串切短字符串会留尾字。  
解决：每个任务显示后补空格，统一覆盖固定宽度（当前为 8 列）。

## 7. 运行与复现（本工程真实命令）

工程中没有可用 Makefile，实际使用脚本：

```bash
./work/scripts/run.sh LEVEL4 gui
```

该脚本内部实际执行：

1. `nasm work/src/level4/level4.asm -o work/build/LEVEL4.COM`
2. `mcopy -o -i work/img/pmtest.img work/build/LEVEL4.COM "::LEVEL4.COM"`
3. `bochs -q -f work/scripts/.bochsrc.runtime`

无界面模式：

```bash
./work/scripts/run.sh LEVEL4 headless
```

## 8. 可扩展方向

1. 将 `_sched_table` 参数化，支持运行时动态改权重。  
2. 把任务数从 4 扩展到 N（自动生成 LDT/TSS 与页映射）。  
3. 在当前加权轮转基础上实现严格优先级或 MLFQ。  
4. 将异常处理扩展为错误码显示（便于定位保护模式故障）。  

