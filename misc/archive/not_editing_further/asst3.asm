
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
    # --- Setup MMIO base addresses ---
    li   s0, MMIO_BASE
    addi s8, s0, UART_TX_READY_OFF    # UART ready
    addi s11,s0, UART_TX_OFF          # UART TX
    li s6, LSB_MASK                   # mask 0xFF

    # -----------------------------
    # Signed Division: 8 / 2 = 4
    # -----------------------------
    li t0, 8
    li t1, 2
    div t2, t0, t1
    li t3, 4                           # expected
    beq t2, t3, SDIV_PASS
    li a0, 'F'
    j SDIV_PRINT
SDIV_PASS:
    li a0, 'S'
SDIV_PRINT:
PUTC_WAIT_SD:
    lw t4, 0(s8)
    beq t4, zero, PUTC_WAIT_SD
    sw a0, 0(s11)

    # -----------------------------
    # Unsigned Division: 15 / 3 = 5
    # -----------------------------
    li t0, 15
    li t1, 3
    divu t2, t0, t1
    li t3, 5
    beq t2, t3, UDIV_PASS
    li a0, 'F'
    j UDIV_PRINT
UDIV_PASS:
    li a0, 'S'
UDIV_PRINT:
PUTC_WAIT_UD:
    lw t4, 0(s8)
    beq t4, zero, PUTC_WAIT_UD
    sw a0, 0(s11)

    # -----------------------------
    # Signed Multiplication: -2 * 3 = -6
    # -----------------------------
    li t0, -2
    li t1, 3
    mul t2, t0, t1
    li t3, -6
    beq t2, t3, SMUL_PASS
    li a0, 'F'
    j SMUL_PRINT
SMUL_PASS:
    li a0, 'S'
SMUL_PRINT:
PUTC_WAIT_SM:
    lw t4, 0(s8)
    beq t4, zero, PUTC_WAIT_SM
    sw a0, 0(s11)

    # -----------------------------
    # Unsigned Multiplication: 3 * 4 = 12
    # -----------------------------
    li t0, 3
    li t1, 4
    mul t2, t0, t1
    li t3, 12
    beq t2, t3, UMUL_PASS
    li a0, 'F'
    j UMUL_PRINT
UMUL_PASS:
    li a0, 'S'
UMUL_PRINT:
PUTC_WAIT_UM:
    lw t4, 0(s8)
    beq t4, zero, PUTC_WAIT_UM
    sw a0, 0(s11)

    # -----------------------------
    # Print newline
    # -----------------------------
    li a0, '\r'
PUTC_WAIT_NL1:
    lw t4, 0(s8)
    beq t4, zero, PUTC_WAIT_NL1
    sw a0, 0(s11)
    li a0, '\n'
PUTC_WAIT_NL2:
    lw t4, 0(s8)
    beq t4, zero, PUTC_WAIT_NL2
    sw a0, 0(s11)

halt:
    j halt
    

.data   # DMEM: 0x10010000 ...

.align 2
var0:   .word 0x0
var1:   .word 0x0

# Reserve a stack top marker aligned to 512 bytes for convenience (optional)
.align 9
STACK_INIT:

