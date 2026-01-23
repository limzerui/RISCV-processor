
`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: NUS
// Engineer: Ahmed Saheer
// 
// Create Date: 13.10.2025
// Module Name: test_MCycle
// Description: Testbench for MCycle - only 2 test cases: signed and unsigned multiplication
//////////////////////////////////////////////////////////////////////////////////
module TestMCycle;

    // DECLARE INPUT SIGNALS
    reg CLK = 0;
    reg RESET = 0;
    reg Start = 0;
    reg [1:0] MCycleOp = 0;
    reg [3:0] Operand1 = 0;
    reg [3:0] Operand2 = 0;

    // DECLARE OUTPUT SIGNALS
    wire [3:0] Result1;
    wire [3:0] Result2;
    wire Busy;

    // INSTANTIATE DUT
    MCycle #(4) dut (
        .CLK(CLK),
        .RESET(RESET),
        .Start(Start),
        .MCycleOp(MCycleOp),
        .Operand1(Operand1),
        .Operand2(Operand2),
        .Result1(Result1),
        .Result2(Result2),
        .Busy(Busy)
    );

    // CLOCK GENERATION
    always #5 CLK = ~CLK; // 10 ns period

    // TEST SEQUENCE
    initial begin
        // Apply reset
        RESET = 1;
        Start = 0;
        #20;
        RESET = 0;

        // -----------------------
        // Test Case 1: Signed multiplication 3 * -3 = -9
        // MCycleOp[1] = 0 for multiplication, MCycleOp[0] = 0 for signed
        MCycleOp = 2'b00;
        Operand1 = 4'd3;      // 3
        Operand2 = 4'b1101;   // -3 in 4-bit 2's complement
        Start = 1;
        wait(Busy) ; // suspend initial block till condition becomes true  
        wait(~Busy) ;
        #10;
        Start = 0;

        // Wait for computation to finish
        #10;
        $display("Signed Mul: %d * %d = %d (Result1), %d (Result2)", $signed(Operand1), $signed(Operand2), $signed(Result1), $signed(Result2));

        // -----------------------
        // Test Case 2: Unsigned multiplication 4 * 2 = 8
        // MCycleOp[1] = 0 for multiplication, MCycleOp[0] = 1 for unsigned
        MCycleOp = 2'b01;
        Operand1 = 4'd4;
        Operand2 = 4'd2;
        Start = 1;
        wait(Busy) ; // suspend initial block till condition becomes true  
        wait(~Busy) ;
        #10;
        Start = 0;

        // Wait for computation to finish
        #10;
        $display("Unsigned Mul: %d * %d = %d (Result1), %d (Result2)", Operand1, Operand2, Result1, Result2);

        // -----------------------
        // Test Case 3: Signed division -8 / -7 = 2, remainder = 0
        // MCycleOp[1] = 1 for division, MCycleOp[0] = 0 for signed
        MCycleOp = 2'b10;
        Operand1 = 4'b1000;     // -8
        Operand2 = 4'b1001;   // -7 in 4-bit 2's complement
        Start = 1;
        wait(Busy) ; // suspend initial block till condition becomes true  
        wait(~Busy) ;
        #10;
        Start = 0;

        // Wait for computation to finish
        #10;
        $display("Signed Div: %d / %d = %d (Quotient=Result1), Remainder=%d (Result2)", 
                  $signed(Operand1), $signed(Operand2), $signed(Result1), $signed(Result2));

        // -----------------------
        // Test Case 4: Unsigned division 12 / 5 = 2, remainder = 2
        // MCycleOp[1] = 1 for division, MCycleOp[0] = 1 for unsigned
        MCycleOp = 2'b11;
        Operand1 = 4'd12;
        Operand2 = 4'd5;
        Start = 1;
        wait(Busy) ; // suspend initial block till condition becomes true  
        wait(~Busy) ;
        #10;
        Start = 0;

        // Wait for computation to finish
        #10;
        $display("Unsigned Div: %d / %d = %d (Quotient=Result1), Remainder=%d (Result2)", 
                  Operand1, Operand2, Result1, Result2);
        $finish;
    end

endmodule
