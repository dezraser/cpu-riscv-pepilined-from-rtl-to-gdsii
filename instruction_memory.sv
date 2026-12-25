`default_nettype none

module instruction_memory(input logic [31:0] A,
                          output logic [31:0] RD);

logic [31:0] instr_mem[63:0]; //64 word-array hence can be represented by 6 bits to match memory size because 2^6=64

initial begin
    $readmemh("program.txt", instr_mem);
end

assign RD = instr_mem[A[7:2]];   //A is divided by 4 (bottom 2 bits are dropped to convert memory array into word index),
                                  //bottom 2 bits are always 00 due byte adresses always differing by 4

endmodule

`default_nettype wire
