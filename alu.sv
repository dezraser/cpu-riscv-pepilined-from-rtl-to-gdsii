`default_nettype none

module alu(input  logic [31:0] A, B,
           input  logic [4:0]  ALUControl,
           output logic [31:0] ALUResult,
           output logic        Zero, Negative);

 always_comb begin
        case (ALUControl[1:0])
            2'b00: if (ALUControl[4] ==0)
                     ALUResult = A << B[4:0]; //sll
                   else
                     ALUResult = A >> B[4:0]; //srl
            2'b01: ALUResult = ($signed(A) < $signed(B)) ? 32'd1 : 32'd0; //slt/slti
            2'b10: if (ALUControl[3] == 1)
                     ALUResult = A - B;
                   else 
                     ALUResult = A + B;
            2'b11: if (ALUControl[2] == 1)
                   ALUResult = A | B;
                   else
                   ALUResult = A & B;
        endcase
    end

    assign Zero = ~|ALUResult;
    assign Negative = ALUResult[31];
endmodule

`default_nettype wire