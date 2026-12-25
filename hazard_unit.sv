`default_nettype none

module hazard_unit(
    input  logic [4:0] Rs1D, Rs2D,
    input  logic [4:0] Rs1E, Rs2E, RdE,
    input  logic [4:0] RdM, RdW,
    input  logic       RegWriteM, RegWriteW,
    input  logic [1:0] ResultSrcE,
    input  logic       MispredictE,
    output logic [1:0] ForwardAE, ForwardBE,
    output logic       StallF, StallD, FlushD, FlushE);

  // Forwarding, operand A
    always_comb begin
        if      ((Rs1E == RdM) && RegWriteM && (Rs1E != 5'b0)) ForwardAE = 2'b10;
        else if ((Rs1E == RdW) && RegWriteW && (Rs1E != 5'b0)) ForwardAE = 2'b01;
        else                                                   ForwardAE = 2'b00;
    end

    // Forwarding, operand B
    always_comb begin
        if      ((Rs2E == RdM) && RegWriteM && (Rs2E != 5'b0)) ForwardBE = 2'b10;
        else if ((Rs2E == RdW) && RegWriteW && (Rs2E != 5'b0)) ForwardBE = 2'b01;
        else                                                   ForwardBE = 2'b00;
    end

    //stall when a load hazard occurs
    // lw in Execute whose destination is a source of the instruction which is in Decode
    logic lwStall;
    assign lwStall = (ResultSrcE == 2'b10) && ((Rs1D == RdE) || (Rs2D == RdE));
    //ResultSrcE = 10 only for lw
    assign StallF = lwStall && !MispredictE; //a correction overrides a stall
    assign StallD = lwStall && !MispredictE;

  // Flush D and E triggered on a misprediction
    assign FlushE = lwStall || MispredictE;
    assign FlushD = MispredictE;

endmodule

`default_nettype wire