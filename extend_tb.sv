`timescale 1ns/1ps 
`include "extend.sv" 

module extend_tb;
logic [31:0] Instr;
logic [2:0] ImmSrc;
logic [31:0] ImmExt;

extend dut (Instr, ImmSrc, ImmExt);

initial begin

    $dumpfile("extend_tb.vcd");
    $dumpvars(0, extend_tb);

    //I-type positive test
    Instr = 32'h00500000; ImmSrc = 3'b000; #10;
    if (ImmExt !== 32'h00000005)
    $display("FAIL I-type positive: %h, expected: %h", ImmExt, 32'h00000005);
    else
    $display("PASS I-type positive");

    // I-type negative test
    Instr = 32'hFFF00000; ImmSrc = 3'b000; #10;
    if (ImmExt !== 32'hFFFFFFFF)
    $display("FAIL I-type negative: %h, expected: %h", ImmExt, 32'hFFFFFFFF);
    else
    $display("PASS I-type negative");
    
    //S-type test
    Instr = 32'h00000180; ImmSrc = 3'b001; #10;
    if (ImmExt !== 32'd3) 
    $display("FAIL S-type: %h, expected %h", ImmExt, 32'd3);
    else
    $display("PASS S-type");

    //B-type test #1
    Instr = 32'h00000563; ImmSrc = 3'b010; #10;   // expected: 0x0000000A (10)
    if (ImmExt !== 32'h0000000A) $display("FAIL B2: %h, expected: %h", ImmExt, 32'h0000000A);
    else $display("PASS B1");

    //B-type test #2
    Instr = 32'h80000063; ImmSrc = 3'b010; #10;   // expected: 0xFFFFF000 (negative)
    if (ImmExt !== 32'hFFFFF000) $display("FAIL B3: %h, expected: %h", ImmExt, 32'hFFFFF000);
    else $display("PASS B2");

    //J-type test #1
    Instr = 32'h00C0006F; ImmSrc = 3'b100; #10;   // expected: 0x0000000C (12)
    if (ImmExt !== 32'h0000000C) $display("FAIL J2: %h, expected: %h", ImmExt, 32'h0000000C);
    else $display("PASS J1");

    //J-type test #2
    Instr = 32'h800000EF; ImmSrc = 3'b100; #10;   // expected: 0xFFF00000 (negative)
    if (ImmExt !== 32'hFFF00000) $display("FAIL J3: %h, expected: %h", ImmExt, 32'hFFF00000);
    else $display("PASS J2");

    //U-type test #1
    Instr = 32'hABCDE123; ImmSrc = 3'b011; #10;   // expected: 0xABCDE000 (bottom 12 zeroed)
    if (ImmExt !== 32'hABCDE000) $display("FAIL U1: %h, expected: %h", ImmExt, 32'hABCDE000);
    else $display("PASS U1");

    //U-type test #2
    Instr = 32'hFFFFF000; ImmSrc = 3'b011; #10;   // expected: 0xFFFFF000 (no sign extension)
    if (ImmExt !== 32'hFFFFF000) $display("FAIL U2: %h, expected: %h", ImmExt, 32'hFFFFF000);
    else $display("PASS U2");
    
    $finish;
end

endmodule