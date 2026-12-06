# RISC-V Processor Project Report

## 1. Executive summary

This repository contains an FPGA-oriented 32-bit RISC-V processor system built around a Verilog processor core, a memory/peripheral wrapper, VHDL board-level controllers, simulation inputs, and Nexys 4 DDR pin constraints. The processor is structured as a five-stage pipeline and includes data forwarding, load-use hazard handling, branch/jump control, and a multi-cycle unit for selected multiplication and division instructions.

The project’s strongest demonstrated achievement is the integration of a processor datapath with memory-mapped I/O and board peripherals. The source also contains an attempted 2-bit branch-history table and branch-target table. However, important capabilities described in the README are incomplete or not substantiated by the checked-in tests. In particular, the branch predictor is not used to select the fetch address; subword memory operations are not wired through the core; the documented data-memory size and some peripheral addresses differ from the RTL; and the included testbench is not self-checking.

This report distinguishes between features visible in the source, features described by project documentation, and behaviors that have not been verified by simulation or synthesis.

## 2. Scope and evidence

The review is based on the tracked source tree and the repository’s README. Principal evidence is in:

- `rtl/core/RV.v`, `Decoder.v`, `ALU.v`, `Shifter.v`, `Extend.v`, `PC_Logic.v`, `ProgramCounter.v`, and `RegFile.v`
- `rtl/core/MCycle.v`
- `rtl/top/Wrapper.v` and `rtl/top/TOP_Nexys.vhd`
- `rtl/peri/uart.vhd`, `ADXL362Ctrl.vhd`, `SPI_If.vhd`, and `PmodOLEDrgb_bitmap.vhd`
- `sim/tests/`, `sim/mem/`, and `sim/tb/test_Wrapper_Demo_UART.v`
- `constraints/TOP_Nexys4.xdc`

The local checkout is shallow and exposes a single commit, so its history does not provide a reliable development timeline. The findings below describe what is present in the checked-out project; they do not assign undocumented work to particular contributors or claim when a feature was developed.

No HDL simulator or Vivado tool was available in the review environment, and no Makefile, project-generation script, or automated test runner was found. Consequently, this is a source-based technical review, not a simulation, synthesis, timing, FPGA programming, or hardware-validation report.

## 3. What has been built

### 3.1 Processor core

`rtl/core/RV.v` implements a pipelined processor with state for the instruction fetch, decode, execute, memory, and writeback stages. Its register file is 32 entries wide with two asynchronous read ports and one synchronous write port; register `x0` is intended to remain zero. `Decoder.v` generates the control signals for the supported instruction families, while `Extend.v` forms U-, I-, S-, branch-, and jump-format immediates. `ALU.v` and `Shifter.v` implement arithmetic, logical, comparison, and shift datapaths.

The source covers a useful subset of RV32I: immediate and register arithmetic/logical operations, shifts, signed and unsigned comparisons, branches, `JAL`/`JALR`, loads/stores, `LUI`, and `AUIPC`. The decoder also selects several RV32M operations. This is not evidence of full RISC-V compliance: the repository does not show implementation of the complete architectural feature set, exceptions, interrupts, or system instructions.

### 3.2 Pipeline hazards and control flow

The core forwards results from the memory and writeback stages to execute-stage operands. A load-use dependency stalls fetch and decode and flushes the execute-stage instruction to introduce a bubble. Multi-cycle operations similarly hold the pipeline while the arithmetic unit is busy. Branches and jumps use execute-stage control decisions, with pipeline flushing/correction logic for control-flow changes.

These are significant integration tasks because the pipeline must maintain correct operand values and prevent instructions from committing side effects while stalled or flushed. The current RTL contains the mechanisms, but the absence of an executable test run means that their full correctness has not been independently demonstrated here.

### 3.3 Multi-cycle multiply and divide

`MCycle.v` implements an iterative arithmetic state machine:

- Signed multiplication uses radix-4 Booth recoding, processing two multiplier bits per cycle.
- Unsigned multiplication uses iterative shift-and-add.
- Signed division normalizes operand magnitudes, performs restoring division, and applies quotient/remainder signs.
- Unsigned division uses the same restoring-division iteration without sign correction.

`Decoder.v` maps multiply/divide function fields to the operation mode and selects the low/high product or quotient/remainder output. The implementation therefore reduces the need to place full multiply/divide combinational logic on the main execute path, at the cost of stalling the pipeline until the result is available. `MULHSU` is explicitly unsupported.

The README’s statements about exact latencies and operation correctness should be treated as design claims until checked against a simulator, especially for divide-by-zero, signed overflow, minimum-negative operands, and reset/start timing.

### 3.4 Memory system and I/O

`Wrapper.v` contains instruction and data arrays, address decoding, and a memory-mapped I/O interface. The active RTL configuration defines:

- Instruction memory base `0x0040_0000`, 1,024 32-bit words (4 KiB).
- Data memory base `0x1001_0000`, 128 32-bit words (512 bytes).
- MMIO base `0xFFFF_0000`.

The wrapper exposes register locations for UART receive status/data and transmit status/data; OLED column, row, pixel-data, and control; accelerometer data and ready status; LEDs; DIP switches; pushbuttons; seven-segment output; and a cycle counter. It initializes ROM and RAM from `AA_IROM.mem` and `AA_DMEM.mem`.

`TOP_Nexys.vhd` integrates the wrapper with the Nexys board. It connects a UART at 115200 baud, an ADXL362 accelerometer over SPI, a Pmod OLED controller, switches/buttons, LEDs, and multiplexed seven-segment displays. The XDC file supplies physical pin assignments. The top-level contains a configurable clock divider and board-facing reset/pause handling.

### 3.5 Software and simulation assets

`sim/tests/` contains multiple assembly programs, including `all_instructions.asm`, which is structured to check arithmetic, comparisons, branches, jumps, and selected M-extension operations, and to print labeled outcomes over UART. `sim/mem/` contains initialized instruction/data images. The one active testbench, `test_Wrapper_Demo_UART.v`, instantiates the wrapper and supplies a clock/reset and a UART transmit-ready signal.

The assembly programs provide useful test intent and reusable examples, but source test intent is not equivalent to executed verification. The supplied testbench contains no assertions or pass/fail checks and does not drive the UART receive or DIP stimuli mentioned in its comments.

## 4. Innovations and design decisions

The most notable design features in the source are:

1. **Pipeline interlocks and forwarding:** Rather than relying on software NOPs for every dependency, the core has forwarding paths and a load-use stall mechanism.
2. **Iterative arithmetic:** Multiplication and division are isolated behind a busy handshake, using Booth recoding and restoring division rather than a single-cycle arithmetic path.
3. **Memory-mapped hardware interface:** Software accesses board I/O through addresses in the processor’s load/store space, giving the assembly program a unified interface to memory and peripherals.
4. **Branch predictor structures:** The core declares a 128-entry table of 2-bit saturating counters and a parallel table of target addresses, initializes them, and updates them when conditional branches resolve.
5. **Peripheral integration:** The project combines processor control with asynchronous serial I/O, SPI-based accelerometer acquisition, and OLED display control.

The branch predictor deserves a qualification: its prediction direction and target are read and pipelined, but the fetch PC selection does not use them. The PC is advanced sequentially or redirected based on resolved control flow. Thus, the source demonstrates predictor state and training logic, but not a functioning speculative-fetch predictor or its performance benefit.

## 5. Difficulties and unresolved engineering challenges

The following are directly supported by the source or by discrepancies between source and documentation. They are not claims about the project team’s private development experience.

### 5.1 Subword loads/stores are not connected end-to-end

The core declares a `SizeSel` signal, but fixes it to word access. Store byte enables are replicated across all four bytes. The decoder does not provide load/store width and signedness controls. Consequently, byte and halfword access operations are not implemented end-to-end, despite comments describing future support.

This creates an immediate conflict with `all_instructions.asm`, which uses `LBU` when printing null-terminated strings. A simulator run may therefore reveal a mismatch between the program and the current data path.

### 5.2 `JALR` target alignment

The PC target expression for `JALR` adds the source register and immediate but does not clear target bit 0. RISC-V requires the least significant bit of the computed `JALR` target to be cleared. The assembly test deliberately makes a target address odd and expects the processor to align it, so this is a concrete case that should be verified and is likely to fail as written.

### 5.3 Branch prediction is not integrated into fetch

The BHT/BTB lookup outputs are not part of the PC next-address selection. Additionally, misprediction detection compares the delayed predicted target with the actual branch target even when prediction direction is not taken. This makes the prediction/flush behavior especially important to test before describing the predictor as operational.

### 5.4 Documentation and RTL disagree on capacities and addresses

The README describes 4 KiB of data RAM, while `Wrapper.v` declares 128 32-bit words (512 bytes). The README maps OLED control to `0x20`; the RTL maps that address to the OLED column register and places control at `0x2C`. Several registers present in RTL are absent from the README map. The documentation should be aligned with the actual decode logic or the hardware should be changed to match the intended interface.

### 5.5 UART buffering is limited

The README describes FIFO buffering, but the top-level UART handshake holds one received byte as valid until software acknowledges it. In the active receive state, another received character is acknowledged and discarded rather than queued. This makes software polling speed and input rate relevant to data loss.

### 5.6 Memory images and assembly need a reproducible link

The wrapper loads fixed filenames from the project working directory. Comments explain the Vivado-specific steps and warn that changing memory images may not automatically trigger resynthesis. The checked-in images should be regenerated from the intended assembly and compared with it before relying on them: the available instruction image does not appear to begin with the first source-level setup instruction in `all_instructions.asm`, and the beginning of the data image is zero-filled despite the assembly’s initialized string data.

This may reflect images generated from a different program or tool configuration; the repository alone does not establish their provenance. A deterministic assembly-to-memory-image process would reduce this ambiguity.

### 5.7 Verification infrastructure is not sufficient to substantiate claims

The testbench does not implement the UART RX injection or DIP toggling described in its comments, has no self-checking assertions, and runs for a fixed delay before finishing. There is no checked-in automated command or script for compiling and executing the HDL tests. Simulation and synthesis therefore require manual setup, and results are not reproducible from a documented command in this repository.

## 6. How the system is intended to be used

The README’s intended workflow is:

1. Assemble a program in RARS using memory addresses consistent with `Wrapper.v`.
2. Export text and data memory images under the expected names.
3. Add the Verilog/VHDL source and images to a Vivado project for the Artix-7 target.
4. Select the wrapper testbench for behavioral simulation, or select `TOP_Nexys.vhd` and include the XDC file for synthesis and FPGA programming.
5. Observe UART output or board I/O.

Before treating that workflow as verified, the image contents, memory capacities, test program compatibility, simulator compile order, and FPGA constraints should be checked against the exact repository revision. The current environment did not permit running those tools.

## 7. Recommended work to make the project claims rigorous

1. **Create a reproducible HDL test flow:** Add a simulator script or project instructions with exact source lists, memory-file paths, and commands.
2. **Make tests self-checking:** Add assertions for forwarding, load-use stalls, taken/not-taken branches, jump targets, arithmetic edge cases, and MMIO transactions.
3. **Resolve test/program mismatches:** Either implement byte/halfword load-store support and correct `JALR` alignment, or revise tests and documentation to match a consciously reduced instruction subset.
4. **Complete or re-scope branch prediction:** Use prediction outputs in fetch and test taken/not-taken/mispredicted cases, or describe the tables as experimental/inactive.
5. **Reconcile documentation and hardware:** Correct memory capacity, MMIO map, UART buffering claims, and unsupported-instruction claims.
6. **Automate memory image generation:** Document and script how assembly sources become the exact ROM/RAM files used in simulation and synthesis.
7. **Validate implementation on tools and hardware:** Run behavioral simulation, synthesis, timing analysis, and board-level checks before making performance, latency, or functional-completeness claims.

## 8. Overall assessment

The repository represents a substantial educational processor-system implementation: it combines a pipelined RISC-V subset, hazard handling, iterative multiply/divide, memory-mapped peripherals, and a specific FPGA-board integration. Its most valuable innovation is the breadth of integration and the attempt to address performance and control-flow issues beyond a basic single-cycle CPU.

The strongest next step is verification and claim alignment, not adding more peripherals. Until a reproducible test flow establishes behavior, the project should be presented as an FPGA-oriented implementation with promising architectural features and known integration gaps—not as a fully verified RV32IM processor or a validated dynamically predicted pipeline.
