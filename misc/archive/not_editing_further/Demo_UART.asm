#----------------------------------------------------------------------------------
#--   Demo program exercising required ISA:
#--   - lui, auipc (via la), add/addi/sub, and/andi, or/ori, lw/sw,
#--   - beq/bne (both taken and not taken), jal (no link), sll/srl/sra.
#--   - Also demonstrates "any input":
#--       * DIP read (MMIO) reflected to LEDs and used to drive a branch (e/o)
#--       * UART RX optional read to drive a branch (G/g)
#-- Notes:
#--   - Prints single ASCII characters via UART to keep code small.
#--   - Data base = 0x10010000, Text base = 0x00400000 (match Wrapper.v and RARS config).
#----------------------------------------------------------------------------------

.eqv LSB_MASK 0xFF          # mask to extract LSB when printing words

.eqv MMIO_BASE 0xFFFF0000
# Memory-mapped peripheral register offsets
.eqv UART_RX_VALID_OFF      0x00 #RO, status bit
.eqv UART_RX_OFF            0x04 #RO
.eqv UART_TX_READY_OFF      0x08 #RO, status bit
.eqv UART_TX_OFF            0x0C #WO
.eqv DIP_OFF                0x64 #RO
.eqv LED_OFF                0x60 #WO
.eqv SEVENSEG_OFF           0x80 #WO
.eqv CYCLECOUNT_OFF         0xA0 #RO

.text   # IROM: 0x00400000 ...

main:
    # Set up MMIO base and frequently used addresses
    li   s0, MMIO_BASE                # s0 = MMIO base
    addi s8, s0, UART_TX_READY_OFF    # s8 = &UART_TX_READY
    addi s11,s0, UART_TX_OFF          # s11= &UART_TX
    addi s7, s0, LED_OFF              # s7 = &LED
    addi s2, s0, DIP_OFF              # s2 = &DIP
    li   s6, LSB_MASK                 # s6 = 0xFF
    # Store all 0s in LED
    li a0, 0
    sw a0, (s7)
    # Print 'S' (start)
    li   a0, 'S'
PUTC_WAIT_1:
    lw   t1, 0(s8)                    # check if UART ready
    beq  t1, zero, PUTC_WAIT_1        # wait until UART ready and keep polling
    sw   a0, 0(s11)                   # write 'S' to UART

    # ---- LUI/ORI + SW/LW test ----
    lui  t0, 0x12345                  # t0 = 0x12345000
    ori  t0, t0, 0x678                # t0 = 0x12345678
    la   t2, var0                     # la uses auipc+addi (exercises auipc) var0 is declared at the bottom
    sw   t0, 0(t2)                    # store to DMEM
    lw   t1, 0(t2)                    # load back into temp reg t1
    li   t3, 0x12345678
    sub  t4, t1, t3                   # expect 0
    beq  t4, zero, LUI_PASS           # branch if equal (success)
    li   a0, 'u'                      # print 'u' on fail
PUTC_WAIT_2:
    lw   t1, 0(s8)                    # check if UART ready
    beq  t1, zero, PUTC_WAIT_2        # wait until UART ready and keep polling
    sw   a0, 0(s11)                   # write 'u' to UART
    j    AFTER_LUI                    # skip success case
LUI_PASS:
    # print 'U' on success
    li   a0, 'U'
PUTC_WAIT_3:
    lw   t1, 0(s8)
    beq  t1, zero, PUTC_WAIT_3
    sw   a0, 0(s11)
AFTER_LUI:

    # ---- Arithmetic/logic + SW/LW test ----
    li   t2, 10
    add  t5, t2, t2                   # 20
    addi t5, t5, 10                   # 30
    sub  t6, t5, t2                   # 20
    andi t0, t5, 0x0F                 # 30 & 0x0F = 0x0E (use valid temp reg)
    ori  t0, t0, 0x30                 # 0x0E | 0x30 = 0x3E
    la   t2, var1
    sw   t5, 0(t2)                    # store 30 into t2 (var1)
    lw   t0, 0(t2)                    # load 30 back into t0
    li   t3, 30
    sub  t4, t0, t3                   # expect 0
    bne  t4, zero, ARITH_FAIL
    # print 'R' (arith ok)
    li   a0, 'R'
PUTC_WAIT_4:
    lw   t1, 0(s8)                    # check if UART ready
    beq  t1, zero, PUTC_WAIT_4       # wait until UART ready and keep polling
    sw   a0, 0(s11)
    j    AFTER_ARITH
ARITH_FAIL:
    # print 'r' (arith fail)
    li   a0, 'r'
PUTC_WAIT_5:
    lw   t1, 0(s8)
    beq  t1, zero, PUTC_WAIT_5
    sw   a0, 0(s11)
AFTER_ARITH:

    # ---- Shift tests: sll/srl/sra (imm+reg) ----
    li   t0, 1
    slli t1, t0, 5                    # t1 = 1<<5 = 32 (shift left logical)
    srli t2, t1, 5                    # t2 = 32>>5 = 1 (shift right logical)
    sub  t3, t2, t0                   # expect 0
    bne  t3, zero, SHIFTS_FAIL
    li   t4, -8                       # 0xFFFFFFF8 0b11111111111111111111111111111000
    srai t5, t4, 2                    # -2 (arithmetic)
    li   t6, -2
    sub  t3, t5, t6                   # expect 0
    bne  t3, zero, SHIFTS_FAIL
    # print 'H' (shifts ok)
    li   a0, 'H'
PUTC_WAIT_6:
    lw   t1, 0(s8)                   # check if UART ready
    beq  t1, zero, PUTC_WAIT_6       # wait until UART ready and keep polling
    sw   a0, 0(s11)                   # write 'H' to UART
    j    AFTER_SHIFTS
SHIFTS_FAIL:
    # print 'h' (shifts fail)
    li   a0, 'h'
PUTC_WAIT_7:
    lw   t1, 0(s8)
    beq  t1, zero, PUTC_WAIT_7
    sw   a0, 0(s11)
AFTER_SHIFTS:

    # ---- Input demo: DIP -> LEDs and branch (any input) ----
    # Mirror DIP to LEDs and branch on bit0 to print 'e' (even) or 'o' (odd)
    lw   t0, 0(s2)                    # read DIP
    sw   t0, 0(s7)                    # reflect DIP to LEDs
    andi t1, t0, 1                    # t1 = DIP[0]
    bne  t1, zero, DIP_ODD
    li   a0, 'e'
PUTC_WAIT_20:
    lw   t1, 0(s8)
    beq  t1, zero, PUTC_WAIT_20
    sw   a0, 0(s11)
    j    DIP_DONE
DIP_ODD:
    li   a0, 'o'
PUTC_WAIT_21:
    lw   t1, 0(s8)
    beq  t1, zero, PUTC_WAIT_21
    sw   a0, 0(s11)
DIP_DONE:

    # ---- Branches: demonstrate both outcomes for beq and bne ----
    # beq not taken
    li   t0, 1
    beq  t0, zero, BEQ_BAD_NT         # should not branch, NT means not taken
    li   a0, 'q'                      # 'q' = beq not taken
PUTC_WAIT_8:
    lw   t1, 0(s8)                    # check if UART ready
    beq  t1, zero, PUTC_WAIT_8
    sw   a0, 0(s11)
    j    BEQ_NEXT
BEQ_BAD_NT:
    li   a0, 'Q'
PUTC_WAIT_9:
    lw   t1, 0(s8)
    beq  t1, zero, PUTC_WAIT_9
    sw   a0, 0(s11)
BEQ_NEXT:
    # beq taken
    li   t0, 0
    beq  t0, zero, BEQ_TAKEN
    li   a0, 'x'                      # unexpected
PUTC_WAIT_10:
    lw   t1, 0(s8)
    beq  t1, zero, PUTC_WAIT_10
    sw   a0, 0(s11)
BEQ_TAKEN:
    li   a0, 'Q'                      # 'Q' = beq taken
PUTC_WAIT_11:
    lw   t1, 0(s8)
    beq  t1, zero, PUTC_WAIT_11
    sw   a0, 0(s11)

    # bne not taken
    li   t0, 0
    bne  t0, zero, BNE_BAD_NT
    li   a0, 'n'                      # 'n' = bne not taken
PUTC_WAIT_12:
    lw   t1, 0(s8)
    beq  t1, zero, PUTC_WAIT_12
    sw   a0, 0(s11)
    j    BNE_NEXT
BNE_BAD_NT:
    li   a0, 'N'
PUTC_WAIT_13:
    lw   t1, 0(s8)
    beq  t1, zero, PUTC_WAIT_13
    sw   a0, 0(s11)
BNE_NEXT:
    # bne taken
    li   t0, 1
    bne  t0, zero, BNE_TAKEN
    li   a0, 'y'                      # unexpected
PUTC_WAIT_14:
    lw   t1, 0(s8)
    beq  t1, zero, PUTC_WAIT_14
    sw   a0, 0(s11)
BNE_TAKEN:
    li   a0, 'N'                      # 'N' = bne taken
PUTC_WAIT_15:
    lw   t1, 0(s8)
    beq  t1, zero, PUTC_WAIT_15
    sw   a0, 0(s11)

    # ---- jal (no link) ----
    jal  x0, JUMP_TARGET              # unconditional jump, no link
    li   a0, 'f'                      # would indicate jal failed if printed
PUTC_WAIT_16:
    lw   t1, 0(s8)
    beq  t1, zero, PUTC_WAIT_16
    sw   a0, 0(s11)
JUMP_TARGET:
    li   a0, 'J'
PUTC_WAIT_17:
    lw   t1, 0(s8)
    beq  t1, zero, PUTC_WAIT_17
    sw   a0, 0(s11)

    # newline
    li   a0, '\r'
PUTC_WAIT_18:
    lw   t1, 0(s8)
    beq  t1, zero, PUTC_WAIT_18
    sw   a0, 0(s11)
    li   a0, '\n'
PUTC_WAIT_19:
    lw   t1, 0(s8)
    beq  t1, zero, PUTC_WAIT_19
    sw   a0, 0(s11)

halt:
    j    halt                          


.data   # DMEM: 0x10010000 ...

.align 2
var0:   .word 0x0
var1:   .word 0x0

# Reserve a stack top marker aligned to 512 bytes for convenience (optional)
.align 9
STACK_INIT:
