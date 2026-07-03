# 32-bit RISC-V Processor (Verilog)

## Overview
This project implements a 32-bit single-cycle RISC-V processor using Verilog HDL. It was developed for functional simulation in Xilinx Vivado and demonstrates the basic execution of RISC-V instructions.

## Features
- 32-bit RISC-V architecture
- Single-cycle processor design
- Verilog HDL implementation
- Functional simulation using Xilinx Vivado
- Testbench for verification

## Project Structure

```
RISC_V/
│── rtl/
│   └── risc_v.v
│── tb/
│   └── risc_v_tb.v
│── images/
│   └── simulation.png
└── README.md
```

## Tools Used
- Verilog HDL
- Xilinx Vivado 2025.1
- XSIM Simulator

## Simulation
Run the provided testbench in Vivado Simulator (XSIM) to verify processor functionality.

The simulation validates:
- Clock generation
- Reset operation
- Instruction execution
- Register updates
- Memory access
- Processor outputs

## How to Run
1. Open Vivado.
2. Create a new RTL project.
3. Add the RTL source file.
4. Add the testbench.
5. Run **Run Simulation → Run Behavioral Simulation**.
6. Observe the waveforms in the waveform viewer.

## Future Improvements
- Pipeline implementation
- Hazard detection
- Data forwarding
- Branch prediction
- Cache memory support
- FPGA implementation

## Author
**Devarsh Shah**
- Electronics & Communication Engineering
- LD College of Engineering, Ahmedabad
