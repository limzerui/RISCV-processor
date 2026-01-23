
  .eqv MMIO_BASE            0xFFFF0000
  .eqv UART_TX_READY_OFF    0x08
  .eqv UART_TX_OFF          0x0C

  .text                     # IROM @ 0x00400000
  .globl _start
  _start:
      # --- basic setup ---
      la      sp, STACK_INIT
      li      s0, MMIO_BASE
      addi    s8, s0, UART_TX_READY_OFF   # ready flag address
      addi    s11, s0, UART_TX_OFF        # TX data address

      la      a0, banner
      jal     ra, print_str
      jal     ra, print_newline

      # --- DP instruction checks ---
      li      t0, 5
      li      t1, -3

      xor     t2, t0, t1
      li      t3, 0xFFFFFFF8
      la      a0, label_xor
      li      a1, 'S'
      bne     t2, t3, dp_fail_xor
      j       dp_print_xor
  dp_fail_xor:
      li      a1, 'F'
  dp_print_xor:
      jal     ra, print_case

      slt     t2, t1, t0
      li      t3, 1
      la      a0, label_slt
      li      a1, 'S'
      bne     t2, t3, dp_fail_slt
      j       dp_print_slt
  dp_fail_slt:
      li      a1, 'F'
  dp_print_slt:
      jal     ra, print_case

      sltu    t2, t1, t0          # -3 < 5 unsigned? => 0
      li      t3, 0
      la      a0, label_sltu
      li      a1, 'S'
      bne     t2, t3, dp_fail_sltu
      j       dp_print_sltu
  dp_fail_sltu:
      li      a1, 'F'
  dp_print_sltu:
      jal     ra, print_case

      slti    t2, t0, 10
      li      t3, 1
      la      a0, label_slti
      li      a1, 'S'
      bne     t2, t3, dp_fail_slti
      j       dp_print_slti
  dp_fail_slti:
      li      a1, 'F'
  dp_print_slti:
      jal     ra, print_case

      sltiu   t2, t0, 1
      li      t3, 0
      la      a0, label_sltiu
      li      a1, 'S'
      bne     t2, t3, dp_fail_sltiu
      j       dp_print_sltiu
  dp_fail_sltiu:
      li      a1, 'F'
  dp_print_sltiu:
      jal     ra, print_case

      slli    t2, t0, 2
      li      t3, 0x14
      la      a0, label_slli
      li      a1, 'S'
      bne     t2, t3, dp_fail_slli
      j       dp_print_slli
  dp_fail_slli:
      li      a1, 'F'
  dp_print_slli:
      jal     ra, print_case

      srli    t2, t0, 1
      li      t3, 0x2
      la      a0, label_srli
      li      a1, 'S'
      bne     t2, t3, dp_fail_srli
      j       dp_print_srli
  dp_fail_srli:
      li      a1, 'F'
  dp_print_srli:
      jal     ra, print_case

      srai    t2, t1, 1           # -3 >> 1 arithmetic -> -2 (0xFFFFFFFE)
      li      t3, 0xFFFFFFFE
      la      a0, label_srai
      li      a1, 'S'
      bne     t2, t3, dp_fail_srai
      j       dp_print_srai
  dp_fail_srai:
      li      a1, 'F'
  dp_print_srai:
      jal     ra, print_case

      # --- branch instructions ---
      la      a0, label_blt
      li      a1, 'S'
      blt     t1, t0, blt_pass
      li      a1, 'F'
  blt_pass:
      jal     ra, print_case

      la      a0, label_bge
      li      a1, 'S'
      bge     t0, t1, bge_pass
      li      a1, 'F'
  bge_pass:
      jal     ra, print_case

      li      t4, 2
      li      t5, 0xFFFFFFFE
      la      a0, label_bltu
      li      a1, 'S'
      bltu    t4, t5, bltu_pass
      li      a1, 'F'
  bltu_pass:
      jal     ra, print_case

      la      a0, label_bgeu
      li      a1, 'S'
      bgeu    t5, t4, bgeu_pass
      li      a1, 'F'
  bgeu_pass:
      jal     ra, print_case

      # --- jal test ---
      li      t6, 0
      la      s3, after_jal
      jal     ra, jal_target
  after_jal:
      sub     s4, ra, s3          # expect 0
      la      a0, label_jal
      li      a1, 'S'
      bnez    s4, jal_fail
      li      s5, 0x1111
      bne     t6, s5, jal_fail    # ensure target executed
      j       jal_print
  jal_fail:
      li      a1, 'F'
  jal_print:
      jal     ra, print_case

      # --- jalr test ---
      li      s2, 0
      la      t0, jalr_target
      addi    t0, t0, 1           # force odd, hardware should clear LSB
      jalr    t1, t0, 0
  after_jalr:
      la      a0, label_jalr
      li      a1, 'S'
      la      t2, after_jalr
      sub     t3, t1, t2          # expect 0 (link = PC+4)
      bnez    t3, jalr_fail
      li      t4, 0x2222
      bne     s2, t4, jalr_fail   # ensure target executed
      j       jalr_print
  jalr_fail:
      li      a1, 'F'
  jalr_print:
      jal     ra, print_case

      # --- M-extension tests ---
      li      a1, 0x12345678
      li      a2, -16

      mul     a3, a1, a2
      li      t0, 0xDCBA9880
      la      a0, label_mul
      li      a4, 'S'
      bne     a3, t0, mul_fail
      j       mul_print
  mul_fail:
      li      a4, 'F'
  mul_print:
      mv      a1, a4
      jal     ra, print_case

      mulh    a3, a1, a2
      li      t0, 0xFFFFFFFE
      la      a0, label_mulh
      li      a4, 'S'
      bne     a3, t0, mulh_fail
      j       mulh_print
  mulh_fail:
      li      a4, 'F'
  mulh_print:
      mv      a1, a4
      jal     ra, print_case

      mulhu   a3, a1, a2
      li      t0, 0x12345676
      la      a0, label_mulhu
      li      a4, 'S'
      bne     a3, t0, mulhu_fail
      j       mulhu_print
  mulhu_fail:
      li      a4, 'F'
  mulhu_print:
      mv      a1, a4
      jal     ra, print_case

      div     a3, a1, a2
      li      t0, 0xFEDCBA98
      la      a0, label_div
      li      a4, 'S'
      bne     a3, t0, div_fail
      j       div_print
  div_fail:
      li      a4, 'F'
  div_print:
      mv      a1, a4
      jal     ra, print_case

      rem     a3, a1, a2
      li      t0, 0xFFFFFFF8
      la      a0, label_rem
      li      a4, 'S'
      bne     a3, t0, rem_fail
      j       rem_print
  rem_fail:
      li      a4, 'F'
  rem_print:
      mv      a1, a4
      jal     ra, print_case

      divu    a3, a1, a2
      li      t0, 0x0
      la      a0, label_divu
      li      a4, 'S'
      bne     a3, t0, divu_fail
      j       divu_print
  divu_fail:
      li      a4, 'F'
  divu_print:
      mv      a1, a4
      jal     ra, print_case

      remu    a3, a1, a2
      li      t0, 0x12345678
      la      a0, label_remu
      li      a4, 'S'
      bne     a3, t0, remu_fail
      j       remu_print
  remu_fail:
      li      a4, 'F'
  remu_print:
      mv      a1, a4
      jal     ra, print_case

      # done
      jal     ra, print_newline

  halt:
      j       halt

  # --- subroutines ---
  print_case:
      addi    sp, sp, -24
      sw      ra, 20(sp)
      sw      s0, 16(sp)
      sw      s1, 12(sp)
      mv      s0, a0
      mv      s1, a1
      mv      a0, s0
      jal     ra, print_str
      li      a0, ':'
      jal     ra, putc
      li      a0, ' '
      jal     ra, putc
      mv      a0, s1
      jal     ra, putc
      jal     ra, print_newline
      lw      s1, 12(sp)
      lw      s0, 16(sp)
      lw      ra, 20(sp)
      addi    sp, sp, 24
      ret

  print_str:
      addi    sp, sp, -16
      sw      ra, 12(sp)
      mv      t0, a0
  ps_loop:
      lbu     a0, 0(t0)
      beq     a0, zero, ps_done
      jal     ra, putc
      addi    t0, t0, 1
      j       ps_loop
  ps_done:
      lw      ra, 12(sp)
      addi    sp, sp, 16
      ret

  print_newline:
      addi    sp, sp, -16
      sw      ra, 12(sp)
      li      a0, '\r'
      jal     ra, putc
      li      a0, '\n'
      jal     ra, putc
      lw      ra, 12(sp)
      addi    sp, sp, 16
      ret

  putc:
      addi    sp, sp, -16
      sw      ra, 12(sp)
  putc_wait:
      lw      t4, 0(s8)
      beq     t4, zero, putc_wait
      sw      a0, 0(s11)
      lw      ra, 12(sp)
      addi    sp, sp, 16
      ret

  jal_target:
      li      t6, 0x1111
      ret

  jalr_target:
      li      s2, 0x2222
      ret

  .data                     # DMEM @ 0x10010000
  .align 2
  banner:        .asciz "=== RV Instruction Smoke Test ==="

  label_xor:     .asciz "XOR"
  label_slt:     .asciz "SLT"
  label_sltu:    .asciz "SLTU"
  label_slti:    .asciz "SLTI"
  label_sltiu:   .asciz "SLTIU"
  label_slli:    .asciz "SLLI"
  label_srli:    .asciz "SRLI"
  label_srai:    .asciz "SRAI"
  label_blt:     .asciz "BLT"
  label_bge:     .asciz "BGE"
  label_bltu:    .asciz "BLTU"
  label_bgeu:    .asciz "BGEU"
  label_jal:     .asciz "JAL"
  label_jalr:    .asciz "JALR"
  label_mul:     .asciz "MUL"
  label_mulh:    .asciz "MULH"
  label_mulhu:   .asciz "MULHU"
  label_div:     .asciz "DIV"
  label_rem:     .asciz "REM"
  label_divu:    .asciz "DIVU"
  label_remu:    .asciz "REMU"

  .align 9
  STACK_INIT:
