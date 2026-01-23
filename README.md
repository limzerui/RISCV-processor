# 5-Stage Pipelined RISC-V Processor

This project implements a **5-stage Pipelined RISC-V Core** (RV32I Base Integer Instruction Set) on a Xilinx Nexys 4 DDR FPGA. It features full hazard detection, forwarding, and dynamic branch prediction.

## 🚀 Features

- **ISA**: RISC-V RV32I (Integer Base) + Multiply/Divide extensions.
- **Pipeline**: 5 Stages (Fetch, Decode, Execute, Memory, Writeback).
- **Hazard Handling**:
  - **Data Hazards**: Forwarding (EX->EX, MEM->EX) and Stalling (Load-Use).
  - **Control Hazards**: Dynamic Branch Prediction (2-bit BHT + BTB) with flushing on misprediction.
- **Peripherals**:
  - UART (Console I/O)

## 📂 Project Structure

```bash
RISCV_Processor_Project/
├── rtl/                # RTL Source Code
│   ├── core/           # Processor Core (RV.v, ALU.v, Pipeline Stages)
│   ├── peri/           # Peripherals (UART, Accelerometer, OLED)
│   └── top/            # Top-Level FPGA Wrappers
├── sim/                # Simulation Files
│   ├── tb/             # Testbenches
│   ├── tests/          # Assembly Tests (.asm)
│   └── mem/            # Memory Initialization (.mem)
├── constraints/        # FPGA Constraints (.xdc)
└── docs/               # Documentation
```

## 🛠️ Getting Started

### Prerequisites

- **Vivado Design Suite** (2019.2 or later recommended)
- **RARS** (RISC-V Assembler and Runtime Simulator) for generating `.mem` files.

### Simulation

1.  Open Vivado and create a new project.
2.  Add all files from `rtl/` and `sim/` to the project.
3.  Set `test_Wrapper_Demo_UART.v` as the top-level simulation source.
4.  Ensure `AA_IROM.mem` and `AA_DMEM.mem` are in the simulation working directory.
5.  Run Behavioral Simulation.

### Synthesis & Implementation

1.  Set `TOP_Nexys.vhd` as the top-level design source.
2.  Add the constraints file from `constraints/`.
3.  Run Synthesis, Implementation, and Generate Bitstream.
4.  Program the Nexys 4 DDR board.

## 📝 Architecture

The processor follows the classic MIPS-style 5-stage pipeline adapted for RISC-V:

1.  **IF (Instruction Fetch)**: Fetches instruction from IROM using PC.
2.  **ID (Instruction Decode)**: Decodes instruction, reads RegFile, checks hazards.
3.  **EX (Execute)**: ALU operations, address calculation, branch resolution.
4.  **MEM (Memory Access)**: IO/Data Memory read/write.
5.  **WB (Write Back)**: Writes result back to RegFile.

## ⚠️ Notes

- This project was organized from an academic lab assignment (`Asst_02`).
- Original legacy files are archived in `misc/archive/`.
