`timescale 1ns/1ps 
`include "instruction_memory.sv"

module instruction_memory_tb;
logic [31:0] A, RD;

instruction_memory dut (A, RD);

initial begin
$dumpfile("instruction_memory_tb.vcd"); 
$dumpvars(0, instruction_memory_tb);

A = 0; #2;
 if (RD !== 32'h00000013) 
    $display("FAIL address0: %h", RD);
 else $display("PASS address0");

A = 4; #2;
 if (RD !== 32'h00500093) 
    $display("FAIL address4: %h", RD);
 else $display("PASS address4");

A = 8; #2;
 if (RD !== 32'h00A00113) 
    $display("FAIL address8: %h", RD);
 else $display("PASS address8");

A = 12; #2;
 if (RD !== 32'h00208193) 
    $display("FAIL address12: %h", RD);
 else $display("PASS address12");

A = 16; #2;
 if (RD !== 32'hDEADBEEF) 
    $display("FAIL address16: %h", RD);
 else $display("PASS address16");

$finish;
    end
endmodule