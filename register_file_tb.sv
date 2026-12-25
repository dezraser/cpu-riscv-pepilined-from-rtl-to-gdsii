`timescale 1ns/1ps 
`include "register_file.sv" 

module register_file_tb;
logic clk, WE3;
logic [4:0]  A1, A2, A3;
logic [31:0] WD3, RD1, RD2;

register_file dut (clk, WE3, A1, A2, A3, WD3, RD1, RD2);

always begin
clk = 1; #5; clk = 0; #5;
end

initial begin
 $dumpfile("register_file_tb.vcd");
 $dumpvars(0, register_file_tb);

        //write a value to a register then read it back on RD1
        WE3 = 1; A3 = 5; WD3 = 32'hDEADBEEF; #10;
        A1 = 5; #1;                                  //small delay for combational settling
        if (RD1 !== 32'hDEADBEEF)
            $display("FAIL Test 1: %h, expected: %h", RD1, 32'hDEADBEEF);
        else $display("PASS Test 1: basic write/read");
        
       //read two registers at once
        WE3 = 1; A3 = 10; WD3 = 32'h12345678; #10;
        A1 = 5; A2 = 10; #1;
        if ((RD1 !== 32'hDEADBEEF) || (RD2 !== 32'h12345678))
            $display("FAIL Test 2: RD1 = %h (expected: DEADBEEF), RD2 = %h (expected: 12345678)", RD1, RD2);
        else $display("PASS Test 2: dual read");

        //with WE3 = 0 attempt to write to register 5
        WE3 = 0; A3 = 5; WD3 = 32'hFFFFFFFF; #10;
        A1 = 5; #1;
        if (RD1 !== 32'hDEADBEEF)
            $display("FAIL Test 3: %h, expected: %h", RD1, 32'hDEADBEEF);
        else $display("PASS Test 3: write-enable blocking");

        //try to write to register 0 then read it
        WE3 = 1; A3 = 0; WD3 = 32'hAAAAAAAA; #10;
        A2 = 0; #1;
        if (RD2 !== 32'h00000000)
            $display("FAIL Test 4: %h, expected: %h", RD2, 32'h00000000);
        else $display("PASS Test 4: x0 is always 0");
        
$finish;
end
endmodule