
`timescale 1ns/1ps 
`include "alu.sv" 

module alu_tb;
 logic [31:0] A, B;
 logic [4:0]  ALUControl;
 logic [31:0] ALUResult;
 logic        Zero, Negative;

alu dut (A, B, ALUControl, ALUResult, Zero, Negative);

initial begin 
$dumpfile("alu_tb.vcd"); 
$dumpvars(0, alu_tb);
A = 5;  B = 3;  ALUControl = 5'b00010; #10;  //expect 8
A = 5;  B = 3;  ALUControl = 5'b01010; #10;  //expect 2
A = 3;  B = 3;  ALUControl = 5'b01010; #10;  //expect 0, Zero = 1
A = 3;  B = 5;  ALUControl = 5'b01010; #10;  //expect -2, Negative = 1
A = -1; B = 1; ALUControl = 5'b00001; #10; //expect 1
A = 3;  B = 5;  ALUControl = 5'b00111; #10;  //expect 7
A = 3;  B = 5;  ALUControl = 5'b00011; #10;  //expect 1 
A = 5;  B = 3;  ALUControl = 5'b00000; #10; //expect 40 
A = 40;  B = 3;  ALUControl = 5'b10000; #10; //expect 5
//Zero and Negative flags are 0 unless explicitly expected otherwise
end

initial begin
$monitor("t=%3d A=%d B=%d ALUControl=%b ALUResult=%d Zero=%b Negative=%b",
          $time, A, B, ALUControl, ALUResult, Zero, Negative);
end
endmodule 