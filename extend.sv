`default_nettype none

module extend(input logic [31:0] Instr,
              input logic [2:0] ImmSrc,
              output logic [31:0] ImmExt);

always_comb begin
    case (ImmSrc)
        // I-type: 12-bit immediate sits in bits [31:20] hence sign-extend it to 32 bits
        3'b000: ImmExt = {{20{Instr[31]}}, Instr[31:20]};

        // S-type (stores): immediate is split across [31:25] and [11:7] hence reassemble and sign-extend
        3'b001: ImmExt = {{20{Instr[31]}}, Instr[31:25], Instr[11:7]};

        // B-type (branches): immediate bits are scattered and the LSB is always 0 hence reassemble in order and sign-extend
        3'b010: ImmExt = {{19{Instr[31]}}, Instr[31], Instr[7], Instr[30:25], Instr[11:8], 1'b0};

        // U-type (lui): 20-bit upper immediate in [31:12] hence zero lower 12 bits or don't sign extend
        3'b011: ImmExt = {Instr[31:12], 12'b0};

        // J-type (jal): immediate bits scattered, LSB always 0 hence reassemble in order and sign-extend.
        3'b100: ImmExt = {{12{Instr[31]}}, Instr[19:12], Instr[20], Instr[30:21], 1'b0};

        default: ImmExt = 32'b0;
    endcase
end

endmodule

`default_nettype wire