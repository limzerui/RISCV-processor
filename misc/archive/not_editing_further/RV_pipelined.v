`timescale 1ns / 1ps
/*
----------------------------------------------------------------------------------
-- Company: NUS	
-- Engineer: (c) Rajesh Panicker  
-- 
-- Create Date: 09/22/2020 06:49:10 PM
-- Module Name: RV
-- Project Name: CG3207 Project
-- Target Devices: Nexys 4 / Basys 3
-- Tool Versions: Vivado 2019.2
-- Description: RISC-V Processor Module
-- 
-- Dependencies: NIL
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments: The interface SHOULD NOT be modified (except making output reg) unless you modify Wrapper.v/vhd too. 
                        The implementation can be modified.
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

// Change wire to reg if assigned inside a procedural (always) block. However, where it is easy enough, use assign instead of always.
// A 2-1 multiplexing can be done easily using an assign with a ternary operator
// For multiplexing with number of inputs > 2, a case construct within an always block is a natural fit. DO NOT to use nested ternary assignment operator as it hampers the readability of your code.


module RV #(
    parameter PC_INIT = 32'h00400000
)(
    input CLK,
    input RESET,
    //input Interrupt,      // for optional future use.
    input [31:0] InstrF,
    input [31:0] ReadData_in,       // Name mangled to support lb/lbu/lh/lhu
    output MemRead,
    output [3:0] MemWrite_out,		// Column-wise write enable to support sb/sw. Each column is a byte.
    output [31:0] PCF,
    output reg [31:0] ALUResultM,  // Inserted into Data Memory to get Write Data
    output [31:0] WriteData_out		// Name mangled to support sb/sw
);
    //Pipelining signals
    reg [31:0] InstrD;
    wire [31:0] ALUResultE;
    reg [31:0] ALUResultW;
    
    // Please read Lab 4 Enhancement: Implementing additional instructions on how to support lb/lbu/lh/lhu/sb/sh
        
    //RV Signals
    wire [2:0] SizeSel;     //to support lb/lbu/lh/lhu/sb/sh
    wire [31:0] ReadDataM;
    reg [31:0] ReadDataW;
    wire [31:0] WriteDataE;
    reg [31:0] WriteDataM;
    wire MemWriteD;
    reg MemWriteE;
    reg MemWriteM;

    // The signals that are commented out (except CLK) will need to be uncommented and attached a stage suffix for pipelining,
    //  except if the connection is within the same stage.

    // RegFile signals
    //wire CLK ;
    wire WE ;
    wire [4:0] rs1D ;
    wire [4:0] rs2D ;
    wire [4:0] rdD;
    reg [4:0] rs1E;
    reg [4:0] rs2E;
    reg [4:0] rdE;
    reg [4:0] rdM;
    reg [4:0] rdW;
    wire [31:0] WD ;
    wire [31:0] R15 ;
    wire [31:0] RD1D ;
    reg [31:0] RD1E;
    wire [31:0] RD2D ;
    reg [31:0] RD2E;
    
    // Extend Module signals
    wire [2:0] ImmSrc ;
    wire [24:0] InstrImm ;
    wire [31:0] ExtImmD ;
    reg [31:0] ExtImmE;
    
    // Decoder signals
    wire [6:0] Opcode ;
    wire [2:0] Funct3 ;
    reg  [2:0] Funct3E;
    wire [6:0] Funct7 ;
    wire [1:0] PCSD ;
    reg [1:0] PCSE;
    wire RegWriteD ;
    reg RegWriteE;
    reg RegWriteM;
    reg RegWriteW;
    //wire MemWrite ;
    wire MemtoRegD ;
    reg MemtoRegE ;
    reg MemtoRegM ;
    reg MemtoRegW ;
    wire [1:0] ALUSrcAD ;
    reg [1:0] ALUSrcAE;
    wire [1:0] ALUSrcBD;
    reg [1:0] ALUSrcBE;
    //wire [2:0] ImmSrc ;
    wire [3:0] ALUControlD ;
    reg [3:0] ALUControlE;

    // PC_Logic signals
    //wire [1:0] PCS
    //wire [2:0] Funct3;
    //wire [2:0] ALUFlags;
    wire [1:0] PCSrc;
      
    // ALU signals
    wire [31:0] Src_A ;
    wire [31:0] Src_B ;
    //wire [3:0] ALUControl ;
    wire [31:0] ALUResult1 ;
    wire [2:0] ALUFlags ;
    
    // ProgramCounter signals
    //wire CLK ;
    //wire RESET ;
    wire WE_PC ;    
    wire [31:0] PC_IN ;
    wire [31:0] PCF_internal ; 
    reg [31:0] PCD;
    reg [31:0] PCE;
    
    //MCycle signals
    localparam width = 6'd32;
    localparam [31:0] NOP = 32'h00000013;
    wire [1:0] MulDivOpD;
    reg [1:0] MulDivOpE;
    wire MCycleEnableD;
    reg MCycleEnableE;
    wire MCycleResultSelD;
    reg MCycleResultSelE;
    wire Busy;
    wire [width-1:0] MulDivOutput1;
    wire [width-1:0] MulDivOutput2;

        
    // Other internal signals here
    wire [31:0] PC_Offset ;
    wire [31:0] Result ;
    wire [1:0] ForwardAE;
    wire [1:0] ForwardBE;
    wire stallF;
    wire stallD;
    wire stallE;
    wire flushD;
    wire flushE;
    wire load_use_hazard;
    wire control_hazard;
    wire use_rs1D;
    wire use_rs2D;
    wire [31:0] ForwardAData;
    wire [31:0] ForwardBData;
    
    assign MemRead = MemtoRegM; // This is needed for the proper functionality of some devices such as UART CONSOLE
    assign WriteData_out = WriteDataM;    // Change datapath as appropriate if supporting sb/sh
    assign MemWrite_out = {4{MemWriteM}}; // Change datapath as appropriate if supporting sb/sh
    assign SizeSel = 3'b010;             // Change this to be generated by the Decoder (control) as appropriate if 
                                         // supporting lb/sb/lbu/lh/sh/lhu/lw/sw. Hint: funct3

    // todo: other datapath connections here
    assign rs1D     = InstrD[19:15];
    assign rs2D     = InstrD[24:20];
    assign Opcode   = InstrD[6:0];
    assign Funct3   = InstrD[14:12];
    assign Funct7   = InstrD[31:25];
    assign InstrImm = InstrD[31:7];
    assign PCF = PCF_internal;

    //register file write enable
    assign WE       = RegWriteW;

    // ALU source muxes
    assign ForwardAData = (ForwardAE == 2'b10) ? ALUResultM :
                          (ForwardAE == 2'b01) ? WD :
                          RD1E;
                   
    assign ForwardBData = (ForwardBE == 2'b10) ? ALUResultM :
                          (ForwardBE == 2'b01) ? WD :
                          RD2E;

    assign Src_A = (ALUSrcAE == 2'b01) ? 32'b0 :
                   ((ALUSrcAE == 2'b11) ? PCE :
                   ForwardAData);
                   
    assign Src_B = (ALUSrcBE == 2'b01) ? 32'd4 :
                   ((ALUSrcBE == 2'b11) ? ExtImmE :
                   ForwardBData);

    //write  back to mux
    assign WD = MemtoRegW ? ReadDataW : ALUResultW;
     
    // PC update
    // 00 -> non-control PCF + 4 , 01 -> conditional branch PCE + immextE, 10 -> jal PCE + immextE, 11 -> jalr RD1E + immextE
    assign PC_IN = (PCSrc == 2'b00) ? (PCF_internal + 32'd4) :
                   ((PCSrc == 2'b01) ? (PCE + ExtImmE) :
                   ((PCSrc == 2'b10) ? (PCE + ExtImmE) :
                   (RD1E + ExtImmE)));


    assign rdD = InstrD[11:7];

    // Decode-stage opcode helpers for hazard detection
    wire opcode_lui    = (Opcode == 7'b0110111);
    wire opcode_auipc  = (Opcode == 7'b0010111);
    wire opcode_jal    = (Opcode == 7'b1101111);
    wire opcode_branch = (Opcode == 7'b1100011);
    wire opcode_store  = (Opcode == 7'b0100011);
    wire opcode_op     = (Opcode == 7'b0110011);

    assign use_rs1D = ~(opcode_lui | opcode_auipc | opcode_jal);
    assign use_rs2D = opcode_op | opcode_branch | opcode_store;

    assign ForwardAE = (RegWriteM && (rdM != 5'b00000) && (rdM == rs1E)) ? 2'b10 :
                       ((RegWriteW && (rdW != 5'b00000) && (rdW == rs1E)) ? 2'b01 :
                       2'b00);
    assign ForwardBE = (RegWriteM && (rdM != 5'b00000) && (rdM == rs2E)) ? 2'b10 :
                       ((RegWriteW && (rdW != 5'b00000) && (rdW == rs2E)) ? 2'b01 :
                       2'b00);

    assign load_use_hazard = MemtoRegE && (rdE != 5'b00000) &&
                             ((use_rs1D && (rdE == rs1D)) ||
                              (use_rs2D && (rdE == rs2D)));
    assign stallE = Busy;
    assign stallF = Busy | load_use_hazard;
    assign stallD = Busy | load_use_hazard;
    assign control_hazard = (PCSrc != 2'b00);
    assign flushD = control_hazard;
    assign flushE = control_hazard | load_use_hazard;

    assign WE_PC = stallF ? 1'b0 : 1'b1;  // Will need to control it for multi-cycle operations (Multiplication, Division) and/or Pipelining with hazard hardware.
    //Choosing final ALUResult
    assign ALUResultE = (MCycleEnableE) ? (MCycleResultSelE ? MulDivOutput2 : MulDivOutput1)
                                      : ALUResult1; // Choose the appropriate MCycle output when enabled
    assign WriteDataE = ForwardBData;
    assign ReadDataM = ReadData_in;
 
    
   initial begin
    
        // D Stage
        InstrD <= NOP;
        PCD <= 0;

        // E Stage
        PCE <= 0;
        PCSE <= 0;
        RegWriteE <= 0;
        MemtoRegE <= 0;
        MemWriteE <= 0;
        ALUControlE <= 0;
        ALUSrcAE <= 0;
        ALUSrcBE <= 0;
        RD1E <= 0;
        RD2E <= 0;
        ExtImmE <= 0;
        rs1E <= 0;
        rs2E <= 0;
        rdE <= 0;
        MulDivOpE <= 0;
        MCycleEnableE <= 0;
        MCycleResultSelE <= 0;
        Funct3E <= 0;
        
        // M Stage
        RegWriteM <= 0;
        MemtoRegM <= 0;
        MemWriteM <= 0;
        ALUResultM <= 0;
        WriteDataM <= 0;
        rdM <= 0;
        
        // W Stage
        RegWriteW <= 0;
        MemtoRegW <= 0;
        ReadDataW <= 0;
        rdW <= 0;
        ALUResultW <= 0;
    end
    
    //Pipelining 
    always @ (posedge CLK) begin
        if (RESET) begin
            // D Stage
            InstrD <= NOP;
            PCD <= 0;

            // E Stage
            PCE <= 0;
            PCSE <= 0;
            RegWriteE <= 0;
            MemtoRegE <= 0;
            MemWriteE <= 0;
            ALUControlE <= 0;
            ALUSrcAE <= 0;
            ALUSrcBE <= 0;
            RD1E <= 0;
            RD2E <= 0;
            ExtImmE <= 0;
            rs1E <= 0;
            rs2E <= 0;
            rdE <= 0;
            MulDivOpE <= 0;
            MCycleEnableE <= 0;
            MCycleResultSelE <= 0;
            Funct3E <= 0;
            
            // M Stage
            RegWriteM <= 0;
            MemtoRegM <= 0;
            MemWriteM <= 0;
            ALUResultM <= 0;
            WriteDataM <= 0;
            rdM <= 0;
            
            // W Stage
            RegWriteW <= 0;
            MemtoRegW <= 0;
            ReadDataW <= 0;
            rdW <= 0;
            ALUResultW <= 0;
        end else begin
            // D Stage
            if (flushD) begin
                InstrD <= NOP;
                PCD <= 0;
            end else if (!stallD) begin
                InstrD <= InstrF;
                PCD <= PCF_internal;
            end

            // E Stage
            if (!stallE) begin
                if (flushE) begin
                    PCE <= 0;
                    PCSE <= 0;
                    RegWriteE <= 0;
                    MemtoRegE <= 0;
                    MemWriteE <= 0;
                    ALUControlE <= 0;
                    ALUSrcAE <= 0;
                    ALUSrcBE <= 0;
                    RD1E <= 0;
                    RD2E <= 0;
                    ExtImmE <= 0;
                    rs1E <= 0;
                    rs2E <= 0;
                    rdE <= 0;
                    MulDivOpE <= 0;
                    MCycleEnableE <= 0;
                    MCycleResultSelE <= 0;
                    Funct3E <= 0;
                end else begin
                    PCE <= PCD;
                    PCSE <= PCSD;
                    RegWriteE <= RegWriteD;
                    MemtoRegE <= MemtoRegD;
                    MemWriteE <= MemWriteD;
                    ALUControlE <= ALUControlD;
                    ALUSrcAE <= ALUSrcAD;
                    ALUSrcBE <= ALUSrcBD;
                    RD1E <= RD1D;
                    RD2E <= RD2D;
                    ExtImmE <= ExtImmD;
                    rs1E <= rs1D;
                    rs2E <= rs2D;
                    rdE <= rdD;
                    MulDivOpE <= MulDivOpD;
                    MCycleEnableE <= MCycleEnableD;
                    MCycleResultSelE <= MCycleResultSelD;
                    Funct3E <= Funct3;
                end
            end

            // M Stage
            if (!stallE) begin
                RegWriteM <= RegWriteE;
                MemtoRegM <= MemtoRegE;
                MemWriteM <= MemWriteE;
                ALUResultM <= ALUResultE;
                WriteDataM <= WriteDataE;
                rdM <= rdE;
            end
            
            // W Stage
            RegWriteW <= RegWriteM;
            MemtoRegW <= MemtoRegM;
            ReadDataW <= ReadDataM;
            rdW <= rdM;
            ALUResultW <= ALUResultM;
        end
    end
    
    // Instantiate RegFile
    RegFile RegFile1( 
                    CLK,
                    WE,
                    rs1D,
                    rs2D,
                    rdW,
                    WD,
                    RD1D,
                    RD2D     
                );
                
     // Instantiate Extend Module
    Extend Extend1(
                    ImmSrc,
                    InstrImm,
                    ExtImmD
                );
                
    // Instantiate Decoder
    Decoder Decoder1(
                    Opcode,
                    Funct3,
                    Funct7,
                    PCSD,
                    RegWriteD,
                    MemWriteD,
                    MemtoRegD,
                    ALUSrcAD,
                    ALUSrcBD,
                    ImmSrc,
                    ALUControlD,
                    MCycleResultSelD,
                    MulDivOpD,
                    MCycleEnableD
                );
                
    // Instantiate PC_Logic
    PC_Logic PC_Logic1(
                    PCSE,
                    Funct3E,
                    ALUFlags,
                    PCSrc
		);
                
    // Instantiate ALU        
    ALU ALU1(
                    Src_A,
                    Src_B,
                    ALUControlE,
                    ALUResult1,//will need to choose either this or MCycle output as the final ALUResult
                    ALUFlags
                );
                
    // Instantiate MCycle
    MCycle #(.width(width)) MCycle1 (
                    CLK,
                    RESET,
                    MCycleEnableE,
                    MulDivOpE,
                    Src_A,
                    Src_B,
                    MulDivOutput1,//will need to choose either this or ALU output as the final ALUResult
                    MulDivOutput2,
                    Busy
    );                
    
    // Instantiate ProgramCounter    
    ProgramCounter #(.PC_INIT(PC_INIT)) ProgramCounter1(
                    CLK,
                    RESET,
                    WE_PC,    
                    PC_IN,
                    PCF_internal  
                );                         
endmodule