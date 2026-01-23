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
    addi t1, t0, 5
    li   t2, 15
    bne  t1, t2, test1_fail
test1_pass:
    li   a0, 'S'
    j    test1_print
test1_fail:
    li   a0, 'F'
test1_print:
PUTC_WAIT_1:
    lw   t4, 0(s8)
    beq  t4, zero, PUTC_WAIT_1
    sw   a0, 0(s11)

# -----------------------------
# Test 2: ADD
# -----------------------------
    li   t0, 20
    li   t1, 22
    add  t2, t0, t1
    li   t3, 42
    bne  t2, t3, test2_fail
test2_pass:
    li   a0, 'S'
    j    test2_print
test2_fail:
    li   a0, 'F'
test2_print:
PUTC_WAIT_2:
    lw   t4, 0(s8)
    beq  t4, zero, PUTC_WAIT_2
    sw   a0, 0(s11)
  # -----------------------------
  # Test 3: Function Call (jal/jalr)
  # -----------------------------
      li   t0, 7
      li   t1, 5
      jal  ra, add_func          # jal emits a link (call)
      li   t3, 12
      bne  t2, t3, test3_fail
  test3_pass:
      li   a0, 'S'
      j    test3_print
  test3_fail:
      li   a0, 'F'
  test3_print:
  PUTC_WAIT_3:
      lw   t4, 0(s8)
      beq  t4, zero, PUTC_WAIT_3
      sw   a0, 0(s11)
      j test_4

  add_func:
      add  t2, t0, t1
      jalr zero, ra, 0           # jalr uses the link (return)

# -----------------------------
# Test 4: BEQ
# -----------------------------
    test_4:
    li   t0, 50
    li   t1, 50
    beq  t0, t1, test4_pass
    li   a0, 'F'
    j    test4_print
test4_pass:
    li   a0, 'S'
test4_print:
PUTC_WAIT_4:
    lw   t4, 0(s8)
    beq  t4, zero, PUTC_WAIT_4
    sw   a0, 0(s11)

# -----------------------------
# Test 5: SLTIU
# -----------------------------
    li   t0, 100
    sltiu t1, t0, 10
    bne  t1, zero, test5_fail
test5_pass:
    li   a0, 'S'
    j    test5_print
test5_fail:
    li   a0, 'F'
test5_print:
PUTC_WAIT_5:
    lw   t4, 0(s8)
    beq  t4, zero, PUTC_WAIT_5
    sw   a0, 0(s11)


# -----------------------------
# Test 6: XOR
# -----------------------------
    # 10 ^ 12 = 6
    li   t0, 10
    li   t1, 12
    xor  t2, t0, t1
    li   t3, 6
    bne  t2, t3, test6_fail
test6_pass:
    li   a0, 'S'
    j    test6_print
test6_fail:
    li   a0, 'F'
test6_print:
PUTC_WAIT_6:
    lw   t4, 0(s8)
    beq  t4, zero, PUTC_WAIT_6
    sw   a0, 0(s11)

# -----------------------------
# Test 7: SRAI (arithmetic right shift)
# -----------------------------
    # (-8) >> 2 = -2 (sign-extended)
    li   t0, -8
    srai t1, t0, 2
    li   t2, -2
    bne  t1, t2, test7_fail
test7_pass:
    li   a0, 'S'
    j    test7_print
test7_fail:
    li   a0, 'F'
test7_print:
PUTC_WAIT_7:
    lw   t4, 0(s8)
    beq  t4, zero, PUTC_WAIT_7
    sw   a0, 0(s11)

# -----------------------------
# Test 8: SLTIU (true case)
# -----------------------------
    # 5 < 10 (unsigned) => t1 = 1
    li   t0, 5
    sltiu t1, t0, 10
    beq  t1, zero, test8_fail   # if zero -> fail
test8_pass:
    li   a0, 'S'
    j    test8_print
test8_fail:
    li   a0, 'F'
test8_print:
PUTC_WAIT_8:
    lw   t4, 0(s8)
    beq  t4, zero, PUTC_WAIT_8
    sw   a0, 0(s11)

# -----------------------------
# Test 9: BLT (signed)
# -----------------------------
    # -1 < 1  => branch taken
    li   t0, -1
    li   t1, 1
    blt  t0, t1, test9_pass
    li   a0, 'F'
    j    test9_print
test9_pass:
    li   a0, 'S'
test9_print:
PUTC_WAIT_9:
    lw   t4, 0(s8)
    beq  t4, zero, PUTC_WAIT_9
    sw   a0, 0(s11)

# -----------------------------
# Test 10: BGEU (unsigned)
# -----------------------------
    # 0xFFFFFFFF >= 1 (unsigned) => true
    li   t0, -1
    li   t1, 1
    bgeu t0, t1, test10_pass
    li   a0, 'F'
    j    test10_print
test10_pass:
    li   a0, 'S'
test10_print:
PUTC_WAIT_10:
    lw   t4, 0(s8)
    beq  t4, zero, PUTC_WAIT_10
    sw   a0, 0(s11)


# -----------------------------
# Test 12: DIV (signed) and REM (signed)  [RV32M]
# -----------------------------
    # 7 / -3 = -2 (trunc toward zero), 7 % -3 = 1 (remainder has sign of dividend)
    li   t0, 7
    li   t1, -3
    div  t2, t0, t1
    li   t3, -2
    bne  t2, t3, test12_fail_div
test12_pass_div:
    rem  t2, t0, t1
    li   t3, 1
    bne  t2, t3, test12_fail_rem
test12_pass:
    li   a0, 'S'
    j    test12_print
test12_fail_div:
    li   a0, 'F'
    j    test12_print
test12_fail_rem:
    li   a0, 'F'
test12_print:
PUTC_WAIT_12:
    lw   t4, 0(s8)
    beq  t4, zero, PUTC_WAIT_12
    sw   a0, 0(s11)



# -----------------------------
# Test 13: MUL (low 32 bits)  [RV32M]
# -----------------------------
    li   t0, 3
    li   t1, 4
    mul  t2, t0, t1
    li   t3, 0xC
    bne  t2, t3, test13_fail
test13_pass:
    li   a0, 'S'
    j    test13_print
test13_fail:
    li   a0, 'F'
test13_print:
PUTC_WAIT_13:
    lw   t4, 0(s8)
    beq  t4, zero, PUTC_WAIT_13
    sw   a0, 0(s11)

# -----------------------------
# Test 14: MULH (signed high 32 bits)  [RV32M]
# -----------------------------

    li   t0, 0x40000000
    li   t1, 4
    mulh t2, t0, t1
    li   t3, 1
    bne  t2, t3, test14_fail
test14_pass:
    li   a0, 'S'
    j    test14_print
test14_fail:
    li   a0, 'F'
test14_print:
PUTC_WAIT_14:
    lw   t4, 0(s8)
    beq  t4, zero, PUTC_WAIT_14
    sw   a0, 0(s11)

# -----------------------------
# Test 15: Loop with BNE (branch prediction test)
# -----------------------------
    # Count from 0 to 4, should loop 5 times total
    li   t0, 0              # counter
    li   t1, 5              # target count
    li   t2, 0              # accumulator (sum)
loop_start:
    add  t2, t2, t0         # sum += counter
    addi t0, t0, 1          # counter++
    bne  t0, t1, loop_start # branch back if counter != 5
    
    # Expected: t2 = 0+1+2+3+4 = 10
    li   t3, 10
    bne  t2, t3, test15_fail
test15_pass:
    li   a0, 'S'
    j    test15_print
test15_fail:
    li   a0, 'F'
test15_print:
PUTC_WAIT_15:
    lw   t4, 0(s8)
    beq  t4, zero, PUTC_WAIT_15
    sw   a0, 0(s11)

halt:
    j    halt
.data
.align 2
test_data: .word 0