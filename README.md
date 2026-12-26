# cpu-riscv-pepilined-from-rtl-to-gdsii
SystemVerilog RISC-V pipelined CPU with two-bit branch prediction

This is a 5-stage pipelined processor supporting a subset of RV32I, taken to layout on SkyWater 130 nm with LibreLane.

The branch predictor is realised as a 16-entry branch target buffer with 2-bit counters (BP_EN signal turns it on or off).

The register file is written on the falling clock edge.

The layout contains only the processor core (riscv_core.sv); instruction and data memories (64 words each) are off-chip simulation models, connected to the core in riscv_soc.sv.

To run a program:
1. Put your 32-bit instructions in hex (one per line) in program.txt; at most 64 instructions are allowed at most
2. To see the result at CPUOut, use the sw (store word) instruction with address 0x2000 (can be easily changed in data_memory_and_io.sv)
3. The instruction set shall end with 00000063 (halt); otherwise, the testbench cannot tell that the program has finished

To run an RTL simulation of the entire CPU, use:
```bash
iverilog -g2012 -o rtl.vvp risc_v_gatelevel_tb.sv
vvp rtl.vvp
```

The testbench stops when the program halts and prints CPUOut and the cycle count. 
After halt is reached, the testbench then waits 8 cycles before concluding the program has really stopped.

To run a gate-level simulation (needs the SKY130 PDK; set PDK to the folder containing primitives.v):
```bash
iverilog -g2012 -DGL -DFUNCTIONAL -DUNIT_DELAY=#1 -o gl.vvp \
    $PDK/primitives.v $PDK/sky130_fd_sc_hd.v \
    openlane/riscv_core.nl.v risc_v_gatelevel_tb.sv
vvp gl.vvp
```

Supported instructions: 
add, sub, and, or, sll, slt, srl, addi, andi, ori, slli, slti, srli, lw, sw, beq, bne, blt, bge, jal, jalr, lui
