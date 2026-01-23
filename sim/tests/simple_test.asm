# simple_test.asm: A comprehensive test program for a RISC-V CPU.
# This program tests a variety of instructions and prints 'S' for success
# or 'F' for failure for each test to the UART console.

.eqv MMIO_BASE 0xFFFF0000
.eqv UART_TX_READY_OFF 0x08
.eqv UART_TX_OFF 0x0C

.text
.globl _start

# Provide simple delay macros to tolerate pipeline hazards in RV2 (no forwarding).
.macro dly1
    addi zero, zero, 0
.end_macro

.macro dly2
    dly1
    dly1
.end_macro

.macro dly4
    dly1
    dly1
    dly1
    dly1
.end_macro

_start:
    # --- Setup MMIO base addresses ---
    li   s0, MMIO_BASE
    dly2
    addi s8, s0, UART_TX_READY_OFF    # s8 = address of UART TX ready flag
    addi s11, s0, UART_TX_OFF         # s11 = address of UART TX data register

    # -----------------------------
    # Test 1: ADDI instruction
    # Checks if 10 + 5 = 15.
    # -----------------------------
    li   t0, 10                      # t0 = 10
    dly2
    addi t1, t0, 5                   # t1 = t0 + 5
    dly2
    li   t2, 15                      # t2 = 15 (expected result)
    dly2
    bne  t1, t2, test1_fail          # Branch if result is not 15
    dly4
    li   a0, 'S'                     # Success
    j    test1_print
    dly4
test1_fail:
    li   a0, 'F'                     # Fail
test1_print:
PUTC_WAIT_1:
    lw   t4, 0(s8)                   # Wait for UART to be ready
    dly2
    beq  t4, zero, PUTC_WAIT_1
    dly4
    sw   a0, 0(s11)                  # Print result

    # -----------------------------
    # Test 2: ADD instruction
    # Checks if 20 + 22 = 42.
    # -----------------------------
    li   t0, 20                      # t0 = 20
    dly2
    li   t1, 22                      # t1 = 22
    dly2
    add  t2, t0, t1                  # t2 = t0 + t1
    li   t3, 42                      # t3 = 42 (expected result)
    dly2
    bne  t2, t3, test2_fail          # Branch if result is not 42
    dly4
    li   a0, 'S'                     # Success
    j    test2_print
    dly4
test2_fail:
    li   a0, 'F'                     # Fail
test2_print:
PUTC_WAIT_2:
    lw   t4, 0(s8)
    dly2
    beq  t4, zero, PUTC_WAIT_2
    dly4
    sw   a0, 0(s11)

    # -----------------------------
    # Test 3: SW and LW instructions
    # Stores a value to memory and loads it back.
    # -----------------------------
    la   t0, test_data               # Load address of test_data
    dly2
    li   t1, 123                     # Value to store
    dly2
    sw   t1, 0(t0)                   # Store 123 in memory
    dly2
    lw   t2, 0(t0)                   # Load value back from memory
    dly2
    bne  t1, t2, test3_fail          # Branch if loaded value is not 123
    dly4
    li   a0, 'S'                     # Success
    j    test3_print
    dly4
test3_fail:
    li   a0, 'F'                     # Fail
test3_print:
PUTC_WAIT_3:
    lw   t4, 0(s8)
    dly2
    beq  t4, zero, PUTC_WAIT_3
    dly4
    sw   a0, 0(s11)

    # -----------------------------
    # Test 4: BEQ instruction (branch taken)
    # Checks if 50 == 50.
    # -----------------------------
    li   t0, 50
    dly2
    li   t1, 50
    dly2
    beq  t0, t1, test4_pass          # Branch should be taken
    dly4
    # This part should be skipped
    li   a0, 'F'                     # Fail if branch not taken
    j    test4_print
    dly4
test4_pass:
    li   a0, 'S'                     # Success if branch is taken
test4_print:
PUTC_WAIT_4:
    lw   t4, 0(s8)
    dly2
    beq  t4, zero, PUTC_WAIT_4
    dly4
    sw   a0, 0(s11)

    # -----------------------------
    # Test 5: SLTIU instruction
    # Checks if 100 < 10 (unsigned) is false.
    # -----------------------------
    li   t0, 100
    dly2
    sltiu t1, t0, 10                 # t1 = (100 < 10) ? 1 : 0. Should be 0.
    dly2
    bne  t1, zero, test5_fail        # Branch if result is not 0
    dly4
    li   a0, 'S'
    j    test5_print
    dly4
test5_fail:
    li   a0, 'F'
test5_print:
PUTC_WAIT_5:
    lw   t4, 0(s8)
    dly2
    beq  t4, zero, PUTC_WAIT_5
    dly4
    sw   a0, 0(s11)

    # -----------------------------
    # Test 6: BLT instruction (branch taken)
    # Checks if -1 < 1 (signed).
    # -----------------------------
    li   t0, -1
    dly2
    li   t1, 1
    dly2
    blt  t0, t1, test6_pass          # Branch should be taken
    dly4
    li   a0, 'F'                     # Fail if branch not taken
    j    test6_print
    dly4
test6_pass:
    li   a0, 'S'                     # Success if branch is taken
test6_print:
PUTC_WAIT_6:
    lw   t4, 0(s8)
    dly2
    beq  t4, zero, PUTC_WAIT_6
    dly4
    sw   a0, 0(s11)

    # -----------------------------
    # Test 7: JAL with linking
    # Jumps to a target and checks if the return address is correct.
    # -----------------------------
    la   t0, return_addr_jal         # Load the expected return address
    dly2
    jal  ra, jal_target              # Jump to jal_target, ra = PC + 4
    dly4
return_addr_jal:
    # jal_target will check if ra is correct and place 'S' or 'F' in a0
PUTC_WAIT_7:
    lw   t4, 0(s8)
    dly2
    beq  t4, zero, PUTC_WAIT_7
    dly4
    sw   a0, 0(s11)

    # -----------------------------
    # Test 8: DIV instruction
    # Checks if -10 / 3 = -3 (signed).
    # -----------------------------
    li   t0, -10
    dly2
    li   t1, 3
    dly2
    div  t2, t0, t1                  # t2 = -10 / 3
    dly2
    li   t3, -3                      # Expected result
    dly2
    bne  t2, t3, test8_fail          # Branch if result is not -3
    dly4
    li   a0, 'S'
    j    test8_print
    dly4
test8_fail:
    li   a0, 'F'
test8_print:
PUTC_WAIT_8:
    lw   t4, 0(s8)
    dly2
    beq  t4, zero, PUTC_WAIT_8
    dly4
    sw   a0, 0(s11)

    # -----------------------------
    # Test 9: XOR and XORI
    # Checks 10 ^ 12 = 6
    # -----------------------------
    li   t0, 10                      # t0 = 10
    dly2
    li   t1, 12                      # t1 = 12
    dly2
    xor  t2, t0, t1                  # t2 = t0 ^ t1
    li   t3, 6                       # Expected result
    dly2
    bne  t2, t3, test9_fail          # Check XOR
    dly4
    dly2
    xori t2, t0, 12                  # t2 = t0 ^ 12
    dly2
    bne  t2, t3, test9_fail          # Check XORI
    dly4
    li   a0, 'S'
    j    test9_print
    dly4
test9_fail:
    li   a0, 'F'
test9_print:
PUTC_WAIT_9:
    lw   t4, 0(s8)
    dly2
    beq  t4, zero, PUTC_WAIT_9
    dly4
    sw   a0, 0(s11)

    # -----------------------------
    # Test 10: SLT and SLTI
    # Checks signed less than.
    # -----------------------------
    li   t0, -5
    dly2
    li   t1, 5
    dly2
    slt  t2, t0, t1                  # t2 = (-5 < 5) ? 1 : 0. Should be 1.
    li   t3, 1
    dly2
    bne  t2, t3, test10_fail         # Check SLT
    dly4
    dly2
    slti t2, t1, -1                  # t2 = (5 < -1) ? 1 : 0. Should be 0.
    dly2
    bnez t2, test10_fail             # Check SLTI
    dly4
    li   a0, 'S'
    j    test10_print
    dly4
test10_fail:
    li   a0, 'F'
test10_print:
PUTC_WAIT_10:
    lw   t4, 0(s8)
    dly2
    beq  t4, zero, PUTC_WAIT_10
    dly4
    sw   a0, 0(s11)

    # -----------------------------
    # Test 11: Shift Instructions (SLLI, SRLI, SRAI)
    # -----------------------------
    li   t0, 10
    dly2
    slli t1, t0, 2                   # t1 = 10 << 2 = 40
    li   t2, 40
    dly2
    bne  t1, t2, test11_fail         # Check SLLI
    dly4
    dly2
    srli t1, t1, 1                   # t1 = 40 >> 1 = 20
    li   t2, 20
    dly2
    bne  t1, t2, test11_fail         # Check SRLI
    dly4
    dly2
    li   t0, -8                      # t0 = 0xFFFFFFF8
    dly2
    srai t1, t0, 2                   # t1 = -8 >> 2 (arithmetic) = -2
    li   t2, -2
    dly2
    bne  t1, t2, test11_fail         # Check SRAI
    dly4
    li   a0, 'S'
    j    test11_print
    dly4
test11_fail:
    li   a0, 'F'
test11_print:
PUTC_WAIT_11:
    lw   t4, 0(s8)
    dly2
    beq  t4, zero, PUTC_WAIT_11
    dly4
    sw   a0, 0(s11)

    # -----------------------------
    # Test 12: BGE and BGEU
    # -----------------------------
    li   t0, 10
    dly2
    li   t1, -10
    dly2
    bge  t0, t1, bge_pass            # 10 >= -10 (signed), should be taken
    dly4
    li   a0, 'F'
    j    test12_print
    dly4
bge_pass:
    li   t0, 20
    dly2
    li   t1, 10
    dly2
    bgeu t0, t1, bgeu_pass           # 20 >= 10 (unsigned), should be taken
    dly4
    li   a0, 'F'
    j    test12_print
    dly4
bgeu_pass:
    li   a0, 'S'
test12_print:
PUTC_WAIT_12:
    lw   t4, 0(s8)
    dly2
    beq  t4, zero, PUTC_WAIT_12
    dly4
    sw   a0, 0(s11)

    # -----------------------------
    # Test 13: JALR with linking
    # -----------------------------
    la   t0, jalr_target             # Load address of the target
    dly2
    jalr ra, 0(t0)                   # Jump, ra = PC + 4
    dly4
return_addr_jalr:
    dly1
PUTC_WAIT_13:
    lw   t4, 0(s8)
    dly2
    beq  t4, zero, PUTC_WAIT_13
    dly4
    sw   a0, 0(s11)

    # -----------------------------
    # Test 14: MULH and MULHU (Simpler)
    # -----------------------------
    # Test mulh: 0x40000000 * 4 = 0x100000000. Upper 32 bits should be 1.
    li   t0, 0x40000000
    dly2
    li   t1, 4
    dly2
    mulh t2, t0, t1
    li   t3, 1
    dly2
    bne  t2, t3, test14_fail
    dly4

    # Test mulhu: 0x80000000 * 2 = 0x100000000. Upper 32 bits should be 1.
    li   t0, 0x80000000
    dly2
    li   t1, 2
    dly2
    mulhu t2, t0, t1
    li   t3, 1
    dly2
    bne  t2, t3, test14_fail
    dly4
    li   a0, 'S'
    j    test14_print
    dly4
test14_fail:
    li   a0, 'F'
test14_print:
PUTC_WAIT_14:
    lw   t4, 0(s8)
    dly2
    beq  t4, zero, PUTC_WAIT_14
    dly4
    sw   a0, 0(s11)

    # -----------------------------
    # Test 15: REM and REMU
    # -----------------------------
    li   t0, -10
    dly2
    li   t1, 3
    dly2
    rem  t2, t0, t1                  # Remainder of -10 / 3 = -1
    li   t3, -1
    dly2
    bne  t2, t3, test15_fail         # Check REM
    dly4
    dly2
    li   t0, 10
    dly2
    remu t2, t0, t1                  # Remainder of 10 / 3 = 1
    li   t3, 1
    dly2
    bne  t2, t3, test15_fail         # Check REMU
    dly4
    li   a0, 'S'
    j    test15_print
    dly4
test15_fail:
    li   a0, 'F'
test15_print:
PUTC_WAIT_15:
    lw   t4, 0(s8)
    dly2
    beq  t4, zero, PUTC_WAIT_15
    dly4
    sw   a0, 0(s11)

    # -----------------------------
    # Print newline and halt
    # -----------------------------
    li   a0, 0x0D
PUTC_WAIT_NL1:
    lw   t4, 0(s8)
    dly2
    beq  t4, zero, PUTC_WAIT_NL1
    dly4
    sw   a0, 0(s11)
    li   a0, 0x0A
PUTC_WAIT_NL2:
    lw   t4, 0(s8)
    dly2
    beq  t4, zero, PUTC_WAIT_NL2
    dly4
    sw   a0, 0(s11)

halt:
    j    halt
    dly4
    dly1

# --- Subroutines for Jump Tests ---

jal_target:
    la   t1, return_addr_jal         # Load expected return address
    dly2
    bne  ra, t1, jal_fail_link       # Check if ra is correct
    dly4
    li   a0, 'S'                     # Success
    jr   ra                          # Return
    dly4
    dly1
jal_fail_link:
    li   a0, 'F'                     # Fail
    jr   ra                          # Return
    dly4
    dly1

jalr_target:
    la   t1, return_addr_jalr        # Load expected return address
    dly2
    bne  ra, t1, jalr_fail_link      # Check if ra is correct
    dly4
    li   a0, 'S'                     # Success
    jr   ra                          # Return
    dly4
    dly1
jalr_fail_link:
    li   a0, 'F'                     # Fail
    jr   ra                          # Return
    dly4
    dly1

.data
.align 2
test_data: .word 0
