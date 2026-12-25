`default_nettype none

module data_memory_and_io(input logic clk,
                          input logic WE,
                          input logic [31:0] A,
                          input logic [31:0] WD,
                          input logic [31:0] CPUIn,
                          output logic [31:0] RD,
                          output logic [31:0] CPUOut);

logic [31:0] mem[63:0];

always_ff @(posedge clk)
    if (WE) begin
        if (A == 32'h00002000)
            CPUOut <= WD;          // write to i/o output
        else
            mem[A[7:2]] <= WD;     // write to normal memory
    end
//a store to the special address above updates CPUOut
//a store anywhere else writes memory

assign RD = (A == 32'h00002000) ? CPUIn : mem[A[7:2]];
//RD gets its value from CPUIn if the special address above is accessed and from normal memory otherwise
//reading that address returns the external input
//reading anything else returns normal memory

endmodule

`default_nettype wire