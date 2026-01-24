# 5-Stage Pipelined RISC-V Processor

## Overview

This repository contains a Register Transfer Level (RTL) implementation of a 32-bit RISC-V processor based on the RV32I Base Integer Instruction Set architecture. The design features a classic 5-stage pipeline with robust hazard detection, data forwarding, dynamic branch prediction, and a dedicated multi-cycle arithmetic unit for hardware multiplication and division. The project targets Xilinx Artix-7 FPGAs (specifically the Nexys 4 DDR development board) and includes a suite of memory-mapped peripherals.

## Functional Specifications

### Core Architecture

The processor implements the standard RISC-V 5-stage pipeline architecture:

1.  **Instruction Fetch (IF)**: Fetches instructions from the Instruction Memory (IROM) using the Program Counter (PC). Integrates Branch Prediction logic to speculate on the next PC address.
2.  **Instruction Decode (ID)**: Decodes the 32-bit instruction, reads source operands from the Register File, and generates control signals. Resolves data hazards via forwarding selection logic.
3.  **Execute (EX)**: Performs arithmetic and logical operations using the ALU. Computes branch targets and resolves branch conditions. Updates the Branch History Table (BHT).
4.  **Memory Access (MEM)**: Interfaces with Data Memory (DMEM) and Memory-Mapped I/O (MMIO) for load and store operations.
5.  **Writeback (WB)**: Writes results from the ALU or Memory back into the Register File.

### Instruction Set Support

The core supports the **RV32I** base integer instruction set and selected **M-extension** instructions:

- **Arithmetic**: ADD, SUB, LUI, AUIPC
- **Logical**: AND, OR, XOR, SLL, SRL, SRA
- **Comparison**: SLT, SLTU
- **Control Flow**: JAL, JALR, BEQ, BNE, BLT, BGE, BLTU, BGEU
- **Memory**: LW, SW
- **Multiplication (M)**: MUL, MULH, MULHU
- **Division (M)**: DIV, DIVU, REM, REMU

## Detailed Design Description

### 1. Hazard Management Unit

The processor employs a decentralized hazard management strategy implemented within the top-level module to maintain high throughput.

#### Data Forwarding

To minimize pipeline stalls, results are forwarded from the Memory and Writeback stages to the Execute stage source operands.

- **EX-to-EX Forwarding**: If an instruction in the Memory stage writes to a register required by the instruction in the Execute stage, the ALU result is forwarded directly.
  - _Condition_: `(rs1E == rdM) && RegWriteM && (rdM != 0)`
- **MEM-to-EX Forwarding**: If an instruction in the Writeback stage writes to a register required by the instruction in the Execute stage, the Writeback data is forwarded.
  - _Condition_: `(rs1E == rdW) && RegWriteW && (rdW != 0)`

#### Load-Use Hazard Detection

When a Load instruction is immediately followed by an instruction that uses the loaded value, a single-cycle stall is inserted.

- **Action**: The PC write enable and Instruction Fetch/Decode pipeline register write enable are de-asserted. A "bubble" (NOP) is inserted into the Execute stage.
- _Condition_: `MemReadE && ((rdE == rs1D) || (rdE == rs2D))`

#### Control Hazard Resolution

Branch mispredictions require flushing of the speculative instructions in the pipeline.

- **Action**: If the actual branch outcome in the Execute stage differs from the prediction, the Fetch and Decode pipeline registers are synchronously flushed (reset).
- _Correction_: The correct PC target is calculated and fed back to the PC Update logic.

### 2. Dynamic Branch Prediction

To mitigate control hazards, the processor utilizes a dynamic prediction scheme.

- **Branch History Table (BHT)**: A Direct-Mapped table with 128 entries, indexed by `PC[8:2]`.
- **Prediction Algorithm**: 2-bit Saturating Counter.
  - `00`: Strongly Not Taken
  - `01`: Weakly Not Taken
  - `10`: Weakly Taken
  - `11`: Strongly Taken
- **Branch Target Buffer (BTB)**: Stores the target address of the last taken branch to allow single-cycle fetches for taken branches.
- **Training**: The BHT and BTB are updated during the Execute stage once the actual branch resolution is known.

### 3. Multi-Cycle Arithmetic Unit (MCycle)

Complex arithmetic operations are offloaded to a dedicated state machine to prevent critical path violation. When a multiplication or division instruction is detected, the main pipeline is stalled until the operation completes.

- **Signed Multiplication**: Implements **Radix-4 Booth's Algorithm** to reduce partial products and computation time.
- **Unsigned Multiplication**: Standard iterative shift-and-add algorithm.
- **Division**: Implements the **Restoring Division** algorithm for both signed and unsigned operands.
- **Latency**:
  - Multiplication: Variable latency based on operand magnitude (Booth's optimization).
  - Division: Fixed 33-cycle latency (32 iterations + sign correction).

## Memory and I/O Map

The system uses a unified memory map for Instructions, Data, and Peripherals.

| Address Range   | Device             | Access | Description                                  |
| :-------------- | :----------------- | :----- | :------------------------------------------- |
| **0x0040_0000** | Instruction Memory | R/X    | 4KB Instruction ROM (Initial Program Loader) |
| **0x1001_0000** | Data Memory        | R/W    | 4KB Data RAM                                 |
| **0xFFFF_0000** | UART RX Valid      | RO     | Status bit: Data ready to read               |
| **0xFFFF_0004** | UART RX Data       | RO     | 8-bit Receive Buffer                         |
| **0xFFFF_0008** | UART TX Ready      | RO     | Status bit: UART ready to transmit           |
| **0xFFFF_000C** | UART TX Data       | WO     | 8-bit Transmit Buffer                        |
| **0xFFFF_0020** | OLED Control       | WO     | PmodOLEDrgb Command Register                 |
| **0xFFFF_0040** | Accelerometer      | RO     | ADXL362 Data (X, Y, Z, Temp)                 |
| **0xFFFF_0060** | LEDs               | WO     | On-board LEDs [15:0]                         |
| **0xFFFF_0064** | Switches           | RO     | On-board DIP Switches                        |
| **0xFFFF_0068** | Pushbuttons        | RO     | On-board Pushbuttons                         |
| **0xFFFF_00A0** | Cycle Counter      | RO     | System uptime cycle count                    |

## Directory Structure & Module Descriptions

The project is organized into logical directories separating RTL (hardware description), Simulation, and Constraints.

### `rtl/core/` - Processor Core

Contains the comprehensive Verilog implementation of the RV32IM pipeline.

| Module               | Filename           | Description                                                                                                                                                                                                      |
| :------------------- | :----------------- | :--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Top-Level Core**   | `RV.v`             | The central processor module. Integrates the 5 pipeline stages, connects the Hazard Unit (embedded), Branch Prediction Unit (BHT/BTB), and Control Unit.                                                         |
| **ALU**              | `ALU.v`            | Arithmetic Logic Unit. Performs integer arithmetic (ADD, SUB), logical operations (AND, OR, XOR), shifts (SLL, SRL, SRA), and comparisons (SLT, SLTU).                                                           |
| **Control Unit**     | `Decoder.v`        | Decodes 32-bit instructions into control signals (RegWrite, MemWrite, ALUControl, etc.) and handles Immediate generation (`ImmSrc`).                                                                             |
| **Branch Logic**     | `PC_Logic.v`       | Determines the actual next PC source (Sequential, Branch, or Jump) based on ALU flags/results and instruction type.                                                                                              |
| **Registers**        | `RegFile.v`        | A 32x32-bit Register File implementation with dual asynchronous read ports and a single synchronous write port. Register `x0` is hardwired to 0.                                                                 |
| **Program Counter**  | `ProgramCounter.v` | Maintains the current Instruction Address. Supports synchronous reset and write enable (used for stalling).                                                                                                      |
| **Multi-Cycle Unit** | `MCycle.v`         | A dedicated state-machine-driven unit for complex arithmetic. Implements **Booth's Algorithm** for signed multiplication and **Restoring Division** for division, stalling the main pipeline during computation. |

### `rtl/peri/` - Peripherals

VHDL modules for interfacing with on-board components.

| Module              | Filename                 | Description                                                                                             |
| :------------------ | :----------------------- | :------------------------------------------------------------------------------------------------------ |
| **UART Controller** | `uart.vhd`               | Implements a robust UART Transmit/Receive interface with FIFO buffering. Operates at 115200 baud.       |
| **Accelerometer**   | `ADXL362Ctrl.vhd`        | SPI Master controller for the onboard ADXL362 3-axis accelerometer. Reads X, Y, Z data and Temperature. |
| **OLED Controller** | `PmodOLEDrgb_bitmap.vhd` | Driver for the PmodOLEDrgb (96x64 RGB) display.                                                         |

### `rtl/top/` - Top Level

| Module       | Filename        | Description                                                                                                                                                                            |
| :----------- | :-------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Wrapper**  | `Wrapper.v`     | Handles the Memory Map navigation. Decodes address requests from the processor and routes data between the CPU and the various peripherals (UART, LEDs, etc.) or Memories (IROM/DMEM). |
| **FPGA Top** | `TOP_Nexys.vhd` | The physical top-level entity. Instantiates the Wrapper and Clock management logic, mapping internal signals to the Nexys 4 DDR FPGA pins.                                             |

### Simulation and Constraints

- `sim/tb/test_Wrapper_Demo_UART.v`: Main simulation testbench.
- `sim/tests/`: Directory containing Assembly test programs.
- `constraints/TOP_Nexys4.xdc`: XDC file defining physical pin mappings for the Nexys 4 DDR.

## Sample Program

The most comprehensive test program provided is **[`sim/tests/all_instructions.asm`](sim/tests/all_instructions.asm)**.

### What it does

This assembly program performs a "smoke test" of the entire processor instruction set, validating both proper execution and hazard handling capabilities.

1.  **Banner**: Prints a start-up message via UART to the console.
2.  **Logic & Arithmetic**: Tests fundamental operations (`XOR`, `SLT`, `SLL`, etc.) and verifies the results against expected values.
3.  **Branching**: Validates control flow instructions (`BLT`, `BGE`) to ensure the Branch Predictor and Flush logic are functioning.
4.  **Jumps**: Tests `JAL` and `JALR` linking (saving return addresses) and target jumping.
5.  **M-Extension**: Heavily tests the Multi-Cycle Unit with `MUL`, `MULH`, `DIV`, and `REM` instructions, verifying Booth's Algorithm and Division logic.

### How to run it

1.  Assemble `all_instructions.asm` using **RARS**.
2.  Export the Text/Hex memory file as `AA_IROM.mem`.
3.  Run the simulation in Vivado.
4.  Observe the UART output in the Tcl console or Waveform view; successful tests will print `Pass` or specific success codes (e.g., `S` vs `F`).

## Simulation and Synthesis

### Simulation

Verify the design behavior using Xilinx Vivado Simulator.

1.  Launch Vivado and create a project targeting the Artix-7 (XC7A100T).
2.  Import all files from `rtl/` and `sim/`.
3.  Set `sim/tb/test_Wrapper_Demo_UART.v` as the simulation top module.
4.  Run Behavioral Simulation.

### Synthesis

Generate the programming bitstream for the FPGA.

1.  Set `rtl/top/TOP_Nexys.vhd` as the design top module.
2.  Add the constraints file `constraints/TOP_Nexys4.xdc`.
3.  Run Synthesis and Implementation.
4.  Generate Bitstream and program the device via JTAG.

## Credits

- **Core Design**: Developed based on the CG3207 coursework at the National University of Singapore. Based on framework by Rajesh Panicker (NUS)
