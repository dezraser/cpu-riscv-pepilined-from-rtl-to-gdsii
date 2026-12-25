`timescale 1ns/1ps
`include "control_unit.sv"

module control_unit_tb;
    logic [6:0] opcode;
    logic [2:0] funct3;
    logic       funct7b5;
    logic       RegWriteD;
    logic [2:0] ImmSrcD;
    logic       ALUSrcD;
    logic [4:0] ALUControlD;
    logic       MemWriteD;
    logic [1:0] ResultSrcD;
    logic [2:0] PCCtrlD;

control_unit dut (opcode, funct3, funct7b5,
                RegWriteD, ImmSrcD, ALUSrcD, ALUControlD,
                MemWriteD, ResultSrcD, PCCtrlD);

//checking task: compares all 7 outputs with expected results
    task check(input string name,           //test label (string)
               input       exp_RegWriteD,
               input [2:0] exp_ImmSrcD,
               input       exp_ALUSrcD,
               input [4:0] exp_ALUControlD,
               input       exp_MemWriteD,
               input [1:0] exp_ResultSrcD,
               input [2:0] exp_PCCtrlD);
        if (RegWriteD  !== exp_RegWriteD  ||
            ImmSrcD    !== exp_ImmSrcD    ||
            ALUSrcD    !== exp_ALUSrcD    ||
        ALUControlD    !== exp_ALUControlD ||
            MemWriteD  !== exp_MemWriteD  ||
            ResultSrcD !== exp_ResultSrcD ||
            PCCtrlD     !== exp_PCCtrlD)
            $display("FAIL %s: RegWrite=%b ImmSrc=%b ALUSrc=%b ALUControl=%b MemWrite=%b ResultSrc=%b PCSrc=%b",
                     name, RegWriteD, ImmSrcD, ALUSrcD, ALUControlD, MemWriteD, ResultSrcD, PCCtrlD);
        else
            $display("PASS %s", name);
    endtask

    //test sequence
    initial begin
        $dumpfile("control_unit_tb.vcd");
        $dumpvars(0, control_unit_tb);

        //add
        opcode = 7'b0110011; funct3 = 3'b000; funct7b5 = 0; #1;
        check("add", 1, 3'b000, 0, 5'b00010, 0, 2'b01, 3'b000);

        //sub
        opcode = 7'b0110011; funct3 = 3'b000; funct7b5 = 1; #1;
        check("sub", 1, 3'b000, 0, 5'b01010, 0, 2'b01, 3'b000);

        //addi
        opcode = 7'b0010011; funct3 = 3'b000; funct7b5 = 0; #1;
        check("addi", 1, 3'b000, 1, 5'b00010, 0, 2'b01, 3'b000);

        //ori
        opcode = 7'b0010011; funct3 = 3'b110; funct7b5 = 0; #1;
        check("ori", 1, 3'b000, 1, 5'b00111, 0, 2'b01, 3'b000);

        //lw
        opcode = 7'b0000011; funct3 = 3'b010; funct7b5 = 0; #1;
        check("lw", 1, 3'b000, 1, 5'b00010, 0, 2'b10, 3'b000);

        //sw
        opcode = 7'b0100011; funct3 = 3'b010; funct7b5 = 0; #1;
        check("sw", 0, 3'b001, 1, 5'b00010, 1, 2'b00, 3'b000);

        //beq
        opcode = 7'b1100011; funct3 = 3'b000; funct7b5 = 0; #1;
        check("beq", 0, 3'b010, 0, 5'b01010, 0, 2'b00, 3'b011);

        //blt
        opcode = 7'b1100011; funct3 = 3'b100; funct7b5 = 0; #1;
        check("blt", 0, 3'b010, 0, 5'b01010, 0, 2'b00, 3'b101);
        
        //bne
        opcode = 7'b1100011; funct3 = 3'b001; funct7b5 = 0; #1;
        check("bne", 0, 3'b010, 0, 5'b01010, 0, 2'b00, 3'b100);

        //bge
        opcode = 7'b1100011; funct3 = 3'b101; funct7b5 = 0; #1;
        check("bge", 0, 3'b010, 0, 5'b01010, 0, 2'b00, 3'b110);
    
        //jal
        opcode = 7'b1101111; funct3 = 3'b000; funct7b5 = 0; #1;
        check("jal", 1, 3'b100, 0, 5'b00000, 0, 2'b11, 3'b001);

        //jalr
        opcode = 7'b1100111; funct3 = 3'b000; funct7b5 = 0; #1;
        check("jalr", 1, 3'b000, 1, 5'b00010, 0, 2'b11, 3'b010);

        //lui
        opcode = 7'b0110111; funct3 = 3'b000; funct7b5 = 0; #1;
        check("lui", 1, 3'b011, 0, 5'b00000, 0, 2'b00, 3'b000);

        $finish;
    end
endmodule
