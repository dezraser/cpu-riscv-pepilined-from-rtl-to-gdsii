`timescale 1ns/1ps
`include "riscv_soc.sv"          

module risc_v_tb;
    logic clk, reset;
    logic [31:0] CPUIn, CPUOut;

    riscv_soc dut (.clk(clk), .reset(reset), .CPUIn(CPUIn), .CPUOut(CPUOut));

    always begin
        clk = 1; #5; clk = 0; #5;
    end

    //performance counters
    int  cycles = 0, instructions = 0, flushes = 0, stalls = 0;
    bit  done = 0;

    always @(posedge clk) begin
        if (!reset && !done) begin
            cycles++;
            // when a real instruction enters Execute at least one of the signals below is non-zero
            if (dut.core.RegWriteE || dut.core.MemWriteE || dut.core.PCCtrlE != 3'b000) instructions++;
            if (dut.core.FlushD) flushes++; //taken branch/jump costs 2 cycles 
            if (dut.core.StallD) stalls++; //load-use costs 1 cycle 
            if ((dut.core.InstrD == 32'h00000063 || $isunknown(dut.core.InstrD)) && !dut.core.FlushD) done = 1; //!FlushD ignores wrong-path instructions that are about to be flushed
        end //done = 1 means program has finished
    end

    initial begin
    $dumpfile("risc_v_tb.vcd");
    $dumpvars(0, risc_v_tb);
    $monitor("t=%3d PC=%h Instr=%h x1=%0d x2=%0d x3=%0d x4=%0d x5=%0d x6=%0d x7=%0d CPUOut=%h",
    $time, dut.core.PCF, dut.core.InstrF, dut.core.rf_module.registers[1], dut.core.rf_module.registers[2], dut.core.rf_module.registers[3], 
    dut.core.rf_module.registers[4], dut.core.rf_module.registers[5], dut.core.rf_module.registers[6], dut.core.rf_module.registers[7], CPUOut);

    CPUIn = 32'h0000000F; 
    reset = 1; #23; reset = 0; //pulse reset to start at address 0 after at least one rising clock edge occurs

    for (int i = 0; i < 100000 && !done; i++) //give up after 100,000 cycles if a program never finishes
        @(posedge clk); //for loop is executed until final instruction reaches the Decode stage
    
    repeat (3) @(posedge clk); //let previous instructions write data back to register file
    
    $display("\nFinal: x1=%0d x2=%0d x3=%0d x4=%0d x5=%0d x6=%0d x7=%0d CPUOut=%h", dut.core.rf_module.registers[1], dut.core.rf_module.registers[2],
    dut.core.rf_module.registers[3], dut.core.rf_module.registers[4], dut.core.rf_module.registers[5], dut.core.rf_module.registers[6], dut.core.rf_module.registers[7], CPUOut);
    $display("program finished:%0d  cycles:%0d  instructions:%0d  CPI:%0.2f  flushes:%0d  stalls:%0d  (cycles lost:%0d)",
                 done, cycles, instructions, real'(cycles)/instructions, flushes, stalls, 2*flushes + stalls); //real'(cycles) means cycles is treated like a float
    $finish;
end
endmodule