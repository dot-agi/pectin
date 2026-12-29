// Compact Cortex-A72 LSE/LDAPR emulator.
.text
.balign 4

.macro masked src, mask, value
    ldr     w3, =\mask
    and     w2, \src, w3
    ldr     w3, =\value
    cmp     w2, w3
.endm

.global cpu_lacks_lse
cpu_lacks_lse:
    mrs     x1, midr_el1
    ubfx    w1, w1, #4, #12
    cmp     w1, #0xd08
    cset    w0, eq
    ret

// w1 = instruction. w8 width, w9 kind (-1 unknown), w10 opc.
decode:
    lsr     w8, w1, #30
    mov     w2, #1
    lsl     w8, w2, w8
    ubfx    w10, w1, #12, #3
    mov     w9, #-1
    masked  w1, 0x3f208c00, 0x38200000
    b.ne    1f
    mov     w9, #0
    ret
1:  masked  w1, 0x3f20fc00, 0x38208000
    b.ne    2f
    mov     w9, #1
    ret
2:  masked  w1, 0x3fa07c00, 0x08a07c00
    b.ne    3f
    mov     w9, #2
    ret
3:  masked  w1, 0xbfa07c00, 0x08207c00
    b.ne    4f
    mov     w9, #3
    cmp     w8, #8
    mov     w2, #16
    csel    w8, w2, w8, eq
    ret
4:  masked  w1, 0x3ffffc00, 0x38bfc000
    b.ne    5f
    mov     w9, #4
5:  ret

.global lse_instruction
lse_instruction:
    stp     x29, x30, [sp, #-16]!
    mov     w1, w0
    bl      decode
    cmp     w9, #0
    cset    w0, ge
    ldp     x29, x30, [sp], #16
    ret

get_reg:
    cmp     w2, #31
    b.eq    1f
    add     x3, x19, #8
    ldr     x0, [x3, w2, uxtw #3]
    ret
1:  mov     x0, xzr
    ret

get_base:
    cmp     w2, #31
    b.eq    1f
    add     x3, x19, #8
    ldr     x0, [x3, w2, uxtw #3]
    b       2f
1:  ldr     x0, [x19, #0x100]
2:  lsr     x1, x0, #55
    tbnz    w1, #0, 3f
    and     x0, x0, #0x00ffffffffffffff
3:  ret

set_reg:
    cmp     w2, #31
    b.eq    1f
    add     x3, x19, #8
    str     x4, [x3, w2, uxtw #3]
1:  ret

// x5 old, x6 operand -> x5
combine:
    cbz     w10, 1f
    cmp     w10, #1
    b.eq    2f
    cmp     w10, #2
    b.eq    3f
    cmp     w10, #3
    b.eq    4f
    lsl     w2, w8, #3
    neg     w2, w2
    add     w2, w2, #64
    lsl     x7, x5, x2
    lsl     x12, x6, x2
    cmp     w10, #4
    b.eq    5f
    cmp     w10, #5
    b.eq    6f
    cmp     w10, #6
    b.eq    7f
    cmp     x7, x12
    csel    x5, x5, x6, lo
    ret
1:  add     x5, x5, x6
    ret
2:  bic     x5, x5, x6
    ret
3:  eor     x5, x5, x6
    ret
4:  orr     x5, x5, x6
    ret
5:  cmp     x7, x12
    csel    x5, x5, x6, gt
    ret
6:  cmp     x7, x12
    csel    x5, x5, x6, lt
    ret
7:  cmp     x7, x12
    csel    x5, x5, x6, hi
    ret

.global emulate_el1_lse
emulate_el1_lse:
    stp     x29, x30, [sp, #-48]!
    stp     x19, x20, [sp, #16]
    stp     x21, x22, [sp, #32]
    mov     x19, x0
    mov     w20, w1
    bl      decode
    tbnz    w9, #31, 9f
    ubfx    w21, w20, #16, #5
    and     w22, w20, #31
    ubfx    w2, w20, #5, #5
    bl      get_base
    mov     x16, x0
    cmp     w9, #4
    b.ne    1f
    cmp     w8, #8
    b.ne    20f
    ldr     x4, [x16]
    b       2f
20: cmp     w8, #4
    b.ne    21f
    ldr     w4, [x16]
    b       2f
21: cmp     w8, #2
    b.ne    22f
    ldrh    w4, [x16]
    b       2f
22: ldrb    w4, [x16]
2:  dmb     ishld
    mov     w2, w22
    bl      set_reg
    b       8f
1:  mov     w2, w21
    bl      get_reg
    mov     x17, x0
3:  cmp     w9, #3
    b.eq    6f
    cmp     w8, #8
    b.ne    23f
    ldxr    x5, [x16]
    b       4f
23: cmp     w8, #4
    b.ne    24f
    ldxr    w5, [x16]
    b       4f
24: cmp     w8, #2
    b.ne    25f
    ldxrh   w5, [x16]
    b       4f
25: ldxrb   w5, [x16]
4:  mov     x15, x5
    cmp     w9, #1
    b.eq    5f
    cmp     w9, #2
    b.ne    10f
    cmp     x15, x17
    mov     x5, x15
    b.ne    11f
    mov     w2, w22
    bl      get_reg
    mov     x5, x0
    b       11f
5:  mov     x5, x17
    b       11f
10: mov     x6, x17
    bl      combine
11: cmp     w8, #8
    b.ne    26f
    stxr    w2, x5, [x16]
    b       12f
26: cmp     w8, #4
    b.ne    27f
    stxr    w2, w5, [x16]
    b       12f
27: cmp     w8, #2
    b.ne    28f
    stxrh   w2, w5, [x16]
    b       12f
28: stxrb   w2, w5, [x16]
12: cbnz    w2, 3b
    mov     x4, x15
    mov     w2, w22
    cmp     w9, #2
    csel    w2, w21, w22, eq
    bl      set_reg
    b       8f
6:  ldxp    x5, x6, [x16]
    cmp     w8, #16
    b.eq    13f
    ldxp    w5, w6, [x16]
13: mov     x15, x5
    mov     x14, x6
    add     w2, w21, #1
    bl      get_reg
    cmp     x15, x17
    ccmp    x14, x0, #0, eq
    mov     x5, x15
    mov     x6, x14
    b.ne    14f
    mov     w2, w22
    bl      get_reg
    mov     x5, x0
    add     w2, w22, #1
    bl      get_reg
    mov     x6, x0
14: stxp    w2, x5, x6, [x16]
    cmp     w8, #16
    b.eq    15f
    stxp    w2, w5, w6, [x16]
15: cbnz    w2, 3b
    mov     x4, x15
    mov     w2, w21
    bl      set_reg
    mov     x4, x14
    add     w2, w21, #1
    bl      set_reg
8:  ldr     x1, [x19, #0x108]
    add     x1, x1, #4
    str     x1, [x19, #0x108]
    mov     w0, #1
    b       16f
9:  mov     w0, #0
16: ldp     x21, x22, [sp, #32]
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #48
    ret

.global emulate_el0_lse
emulate_el0_lse:
    stp     x29, x30, [sp, #-128]!
    stp     x19, x20, [sp, #16]
    stp     x21, x22, [sp, #32]
    stp     x23, x24, [sp, #48]
    mov     x19, x0
    mov     w20, w1
    bl      decode
    tbnz    w9, #31, 9f
    ubfx    w21, w20, #16, #5
    and     w22, w20, #31
    ubfx    w2, w20, #5, #5
    bl      get_base
    mov     x23, x0
    and     x24, x23, #~7
    mov     w2, #0
    cmp     w9, #3
    b.ne    1f
    cmp     w8, #16
    b.ne    1f
    and     x24, x23, #~15
    mov     w2, #1
1:  str     w2, [sp, #112]
    mov     w7, #64
2:  msr     pan, #0
    mov     x0, x24
    add     x1, sp, #64
    ldr     w2, [sp, #112]
    bl      user_read
    msr     pan, #1
    cbnz    w0, 9f
    ldp     x11, x12, [sp, #64]
    stp     x11, x12, [sp, #80]
    stp     x11, x12, [sp, #96]
    sub     w13, w23, w24
    lsl     w13, w13, #3
    mov     x5, x11
    cmp     w8, #8
    b.hs    3f
    lsr     x5, x11, x13
    lsl     w3, w8, #3
    mov     x2, #1
    lsl     x2, x2, x3
    sub     x2, x2, #1
    and     x5, x5, x2
3:  mov     x14, x5
    cmp     w9, #4
    b.ne    4f
    mov     x4, x14
    mov     w2, w22
    bl      set_reg
    b       8f
4:  mov     w2, w21
    bl      get_reg
    mov     x6, x0
    cmp     w9, #3
    b.eq    6f
    cmp     w9, #1
    b.eq    5f
    cmp     w9, #2
    b.ne    10f
    cmp     x14, x6
    mov     x5, x14
    b.ne    11f
    mov     w2, w22
    bl      get_reg
    mov     x5, x0
    b       11f
5:  mov     x5, x6
    b       11f
10: bl      combine
11: ldr     x11, [sp, #96]
    cmp     w8, #8
    b.hs    12f
    lsl     w3, w8, #3
    mov     x2, #1
    lsl     x2, x2, x3
    sub     x2, x2, #1
    lsl     x4, x5, x13
    lsl     x2, x2, x13
    bic     x11, x11, x2
    and     x4, x4, x2
    orr     x11, x11, x4
    str     x11, [sp, #96]
    b       7f
12: str     x5, [sp, #96]
    b       7f
6:  add     w2, w21, #1
    bl      get_reg
    ldp     x11, x12, [sp, #80]
    cmp     x11, x6
    ccmp    x12, x0, #0, eq
    b.ne    7f
    mov     w2, w22
    bl      get_reg
    str     x0, [sp, #96]
    add     w2, w22, #1
    bl      get_reg
    str     x0, [sp, #104]
7:  msr     pan, #0
    mov     x0, x24
    add     x1, sp, #80
    add     x2, sp, #96
    ldr     w3, [sp, #112]
    bl      user_swap_llsc
    msr     pan, #1
    cbnz    w0, 9f
    ldp     x0, x1, [sp, #80]
    ldp     x2, x3, [sp, #64]
    cmp     x0, x2
    ccmp    x1, x3, #0, eq
    b.eq    13f
    subs    w7, w7, #1
    b.ne    2b
    b       9f
13: mov     x4, x14
    mov     w2, w22
    cmp     w9, #2
    ccmp    w9, #3, #4, ne
    csel    w2, w21, w22, eq
    bl      set_reg
    cmp     w9, #3
    b.ne    8f
    ldr     x4, [sp, #72]
    add     w2, w21, #1
    bl      set_reg
8:  ldr     x1, [x19, #0x108]
    add     x1, x1, #4
    str     x1, [x19, #0x108]
    mov     w0, #1
    b       16f
9:  mov     w0, #0
16: ldp     x23, x24, [sp, #48]
    ldp     x21, x22, [sp, #32]
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #128
    ret

.ltorg
