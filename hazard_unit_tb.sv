`include "hazard_unit.sv"

module hazard_unit_tb;

    logic [4:0] Rs1D, Rs2D, Rs1E, Rs2E, RdE, RdM, RdW;
    logic [1:0] ResultSrcE;
    logic       MispredictE, RegWriteM, RegWriteW;

    logic [1:0] ForwardAE, ForwardBE;
    logic       StallF, StallD, FlushD, FlushE;
    
    int errors = 0;

hazard_unit dut (Rs1D, Rs2D, Rs1E, Rs2E, RdE, RdM, RdW, 
                 RegWriteM, RegWriteW, ResultSrcE, MispredictE,
                 ForwardAE, ForwardBE, StallF, StallD, FlushD, FlushE);

//check function for forwarding
    task check_forwarding(input string name, input [1:0] expA, input [1:0] expB); 
        if (ForwardAE === expA && ForwardBE === expB) // "===" represents case equality (x and z appear)
            $display("PASS %-40s FwdA=%b FwdB=%b", name, ForwardAE, ForwardBE);
        else begin //%-40s lets values line up underneath each other in a 40-character column
            $display("FAIL %-40s FwdA=%b (exp %b) FwdB=%b (exp %b)", name, ForwardAE, expA, ForwardBE, expB);
            errors++;
        end
    endtask

//check function for stall
    task check_stall(input string name,  input expStallF, input expStallD, input expFlushE, input expFlushD);
        if (StallF === expStallF && StallD === expStallD &&FlushE === expFlushE && FlushD === expFlushD)
           $display("PASS %-40s StallF=%b StallD=%b FlushE=%b FlushD=%b", name, StallF, StallD, FlushE, FlushD);
        else begin 
            $display("FAIL %-40s StallF=%b StallD=%b FlushE=%b FlushD=%b (exp %b %b %b %b)", name, StallF, StallD, FlushE, FlushD, expStallF, expStallD, expFlushE, expFlushD);
            errors++; 
        end
    endtask

initial begin

                  //forwarding logic tests//
        //defaults
        Rs1D=0; Rs2D=0; RdE=0; ResultSrcE=2'b00; MispredictE=0;
        Rs1E=5'd1; Rs2E=5'd2; RdM=5'd10; RdW=5'd11; RegWriteM=0; RegWriteW=0;

        //operand A
        RegWriteM=1; RegWriteW=1; #1; //ForwardAE = 00 only because register numbers differ
        check_forwarding("A: no match -> 00", 2'b00, 2'b00);

        RdM=5'd1; RdW=5'd11; RegWriteM=1; RegWriteW=1; #1; 
        check_forwarding("A: matches Memory -> 10", 2'b10, 2'b00);

        RdM=5'd10; RdW=5'd1; #1; 
        check_forwarding("A: matches Writeback -> 01", 2'b01, 2'b00);

        RdM=5'd1; RdW=5'd1; #1;
        check_forwarding("A: matches both -> 10 (Memory priority)", 2'b10, 2'b00);

        RdM=5'd1; RdW=5'd11; RegWriteM=0; RegWriteW=1; #1;
        check_forwarding("A: matches Memory but RegWriteM=0 -> 00", 2'b00, 2'b00);

        RdM=5'd1; RdW=5'd1; RegWriteM=0; RegWriteW=1; #1;
        check_forwarding("A: Memory match not writing, falls to WB -> 01", 2'b01, 2'b00);

        Rs1E=5'd0; RdM=5'd0; RdW=5'd0; RegWriteM=1; RegWriteW=1; #1;
        check_forwarding("A: source is x0 -> never forward", 2'b00, 2'b00);

        // ---- operand B ----
        Rs1E=5'd1; RdM=5'd2; RdW=5'd11; RegWriteM=1; RegWriteW=1; #1;
        check_forwarding("B: matches Memory -> 10", 2'b00, 2'b10);

        RdM=5'd10; RdW=5'd2; #1;
        check_forwarding("B: matches Writeback -> 01", 2'b00, 2'b01);

        RdM=5'd2; RdW=5'd2; #1;
        check_forwarding("B: matches both -> 10 (Memory priority)", 2'b00, 2'b10);

        Rs2E=5'd0; RdM=5'd0; RdW=5'd0; #1;
        check_forwarding("B: source is x0 -> never forward", 2'b00, 2'b00);

        //each RegWrite check on its own
        Rs1E=5'd1; Rs2E=5'd2; RdM=5'd10; RdW=5'd1; RegWriteM=1; RegWriteW=0; #1;
        check_forwarding("A: matches Writeback but RegWriteW=0 -> 00", 2'b00, 2'b00);

        RdM=5'd2; RdW=5'd11; RegWriteM=0; RegWriteW=1; #1;
        check_forwarding("B: matches Memory but RegWriteM=0 -> 00", 2'b00, 2'b00);

        RdM=5'd10; RdW=5'd2; RegWriteM=1; RegWriteW=0; #1;
        check_forwarding("B: matches Writeback but RegWriteW=0 -> 00", 2'b00, 2'b00);

        //full 5-bit compare: registers x16-x31
        Rs1E=5'd17; Rs2E=5'd2; RdM=5'd1; RdW=5'd11; RegWriteM=1; RegWriteW=1; #1;
        check_forwarding("A: x17 in Rs1E vs x1 in RdM (differ only in bit 4) -> 00", 2'b00, 2'b00);

        RdM=5'd17; #1;
        check_forwarding("A: x17 matches Memory -> 10", 2'b10, 2'b00);

        //both operands at once, from different stages
        Rs1E=5'd1; Rs2E=5'd2; RdM=5'd1; RdW=5'd2; RegWriteM=1; RegWriteW=1; #1;
        check_forwarding("A from Memory + B from Writeback", 2'b10, 2'b01);

        Rs1E=5'd1; Rs2E=5'd1; RdM=5'd1; RdW=5'd11; RegWriteM=1; RegWriteW=1; #1;
        check_forwarding("A and B both read x1, both from Memory", 2'b10, 2'b10);

                   //stalling logic tests//
        // forwarding inputs are zero, lw in Execute writes x3, decode reads different registers therefore there is no dependency
        RegWriteM=0; RegWriteW=0; Rs1E=5'd0; Rs2E=5'd0; RdM=5'd0; RdW=5'd0; 
        MispredictE=0; ResultSrcE=2'b10; RdE=5'd3; Rs1D=5'd8; Rs2D=5'd5; #1;
        check_stall("lw, no dependency -> no stall", 0,0,0,0);

        Rs1D=5'd3; #1; //Rs1D==RdE
        check_stall("lw: Decode reads the register rs1 needs -> stall", 1,1,1,0);

        Rs1D=5'd8; Rs2D=5'd3; #1; //Rs2D==RdE
        check_stall("lw, Decode reads the register rs2 needs -> stall", 1,1,1,0);

        Rs1D=5'd3; Rs2D=5'd3; #1;
        check_stall("lw, Decode reads the register both sources need -> stall", 1,1,1,0);

        //the instruction in Execute is not a load for the following tests
        Rs1D=5'd3; Rs2D=5'd5; ResultSrcE=2'b01; #1; //
        check_stall("ALU op (ResultSrc=01) -> no stall", 0,0,0,0);

        ResultSrcE=2'b11; #1;
        check_stall("jal/jalr (ResultSrc=11) -> no stall", 0,0,0,0);

        ResultSrcE=2'b00; #1;
        check_stall("lui (ResultSrc=00) -> no stall", 0,0,0,0);

        //full 5-bit compare: x17 vs x1 differ only in bit 4
        ResultSrcE=2'b10; RdE=5'd17; Rs1D=5'd1; Rs2D=5'd5; #1;
        check_stall("lw x17, Decode reads x1 -> no stall", 0,0,0,0);

        Rs1D=5'd17; #1;
        check_stall("lw x17, Decode reads x17 -> stall", 1,1,1,0);

                        //flushing logic tests//
        ResultSrcE=2'b01; RdE=5'd3; Rs1D=5'd8; Rs2D=5'd5; MispredictE=1; #1;   //not a load hence no dependency
        check_stall("branch taken / jal (MispredictE=1) -> flush D,E", 0,0,1,1);

        MispredictE=1; #1;
        check_stall("jalr (MispredictE=1) -> flush D,E", 0,0,1,1);

        //lw in Execute, Decode needs its result and the guess was wrong:
        //the correction wins hence no stall, both flushes
        ResultSrcE=2'b10; RdE=5'd3; Rs1D=5'd3; MispredictE=1; #1;
        check_stall("lwStall + mispredict -> correction wins", 0,0,1,1);

        //same load-use, guess is correct hence an ordinary stall again
        MispredictE=0; #1;
        check_stall("lwStall, no mispredict -> normal stall", 1,1,1,0);

        $display("\n%0d error(s)", errors);
        $finish;
    end
endmodule