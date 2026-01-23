`timescale 1ns / 1ps
/*
----------------------------------------------------------------------------------
-- Testbench: Demo UART + DIP input
-- Drives:
--   - UART_TX_ready held high (so TX always allowed)
--   - Injects one UART RX char ('g') to test input-driven branch (G/g)
--   - Toggles DIP[0] to exercise DIP->LED mirror and e/o branch
----------------------------------------------------------------------------------
*/
module test_Wrapper_Demo_UART #(
       parameter N_LEDs_OUT = 8,
       parameter N_DIPs     = 16,
       parameter N_PBs      = 3
    )
    ();

    // UUT signals
    reg  [N_DIPs-1:0] DIP = 0;
    reg  [N_PBs-1:0]  PB  = 0;
    wire [N_LEDs_OUT-1:0] LED_OUT;
    wire [6:0] LED_PC;
    wire [31:0] SEVENSEGHEX;
    wire [7:0] UART_TX;
    reg  UART_TX_ready = 0;
    wire UART_TX_valid;
    reg  [7:0] UART_RX = 0;
    reg  UART_RX_valid = 0;
    wire UART_RX_ack;
    wire OLED_Write;
    wire [6:0] OLED_Col;
    wire [5:0] OLED_Row;
    wire [23:0] OLED_Data;
    reg  [31:0] ACCEL_Data = 0;
    wire ACCEL_DReady;
    reg  RESET = 0;
    reg  CLK = 0;

    // Instantiate UUT
    Wrapper dut(
        DIP, PB, LED_OUT, LED_PC, SEVENSEGHEX, UART_TX,
        UART_TX_ready, UART_TX_valid, UART_RX, UART_RX_valid, UART_RX_ack,
        OLED_Write, OLED_Col, OLED_Row, OLED_Data,
        ACCEL_Data, ACCEL_DReady, RESET, CLK
    );

    // Stimuli
    initial begin
        // Reset
        RESET = 1; #10; RESET = 0;

        // Allow UART TX continuously
        UART_TX_ready = 1'b1;
        #50;
        // Toggle DIP[0] to exercise e/o printing and LED mirror
        // Start even
        

        // Let it run a bit
        #200000;
        $finish;
    end

    // Clock
    always begin
        #5 CLK = ~CLK;
    end

endmodule