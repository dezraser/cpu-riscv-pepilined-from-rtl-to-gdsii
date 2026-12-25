`timescale 1ns/1ps 
`include "data_memory_and_io.sv"

module data_memory_and_io_tb;
logic clk, WE;
logic [31:0] A, WD, CPUIn, RD, CPUOut;

data_memory_and_io dut (clk, WE, A, WD, CPUIn, RD, CPUOut);

always begin
    clk = 1; #5; clk = 0; #5;
end

initial begin
$dumpfile("data_memory_and_io_tb.vcd"); 
$dumpvars(0, data_memory_and_io_tb);
 CPUIn = 0;  

 
WE = 1; A = 32'd8; WD = 32'hCAFEBABE; #10;
if (RD !== 32'hCAFEBABE)
    $display("FAIL Test 1 memory write/read: %h, expected: CAFEBABE", RD);
else $display("PASS Test 1: normal memory write/read");

 A = 32'h00002000; WD = 32'h11112222; #10;
if (CPUOut !== 32'h11112222)
    $display("FAIL Test 2 memory write/read: %h, expected: h11112222", CPUOut);
else $display("PASS Test 2: normal memory write/read");  

A = 32'h00002000;  CPUIn = 32'h33334444; #1;
if (RD !== 32'h33334444)
    $display("FAIL Test 3 CPUIn: %h, expected: 33334444", RD);
else $display("PASS Test 3: memory-mapped input");

WE = 0; A = 32'h8; WD = 32'h99998888; #10; 
A = 32'h8; #1;
if (RD !== 32'hCAFEBABE)
    $display("FAIL Test 4 blocking: %h, expected: CAFEBABE", RD);
else $display("PASS Test 4: write-enable blocking");

$finish;
    end
endmodule

