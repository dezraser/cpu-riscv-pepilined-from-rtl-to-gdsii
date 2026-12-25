`default_nettype none

module branch_predictor #(parameter ENTRIES = 16,   // number of table entries 
//instruction memory is 64 words long hence  at most 4 instructions share the same counter entry 
//and the divison between entries is based upon bits [5:2] ([1:0] are always 00) as these lower bits are the one that change when 
//instruction memory fetches one instruction after another; number of table entries is always power of 2 with respect to number of index bits
//addresses of two arbitrary instructions share the same [5:2] bits when try are multiple of 64 bytes apart (16 entries * 4 bytes) 

//use parameter for enforced settings, use localparam for values calculated from them
    parameter BP_EN   = 1)     // 1 = predict, 0 = always predict not taken
    (input  logic        clk, reset,
    // ---- Fetch stage: lookup ----
    input  logic [31:0] PCF, //current PC address in Fetch
    output logic        PredictedTakenF, //prediction decision
    output logic [31:0] PredictedTargetF, //where this instruction will jump to if taken
    // ---- Execute stage: update ----
    input  logic        UpdateE, //instruction in Execute is a branch or jump (counter is updated only in those cases)
    input  logic [31:0] PCE, //address of the branch in Execute
    input  logic        TakenE, //information whether branch was taken or not
    input  logic [31:0] TargetE); //information about actual target adress

    localparam indexWidth = (ENTRIES > 1) ? $clog2(ENTRIES) : 1;
//conditional statement: if (ENTRIES > 1) is true use $clog2(ENTRIES) (log base 2 of ENTRIES) index bits, otherwise use 1 index bit

//tables updated when a branch/jump appears in Execute
    logic        valid   [ENTRIES-1:0]; //valid = 1 means that since reset, at least one branch or jump instruction, at one of the addresses 
                                        //that map to slot n has been executed (reached Execute)
    logic [1:0]  counter [ENTRIES-1:0]; //table containing values of the counting state machine with 4 states that (2-bit dynamic predictor) make the prediction decision 
    logic [31:0] target  [ENTRIES-1:0]; 

    logic [indexWidth-1:0] idxF, idxE;
//declaration of two internal signals, 4 bit long each to allow reading and writing values from 0 to 15 (16 total), exactly one value per entry
//idxF selects which entry to read based on the address of the instruction that is being fetched at that moment, its valid bit, counter and target form the prediction
//idxE selects which entry to update based on the address of the branch/jump instruction that is in the Execute stage at that moment
//the entry is updated with the outcome of that branch/jump (counter step, valid, target)

    assign idxF = (ENTRIES > 1) ? PCF[indexWidth+1:2] : '0;
    assign idxE = (ENTRIES > 1) ? PCE[indexWidth+1:2] : '0;
// if (ENTRIES > 1) is true idxF and idxE take index from bits [5:2] (a 4-bit-wide array, only valid for ENTRIES value of 16), otherwise an index is taken as all zeros regardless of the instreuction's address

    // ---- lookup (combinational) ----
    assign PredictedTakenF  = BP_EN && valid[idxF] && counter[idxF][1];
    //prediction that branch will be taken is done only when BP_EN (prediction) is asserted/switched on, at least one branch or jump instruction at one of the addresses that 
    //map to the slot idxF is reading has been executed and counter MSB at that is 1 
    assign PredictedTargetF = target[idxF]; //PredictedTargetF only used by fetch (in the same cycle) if PredictedTakenF is taken and acts as one of PCNext mux inputs

    always_ff @(posedge clk) begin
        if (reset) begin
            for (int i = 0; i < ENTRIES; i++) begin
                valid[i]   <= 1'b0;
                counter[i] <= 2'b01; // weakly not taken as the starting state after reset
                target[i]  <= 32'b0;
            end
        end
        else if (UpdateE) begin
            valid[idxE] <= 1'b1;
            if (TakenE) begin
                target[idxE] <= TargetE; //the entry is chosen by the branch's own address, the target address is what is stored in the entry
                if (counter[idxE] != 2'b11) counter[idxE] <= counter[idxE] + 2'b01;
            end
            else begin
                if (counter[idxE] != 2'b00) counter[idxE] <= counter[idxE] - 2'b01;
            end
        end
    end
endmodule

`default_nettype wire

