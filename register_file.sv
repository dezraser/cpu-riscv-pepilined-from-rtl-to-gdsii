`default_nettype none

module register_file(input  logic clk,
                     input  logic WE3,
                     input  logic [4:0]  A1, A2, A3,
                     input  logic [31:0] WD3,
                     output logic [31:0] RD1, RD2);

logic [31:0] registers[31:0];

always_ff @(negedge clk)
if(WE3) registers[A3] <= WD3; 

assign RD1 = (A1 == 0) ? 32'b0 : registers[A1];
assign RD2 = (A2 == 0) ? 32'b0 : registers[A2];

endmodule

`default_nettype wire