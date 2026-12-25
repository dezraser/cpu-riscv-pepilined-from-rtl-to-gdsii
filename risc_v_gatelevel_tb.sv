`default_nettype none
`timescale 1ns/1ps
`include "riscv_soc.sv"
module risc_v_gl_tb;
    logic        clk = 0, reset;
    logic [31:0] CPUIn, CPUOut;

    riscv_soc dut (.clk(clk), .reset(reset), .CPUIn(CPUIn), .CPUOut(CPUOut));

    always #100 clk = ~clk;

    initial begin
        $dumpfile("sim.vcd"); $dumpvars(0, risc_v_gl_tb);
        CPUIn = 32'h0000001F;
        reset = 1; repeat (3) @(posedge clk); @(negedge clk) reset = 0; //release reset between edges to avoid racing conditions
    end

    always @(CPUOut) $display("%0t ns: CPUOut = %h", $time, CPUOut);
    always @(posedge clk) if (dut.MemWriteM)
         $display("%0t ns: store addr=%h data=%h", $time, dut.ALUResultM, dut.WriteDataM);

    logic [31:0] lastPC;
    int same = 0, cycles = 0;
    always @(posedge clk) if (!reset) begin
        cycles++; //stop when the PC stays in halt loop for 8 cycles, on a timeout or becomes undefined
        same = (dut.PCF === lastPC) ? same + 1 : 0;
        lastPC = dut.PCF;
        if (^dut.PCF === 1'bx) begin $display("PC is X at cycle %0d", cycles); $finish; end
        if (same == 8)         begin $display("Halted after %0d cycles, CPUOut = %h", cycles, CPUOut); $finish; end
        if (cycles == 5000)    begin $display("Timeout, CPUOut = %h", CPUOut); $finish; end
    end

endmodule
`default_nettype wire