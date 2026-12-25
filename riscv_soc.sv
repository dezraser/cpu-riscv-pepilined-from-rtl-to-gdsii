`default_nettype none
`ifndef GL
`include "riscv_core.sv" //in GL mode the netlist file provides riscv_core
`endif
`include "instruction_memory.sv" //memories are RTL in both modes
`include "data_memory_and_io.sv"
//this block represents a system-on-chip (highest level of logic) and includes adjacent elements on its PCB
//hence riscv_core (which is the one synthesized in LibreLane) is included and its inputs and outputs here are internal signals
module riscv_soc #(parameter BP_EN = 1)
   (input  logic clk, reset,
    input  logic [31:0] CPUIn,
    output logic [31:0] CPUOut);
    
//instruction memory interface (Fetch stage)
       logic [31:0] PCF, InstrF;
       
//data memory interface (Memory stage)
       logic [31:0] ALUResultM, ReadDataM, WriteDataM;
       logic MemWriteM;

instruction_memory inmem_module (.A(PCF),
                                 .RD(InstrF));

data_memory_and_io dmai_module (.A(ALUResultM),
                                .clk(clk),
                                .WE(MemWriteM),
                                .WD(WriteDataM),
                                .CPUIn(CPUIn),
                                .RD(ReadDataM),
                                .CPUOut(CPUOut));

`ifdef GL //gate-level
riscv_core core (.clk(clk),
                 .reset(reset), 
                 .PCF(PCF), 
                 .InstrF(InstrF),
                 .ALUResultM(ALUResultM), 
                 .WriteDataM(WriteDataM),
                 .MemWriteM(MemWriteM), 
                 .ReadDataM(ReadDataM));
`else
riscv_core #(.BP_EN(BP_EN)) core (.clk(clk), 
                                  .reset(reset),
                                  .PCF(PCF), 
                                  .InstrF(InstrF),
                                  .ALUResultM(ALUResultM), 
                                  .WriteDataM(WriteDataM),
                                  .MemWriteM(MemWriteM), 
                                  .ReadDataM(ReadDataM));
`endif

endmodule
`default_nettype wire

