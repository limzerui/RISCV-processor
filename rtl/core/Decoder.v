`timescale 1ns / 1ps
/*
----------------------------------------------------------------------------------
-- Company: NUS	
-- Engineer: (c) Rajesh Panicker  
-- 
-- Create Date: 09/22/2020 06:49:10 PM
-- Module Name: Decoder
-- Project Name: CG3207 Project
-- Target Devices: Nexys 4 / Basys 3
-- Tool Versions: Vivado 2019.2
-- Description: RISC-V Processor Decoder Module
-- 
-- Dependencies: NIL
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments: Interface and implementation can be modified.
-- 
----------------------------------------------------------------------------------

----------------------------------------------------------------------------------
--	License terms :
--	You are free to use this code as long as you
--		(i) DO NOT post it on any public repository;
--		(ii) use it only for educational purposes;
--		(iii) accept the responsibility to ensure that your implementation does not violate anyone's intellectual property.
--		(iv) accept that the program is provided "as is" without warranty of any kind or assurance regarding its suitability for any particular purpose;
--		(v) send an email to rajesh<dot>panicker<at>ieee.org briefly mentioning its use (except when used for the course CG3207 at the National University of Singapore);
--		(vi) retain this notice in this file as well as any files derived from this.
----------------------------------------------------------------------------------
*/

module Decoder(
    input [6:0] Opcode ,
    input [2:0] Funct3 ,
    input [6:0] Funct7 ,
    output [1:0] PCS,		// 00 non-control, 01 conditional branch, 10 jal, 11 jalr
    output RegWrite,		// write register (load, auipc, lui, DPImm, DPReg);
    output MemWrite,		// sw
    output MemtoReg,		// lw
    output [1:0] ALUSrcA, 	// 00 = rd1, 01 = 0 (for auipc), 11 = pc 
    // Needed for lui, auipic. Refer to the microarchitecture for its use. Uncomment wire and port map in RV.v as well
    output [1:0] ALUSrcB,		    // 00 = rd2, 01 = 4, 11 = imm
    // Asserted by all instructions which use an immediate (load, store, lui, auipc, DPImm). Needs to be expanded to a 2-bit signal to support link functionality for jal, jalr. Change wire width in RV.v as well
    output reg [2:0] ImmSrc, 	// 000 for U, 010 for UJ, 011 for I, 110 for S, 111 for SB.
    output reg [3:0] ALUControl,	// 0000 for add, 0001 for sub, 1110 for and, 1100 for or, 0010 for sll, 1010 for srl, 1011 for sra, 0001 for branch, 0000 for all others.
    output MCycleResultSel, // 0 -> use MCycle low-word/quotient, 1 -> use high-word/remainder
    output reg [1:0] MulDivOp, // Output signal to indicate type of multiplication or division function
    output reg MCycleEnable // Output to enable MCycle module
    					// Note that the most significant 3 bits are Funct3 for all DP instrns. LSB is the same as Funct[5] for DPReg type and DPImm_shifts. For other DPImms, Funct[5] is 0.
    					// It is the same as sub for branches, and add for all others not mentioned in the line above.
    ); 
// Change wire to reg if assigned inside a procedural (always) block. However, where it is easy enough, use assign instead of always.
// A 2-1 multiplexing can be done easily using an assign with a ternary operator
// For multiplexing with number of inputs > 2, a case construct within an always block is a natural fit. DO NOT to use nested ternary assignment operator as it hampers the readability of your code.
    
    	// todo: Implement Decoder here
    //will be using them in always * block
    reg [1:0] PCS_r;
    reg RegWrite_r;
    reg MemWrite_r;
    reg MemtoReg_r;
    reg [1:0] ALUSrcA_r;
    reg [1:0] ALUSrcB_r;
    reg MCycleResultSel_r;

    assign PCS = PCS_r;
    assign RegWrite = RegWrite_r;
    assign MemWrite = MemWrite_r;
    assign MemtoReg = MemtoReg_r;
    assign ALUSrcA = ALUSrcA_r;
    assign ALUSrcB = ALUSrcB_r;
    assign MCycleResultSel = MCycleResultSel_r;

    localparam OP_LUI    = 7'b0110111;
    localparam OP_AUIPC  = 7'b0010111;
    localparam OP_JAL    = 7'b1101111;
    localparam OP_JALR   = 7'b1100111;
    localparam OP_BRANCH = 7'b1100011;
    localparam OP_LOAD   = 7'b0000011;
    localparam OP_STORE  = 7'b0100011;
    localparam OP_OPIMM  = 7'b0010011;
    localparam OP_OP     = 7'b0110011; 

    always @(*) begin
        // sane defaults
        PCS_r = 2'b00; // non-control
        RegWrite_r = 1'b0;
        MemWrite_r = 1'b0;
        MemtoReg_r = 1'b0;
        ALUSrcA_r = 2'b00; // rd1
        ALUSrcB_r = 2'b00; // rd2
        ImmSrc = 3'b011; // I-type by default
        ALUControl = 4'b0000; // add by default
        MCycleResultSel_r = 1'b0;
        MulDivOp = 2'b00;
        MCycleEnable = 1'b0; // Switch off MCycle by default

        case (Opcode)
            OP_LUI: begin
                RegWrite_r = 1'b1;
                ALUSrcA_r  = 2'b01; // zero
                ALUSrcB_r  = 2'b11;  // imm
                ImmSrc     = 3'b000; // U
                ALUControl = 4'b0000;
            end
            OP_AUIPC: begin
                RegWrite_r = 1'b1;
                ALUSrcA_r  = 2'b11; // PC
                ALUSrcB_r  = 2'b11;  // imm
                ImmSrc     = 3'b000; // U
                ALUControl = 4'b0000;
            end
            OP_JAL: begin
                PCS_r      = 2'b10;  // jal
                RegWrite_r = 1'b1;
                ImmSrc     = 3'b010; // UJ
                ALUSrcA_r  = 2'b11;  // use PC for clarity
                ALUSrcB_r  = 2'b01;   // 4
            end
            OP_JALR: begin
                PCS_r      = 2'b11;  // jalr
                RegWrite_r = 1'b1;
                ALUSrcA_r  = 2'b11;  // PC
                ALUSrcB_r  = 2'b01;   // 4
                ImmSrc     = 3'b011; // I
                ALUControl = 4'b0000; // add
            end
            OP_BRANCH: begin
                PCS_r      = 2'b01;  // conditional branch
                RegWrite_r = 1'b0;
                ALUSrcB_r  = 2'b00;   // rs2
                ImmSrc     = 3'b111; // SB
                ALUControl = 4'b0001; // sub-like compare
            end
            OP_LOAD: begin
                RegWrite_r = 1'b1;
                MemtoReg_r = 1'b1;
                ALUSrcB_r  = 2'b11;   // imm
                ImmSrc     = 3'b011; // I
                ALUControl = 4'b0000; // add
            end
            OP_STORE: begin
                MemWrite_r = 1'b1;
                ALUSrcB_r  = 2'b11;   // imm
                ImmSrc     = 3'b110; // S
                ALUControl = 4'b0000; // add
            end
            OP_OPIMM: begin
                RegWrite_r = 1'b1;
                ALUSrcB_r  = 2'b11;   // imm
                ImmSrc     = 3'b011; // I
                case (Funct3)
                    3'b000: ALUControl = 4'b0000;          // addi
                    3'b111: ALUControl = 4'b1110;          // andi
                    3'b110: ALUControl = 4'b1100;          // ori
                    3'b100: ALUControl = 4'b1000;          // xori
                    3'b010: ALUControl = 4'b0100;          // slti
                    3'b011: ALUControl = 4'b0101;          // sltiu
                    3'b001: ALUControl = 4'b0010;          // slli
                    3'b101: ALUControl = (Funct7[5]) ? 4'b1011 : 4'b1010; // srai/srli
                    default: ALUControl = 4'b0000;
                endcase
            end
            OP_OP: begin
                RegWrite_r = 1'b1;
                ALUSrcB_r  = 2'b00;   // rd2
                if (Funct7 == 7'b0000001) begin // Funct7 == 0x01 refers to multiply/divide instructions
                    MCycleEnable = 1'b1; // Start MCycle block
                    case (Funct3)
                        3'b000: begin // mul -> low 32 bits of signed* signed
                            MulDivOp = 2'b00;
                            MCycleResultSel_r = 1'b0;
                        end
                        3'b001: begin // mulh -> high 32 bits of signed* signed
                            MulDivOp = 2'b00;
                            MCycleResultSel_r = 1'b1;
                        end
                        3'b011: begin // mulhu -> high 32 bits of unsigned* unsigned
                            MulDivOp = 2'b01;
                            MCycleResultSel_r = 1'b1;
                        end
                        3'b100: begin // div -> quotient (signed)
                            MulDivOp = 2'b10;
                            MCycleResultSel_r = 1'b0;
                        end
                        3'b101: begin // divu -> quotient (unsigned)
                            MulDivOp = 2'b11;
                            MCycleResultSel_r = 1'b0;
                        end
                        3'b110: begin // rem -> remainder (signed)
                            MulDivOp = 2'b10;
                            MCycleResultSel_r = 1'b1;
                        end
                        3'b111: begin // remu -> remainder (unsigned)
                            MulDivOp = 2'b11;
                            MCycleResultSel_r = 1'b1;
                        end
                        default: begin // mulhsu not implemented; fall back to ALU result
                            MCycleEnable = 1'b0;
                        end
                    endcase
                end
                if (!MCycleEnable) begin
                    case (Funct3)
                        3'b000: ALUControl = (Funct7[5]) ? 4'b0001 : 4'b0000; // sub/add
                        3'b111: ALUControl = 4'b1110; // and
                        3'b110: ALUControl = 4'b1100; // or
                        3'b100: ALUControl = 4'b1000; // xor
                        3'b010: ALUControl = 4'b0100; // slt
                        3'b011: ALUControl = 4'b0101; // sltu
                        3'b001: ALUControl = 4'b0010; // sll
                        3'b101: ALUControl = (Funct7[5]) ? 4'b1011 : 4'b1010; // sra/srl
                        default: ALUControl = 4'b0000;
                    endcase
                end
            end
            default: begin
                // keep defaults
                PCS_r             = 2'b00;   // sequential (no branch)
                RegWrite_r        = 1'b0;
                MemWrite_r        = 1'b0;
                MemtoReg_r        = 1'b0;
                ALUSrcA_r         = 2'b00;
                ALUSrcB_r         = 2'b00;
                ImmSrc            = 3'b011;  // I-type imm (safe default)
                ALUControl        = 4'b0000; // add (NOP → no effect)
                MCycleResultSel_r = 1'b0;
                MulDivOp          = 2'b00;
                MCycleEnable      = 1'b0;
            end
        endcase
    end
endmodule