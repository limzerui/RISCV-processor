.eqv MMIO_BASE 0xFFFF0000
.eqv UART_TX_READY_OFF 0x08
.eqv UART_TX_OFF 0x0C

.text
.globl _start
_start:
    li   s0, MMIO_BASE
    addi s8, s0, UART_TX_READY_OFF
    addi s11, s0, UART_TX_OFF

# -----------------------------
# Test 1: ADDI
# -----------------------------
    li   t0, 10
    nop
    nop
    nop
    addi t1, t0, 5
    nop
    nop
    nop
    li   t2, 15
    nop
    nop
    nop
    bne  t1, t2, test1_fail
    nop
    nop              # 2 NOPs after branch
test1_pass:
    li   a0, 'S'
    j    test1_print
    nop
    nop
    nop
    nop
test1_fail:
    li   a0, 'F'
    nop
    nop
    nop
test1_print:
PUTC_WAIT_1:
    lw   t4, 0(s8)
    nop
    nop
    nop
    beq  t4, zero, PUTC_WAIT_1
    nop
    nop
    nop
    nop
    sw   a0, 0(s11)
    nop
    nop

# -----------------------------
# Test 2: ADD
# -----------------------------
    li   t0, 20
    li   t1, 22
    nop
    nop
    nop
    add  t2, t0, t1
    nop
    nop
    nop
    li   t3, 42
    nop
    nop
    nop
    bne  t2, t3, test2_fail
    nop
    nop
test2_pass:
    li   a0, 'S'
    nop
    nop
    nop
    j    test2_print
    nop
    nop
    nop
test2_fail:
    li   a0, 'F'
test2_print:
PUTC_WAIT_2:
    lw   t4, 0(s8)
    nop
    nop
    nop
    beq  t4, zero, PUTC_WAIT_2
    nop
    nop
    nop
    sw   a0, 0(s11)
  # -----------------------------
  # Test 3: Function Call (jal/jalr)
  # -----------------------------
      li   t0, 7
      li   t1, 5
      nop
      nop
      nop
      jal  ra, add_func          # jal emits a link (call)
      nop
      nop
      nop
      li   t3, 12
      nop
      nop
      nop
      bne  t2, t3, test3_fail
      nop
      nop
  test3_pass:
      li   a0, 'S'
      j    test3_print
      nop
      nop
      nop
  test3_fail:
      li   a0, 'F'
      nop
      nop
      nop
  test3_print:
  PUTC_WAIT_3:
      lw   t4, 0(s8)
      nop
      nop
      nop
      beq  t4, zero, PUTC_WAIT_3
      nop
      nop
      nop
      nop
      sw   a0, 0(s11)
      nop
      nop
      nop
      j test_4
      nop
      nop
      nop
      nop

  add_func:
      add  t2, t0, t1
      nop
      nop
      nop
      jalr zero, ra, 0           # jalr uses the link (return)
      nop
      nop
      nop
      nop
# -----------------------------
# Test 4: BEQ
# -----------------------------
    test_4:
    li   t0, 50
    li   t1, 50
    nop
    nop
    nop
    beq  t0, t1, test4_pass
    nop
    nop
    nop
    nop
    li   a0, 'F'
    j    test4_print
test4_pass:
    li   a0, 'S'
test4_print:
PUTC_WAIT_4:
    lw   t4, 0(s8)
    nop
    nop
    nop
    nop
    beq  t4, zero, PUTC_WAIT_4
    nop
    nop
    nop
    nop
    sw   a0, 0(s11)

# -----------------------------
# Test 5: SLTIU
# -----------------------------
    li   t0, 100
    sltiu t1, t0, 10
    nop
    nop
    nop
    bne  t1, zero, test5_fail
    nop
    nop
test5_pass:
    li   a0, 'S'
    nop
    nop
    nop
    j    test5_print
    nop
    nop
    nop
    nop
test5_fail:
    li   a0, 'F'
test5_print:
PUTC_WAIT_5:
    lw   t4, 0(s8)
    nop
    nop
    nop
    beq  t4, zero, PUTC_WAIT_5
    nop
    nop
    nop
    nop
    sw   a0, 0(s11)


# -----------------------------
# Test 6: XOR
# -----------------------------
    # 10 ^ 12 = 6
    li   t0, 10
    li   t1, 12
    nop
    nop
    nop
    xor  t2, t0, t1
    nop
    nop
    nop
    li   t3, 6
    nop
    nop
    nop
    bne  t2, t3, test6_fail
    nop
    nop
test6_pass:
    li   a0, 'S'
    nop
    nop
    nop
    nop
    j    test6_print
    nop
    nop
test6_fail:
    li   a0, 'F'
test6_print:
PUTC_WAIT_6:
    lw   t4, 0(s8)
    nop
    nop
    nop
    beq  t4, zero, PUTC_WAIT_6
    nop
    nop
    nop
    sw   a0, 0(s11)

# -----------------------------
# Test 7: SRAI (arithmetic right shift)
# -----------------------------
    # (-8) >> 2 = -2 (sign-extended)
    li   t0, -8
    nop
    nop
    nop
    srai t1, t0, 2
    nop
    nop
    nop
    li   t2, -2
    nop
    nop
    nop
    bne  t1, t2, test7_fail
    nop
    nop
test7_pass:
    li   a0, 'S'
    j    test7_print
    nop
    nop
test7_fail:
    li   a0, 'F'
test7_print:
PUTC_WAIT_7:
    lw   t4, 0(s8)
    nop
    nop
    nop
    beq  t4, zero, PUTC_WAIT_7
    nop
    nop
    nop
    sw   a0, 0(s11)
    nop
    nop
    nop
    nop

# -----------------------------
# Test 8: SLTIU (true case)
# -----------------------------
    # 5 < 10 (unsigned) => t1 = 1
    li   t0, 5
    nop
    nop
    nop
    sltiu t1, t0, 10
    nop
    nop
    nop
    beq  t1, zero, test8_fail   # if zero -> fail
    nop
    nop
    nop
    nop
test8_pass:
    li   a0, 'S'
    nop
    nop
    nop
    nop
    j    test8_print
    nop
    nop
    nop
    nop
test8_fail:
    li   a0, 'F'
test8_print:
PUTC_WAIT_8:
    lw   t4, 0(s8)
    nop
    nop
    nop
    nop
    beq  t4, zero, PUTC_WAIT_8
    nop
    nop
    nop
    nop
    sw   a0, 0(s11)
    nop
    nop
    nop

# -----------------------------
# Test 9: BLT (signed)
# -----------------------------
    # -1 < 1  => branch taken
    li   t0, -1
    li   t1, 1
    nop
    nop
    nop
    blt  t0, t1, test9_pass
    nop
    nop
    nop
    nop
    li   a0, 'F'
    j    test9_print
    nop
    nop
    nop
    nop
test9_pass:
    li   a0, 'S'
test9_print:
PUTC_WAIT_9:
    lw   t4, 0(s8)
    nop
    nop
    nop
    beq  t4, zero, PUTC_WAIT_9
    nop
    nop
    nop
    sw   a0, 0(s11)
    nop
    nop
    nop

# -----------------------------
# Test 10: BGEU (unsigned)
# -----------------------------
    # 0xFFFFFFFF >= 1 (unsigned) => true
    li   t0, -1
    li   t1, 1
    nop
    nop
    nop
    bgeu t0, t1, test10_pass
    nop
    nop
    nop
    nop
    li   a0, 'F'
    j    test10_print
    nop
    nop
    nop
    nop
test10_pass:
    li   a0, 'S'
test10_print:
PUTC_WAIT_10:
    lw   t4, 0(s8)
    nop
    nop
    nop
    beq  t4, zero, PUTC_WAIT_10
    nop
    nop
    nop
    sw   a0, 0(s11)
    nop
    nop
    nop
    nop


# -----------------------------
# Test 12: DIV (signed) and REM (signed)  [RV32M]
# -----------------------------
    # 7 / -3 = -2 (trunc toward zero), 7 % -3 = 1 (remainder has sign of dividend)
    li   t0, 7
    li   t1, -3
    nop
    nop
    nop
    div  t2, t0, t1
    nop
    nop
    nop
    nop
    li   t3, -2
    nop
    nop
    nop
    bne  t2, t3, test12_fail_div
    nop
    nop
    nop
    nop
test12_pass_div:
    rem  t2, t0, t1
    nop
    nop
    nop
    nop
    li   t3, 1
    nop
    nop
    nop
    nop
    bne  t2, t3, test12_fail_rem
    nop
    nop
    nop
    nop
test12_pass:
    li   a0, 'S'
    j    test12_print
    nop
    nop
test12_fail_div:
    li   a0, 'F'
    j    test12_print
    nop
    nop
    nop
    nop
test12_fail_rem:
    li   a0, 'F'
test12_print:
PUTC_WAIT_12:
    lw   t4, 0(s8)
    nop
    nop
    nop
    beq  t4, zero, PUTC_WAIT_12
    nop
    nop
    nop
    nop
    sw   a0, 0(s11)



# -----------------------------
# Test 13: MUL (low 32 bits)  [RV32M]
# -----------------------------
    li   t0, 3
    li   t1, 4
    nop
    nop
    nop
    mul  t2, t0, t1
    nop
    nop
    nop
    li   t3, 0xC
    nop
    nop
    nop
    bne  t2, t3, test13_fail
    nop
    nop
    nop
test13_pass:
    li   a0, 'S'
    j    test13_print
    nop
    nop
    nop
test13_fail:
    li   a0, 'F'
    nop
    nop
    nop
test13_print:
PUTC_WAIT_13:
    lw   t4, 0(s8)
    nop
    nop
    nop
    beq  t4, zero, PUTC_WAIT_13
    nop
    nop
    nop
    sw   a0, 0(s11)
    nop
    nop
    nop

# -----------------------------
# Test 14: MULH (signed high 32 bits)  [RV32M]
# -----------------------------

    li   t0, 0x40000000
    li   t1, 4
    nop
    nop
    nop
    mulh t2, t0, t1
    nop
    nop
    nop
    li   t3, 1
    nop
    nop
    nop
    bne  t2, t3, test14_fail
    nop
    nop
    nop
test14_pass:
    li   a0, 'S'
    j    test14_print
    nop
    nop
    nop
test14_fail:
    li   a0, 'F'
    nop
    nop
    nop
test14_print:
PUTC_WAIT_14:
    lw   t4, 0(s8)
    nop
    nop
    nop
    beq  t4, zero, PUTC_WAIT_14
    nop
    nop
    nop
    sw   a0, 0(s11)
    nop
    nop
    nop



halt:
    j    halt
.data
.align 2
test_data: .word 0
