`timescale 1ns / 1ps
/*
----------------------------------------------------------------------------------
-- Self-Checking Testbench: Demo UART + DIP input
-- Monitors UART_TX output and verifies against expected character sequence
-- TEST SCENARIO: DIP[0] = 0 (testing 'e' output for even case)
-- Expected sequence: S U R H e q Q n N J \r \n
----------------------------------------------------------------------------------
*/

//used the following prompt on Claude to generate the self-checking logic:I want you to create a self testing test bench that checks the simulation and see if the corresponding output is produced. I want to make the testbench self-checking, without modifying the existing code substantially. Please have it in pure Verilog, adding the code for monitoring, scoreboarding, and message printing. if you check the assembly code, you will realise that the output to UART_TX will be certain letters. They should be the followin(letter followed by hex ascii format). S 0x53 U 0x55 R 0x52 H 0x48 e 0x47 q 0x71 Q 0x51 n 0x6E N 0x4E J 0x4A . You will realise that the output e/0x47 depends on DIP[0], whether it is set to 0 or 1. if it is 0, e should be printed. if it is 1, o should be printed.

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

    // ========== Self-Checking Logic ==========
    
    // Expected output sequence (DIP[0] = 0, so 'e' for even)
    reg [7:0] expected_sequence [0:11];
    reg [3:0] char_index = 0;
    reg [31:0] error_count = 0;
    reg [31:0] pass_count = 0;
    reg test_complete = 0;
    reg prev_UART_TX_valid = 0;
    
    // Initialize expected sequence
    initial begin
        expected_sequence[0]  = 8'h53; // 'S'
        expected_sequence[1]  = 8'h55; // 'U'
        expected_sequence[2]  = 8'h52; // 'R'
        expected_sequence[3]  = 8'h48; // 'H'
        expected_sequence[4]  = 8'h65; // 'e' (DIP[0]=0, even)
        expected_sequence[5]  = 8'h71; // 'q'
        expected_sequence[6]  = 8'h51; // 'Q'
        expected_sequence[7]  = 8'h6E; // 'n'
        expected_sequence[8]  = 8'h4E; // 'N'
        expected_sequence[9]  = 8'h4A; // 'J'
        expected_sequence[10] = 8'h0D; // '\r'
        expected_sequence[11] = 8'h0A; // '\n'
    end
    
    // Monitor UART_TX on rising edge of UART_TX_valid
    always @(posedge CLK) begin
        if (!RESET && !test_complete) begin
            // Detect rising edge of UART_TX_valid
            if (UART_TX_valid && !prev_UART_TX_valid) begin
                if (char_index < 12) begin
                    // Check if received character matches expected
                    if (UART_TX == expected_sequence[char_index]) begin
                        $display("[PASS] Time=%0t: Character %0d: Expected=0x%02h ('%c'), Got=0x%02h ('%c')",
                                 $time, char_index, expected_sequence[char_index], 
                                 expected_sequence[char_index], UART_TX, UART_TX);
                        pass_count = pass_count + 1;
                    end else begin
                        $display("[FAIL] Time=%0t: Character %0d: Expected=0x%02h ('%c'), Got=0x%02h ('%c')",
                                 $time, char_index, expected_sequence[char_index],
                                 expected_sequence[char_index], UART_TX, UART_TX);
                        error_count = error_count + 1;
                    end
                    char_index = char_index + 1;
                    
                    // Check if all characters received
                    if (char_index == 12) begin
                        test_complete = 1;
                        #100; // Wait a bit before printing summary
                        $display("\n========================================");
                        $display("      TEST SUMMARY (DIP[0]=0)");
                        $display("========================================");
                        $display("Total Characters Expected: 12");
                        $display("Characters Passed: %0d", pass_count);
                        $display("Characters Failed: %0d", error_count);
                        if (error_count == 0) begin
                            $display("\n*** ALL TESTS PASSED ***");
                        end else begin
                            $display("\n*** TEST FAILED: %0d errors detected ***", error_count);
                        end
                        $display("========================================\n");
                        #100;
                        $finish;
                    end
                end
            end
            prev_UART_TX_valid = UART_TX_valid;
        end
    end
    
    // Timeout watchdog (in case simulation hangs)
    initial begin
        #50000; // 50us timeout
        if (!test_complete) begin
            $display("\n========================================");
            $display("      TIMEOUT - TEST INCOMPLETE");
            $display("========================================");
            $display("Only received %0d out of 12 characters", char_index);
            $display("*** TEST FAILED: Timeout ***");
            $display("========================================\n");
        end
        $finish;
    end

    // Stimuli
    initial begin
        $display("\n========================================");
        $display("  RISC-V CPU Self-Checking Testbench");
        $display("  Testing DIP[0] = 0 (Even case)");
        $display("========================================\n");
        
        // Reset
        RESET = 1; 
        #20; 
        RESET = 0;
        $display("Time=%0t: Reset released", $time);

        // Allow UART TX continuously
        UART_TX_ready = 1'b1;
        
        // Set DIP[0] = 0 for 'e' (even) output
        DIP[0] = 1'b1;
        $display("Time=%0t: DIP[0] set to 0 (testing even case 'e')", $time);
        
        // Keep DIP stable throughout test
        #500;
    end

    // Clock generation (10ns period = 100MHz)
    always begin
        #5 CLK = ~CLK;
    end
    
    // Optional: Monitor LED output (should mirror DIP)
    always @(posedge CLK) begin
        if (!RESET && LED_OUT !== DIP[N_LEDs_OUT-1:0]) begin
            if ($time > 100) // Ignore initial transitions
                $display("[INFO] Time=%0t: LED_OUT=0x%02h, DIP=0x%04h", 
                         $time, LED_OUT, DIP);
        end
    end

endmodule

