`timescale 1ns/1ps 
`include "program_counter.sv"

module program_counter_tb;
logic clk, reset, enable;
logic [31:0] PCNext, PC;

program_counter dut (clk, reset, enable, PCNext, PC);

always begin
    clk = 1; #5; clk = 0; #5; 
end

initial begin
    $dumpfile("program_counter_tb.vcd");
    $dumpvars(0, program_counter_tb);
    $monitor("t=%3d clk=%b reset=%b enable=%b PCNext=%d PC=%d", $time, clk, reset, enable, PCNext, PC);
    
    reset = 1; PCNext = 0; #10;

    reset = 0; enable = 1; PCNext = 4;  #10;
    PCNext = 8;  #10;
    PCNext = 12; #10;

    // synchronous reset check
    // PC is currently 12, now assert reset
    reset = 1; enable = 0;
    #2;                           //wait some time, less than to the next edge
    #8;                           // now let the clock edge arrive
    // At the edge, PC becomes 0.

    reset = 0; enable = 1; PCNext = 4; #10;   //PC = 4

    $finish;   // end the simulation (needed because the clock runs forever)
end
endmodule
