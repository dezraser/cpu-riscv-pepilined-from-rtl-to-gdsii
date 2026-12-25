`include "branch_predictor.sv"

//testbench checks that the predictor learns correctly (counters step up and down and stop at the ends,
//start at 01, store the target on taken updates and keep it on not-taken ones, and change only when UpdateE is set), 
//that it looks up the right entry and that it predicts taken only when the entry is valid, the counter says taken, and prediction is switched on
//it also checks that the two parameter options (BP_EN = 0, ENTRIES = 1) behave as intended

module branch_predictor_sv;
   logic        clk, reset;
   logic [31:0] PCF;
   logic        PredictedTakenF;
   logic [31:0] PredictedTargetF;
   logic        UpdateE;
   logic [31:0] PCE;
   logic        TakenE;
   logic [31:0] TargetE;
   logic [31:0] PredTargetF_off, PredTargetF_one;

   int errors = 0;

   branch_predictor dut (.*);

   branch_predictor #(.BP_EN(0)) dut_off //prediction switched off
       (.clk(clk), .reset(reset), .PCF(PCF), .PredictedTakenF(PredTakenF_off), .PredictedTargetF(PredTargetF_off), .UpdateE(UpdateE), .PCE(PCE), .TakenE(TakenE), .TargetE(TargetE));

   branch_predictor #(.ENTRIES(1)) dut_one //one-entry predictor
       (.clk(clk), .reset(reset), .PCF(PCF), .PredictedTakenF(PredTakenF_one), .PredictedTargetF(PredTargetF_one), .UpdateE(UpdateE), .PCE(PCE), .TakenE(TakenE), .TargetE(TargetE));

    always begin
        clk = 1; #5; clk = 0; #5;
    end
    
    task check(input string name, input [31:0] pc, input expTaken, input [31:0] expTarget);
       PCF = pc; #1; //when a task argument has the same name as a signal in the module then inside this task that name represents the argument, not the signal
       if (PredictedTakenF === expTaken && (!expTaken || PredictedTargetF === expTarget))
           $display("PASS %-62s Taken=%b Target=%h", name, PredictedTakenF, PredictedTargetF);
       else begin
           $display("FAIL %-62s Taken=%b (expected: %b) Target=%h (expected: %h)", name, PredictedTakenF, expTaken, PredictedTargetF, expTarget);
           errors++;
       end
   endtask

    //check the one-entry predictor
   task check_one(input string name, input [31:0] pc, input expTaken, input [31:0] expTarget);
       PCF = pc; #1;
       if (PredTakenF_one === expTaken && (!expTaken || PredTargetF_one === expTarget))
           $display("PASS %-62s Taken=%b Target=%h", name, PredTakenF_one, PredTargetF_one);
       else begin
           $display("FAIL %-62s Taken=%b (expected: %b) Target=%h (expected: %h)", name, PredTakenF_one, expTaken, PredTargetF_one, expTarget);
           errors++;
       end
   endtask

   //check the switched-off predictor, it must never predict taken
   task check_off(input string name, input [31:0] pc);
       PCF = pc; #1;
       if (PredTakenF_off === 1'b0)
           $display("PASS %-62s Taken=%b", name, PredTakenF_off);
       else begin
           $display("FAIL %-62s Taken=%b (expected: 0)", name, PredTakenF_off);
           errors++;
       end
   endtask

    task update (input [31:0] pc, input taken, input [31:0] target);
    PCE = pc; TakenE = taken; TargetE = target;
    UpdateE = 1; 
    @(posedge clk); #1; //the table is updated only on a positive clock edge
    UpdateE = 0; 
    endtask
 
 initial begin
    UpdateE = 0; PCF = 32'h0; PCE = 32'h0; TakenE = 0; TargetE = 32'h0;

    //Test 1: right after reset
    reset = 1;
    @(posedge clk); #1;
    reset = 0;
    for (int i = 0; i < 16; i++)
        check($sformatf("after reset: entry %0d -> not taken", i), i*4, 0, 32'h0);

    //Test 2: count up
    update(32'h30, 1, 32'h18); //entry 12
    check("taken once -> counter transitions to 10 -> predict taken", 32'h30, 1, 32'h18);
    update(32'h30, 1, 32'h18);
    check("taken twice -> counter transitions to 11 -> predict taken", 32'h30, 1, 32'h18);
    update(32'h30, 1, 32'h18);
    check("taken thrice -> counter stays at 11 -> predict taken", 32'h30, 1, 32'h18);
    
    //Test 3: count down
    update(32'h30, 0, 32'h17); //changing target address doesn't matter because since branch is not taken it wont be stored anyway                    
    check("not taken once -> counter transitions to 10 -> predict falsely taken", 32'h30, 1, 32'h18);
    update(32'h30, 0, 32'h17);                      
    check("not taken twice -> counter transitions to 01 -> predict not taken", 32'h30, 0, 32'h0);
    update(32'h30, 0, 32'h17);                      
    check("not taken thrice -> counter transitions to 00 -> predict not taken", 32'h30, 0, 32'h0);
    update(32'h30, 0, 32'h17);                      
    check("not taken four times -> counter stays at 00 -> predict not taken", 32'h30, 0, 32'h0);

    //Test 4: target stored when update is taken and not changed by a not-taken branch
    update(32'h30, 1, 32'h20);
    check("taken once from 00 -> counter transitions to 01 -> still not taken", 32'h30, 0, 32'h0);
    update(32'h30, 1, 32'h20);
    check("taken again -> counter transitions to 10 -> NEW target 0x20 replaced 0x18", 32'h30, 1, 32'h20);
    update(32'h30, 1, 32'h20);                   // counter transitions to 11
    update(32'h30, 0, 32'h24);                   // counter transitions to 10, target must stay 0x20
    check("target still 0x20", 32'h30, 1, 32'h20);
    //state now: entry 12 = counter 10, target 0x20

    //Test 5: UpdateE = 0 hence nothing changes
    PCE = 32'h1C; TakenE = 1; TargetE = 32'h40; UpdateE = 0; //entry 7 at address 0x1C, untouched so far
    @(posedge clk); @(posedge clk); #1;//two edges with no update
    check("UpdateE = 0 for two edges -> entry 7 still not taken", 32'h1C, 0, 32'h0);

    //Test 6: entries are independent
    update(32'h1C, 1, 32'h08); // entry 7: counter 10, target address is 0x08
    check("entry 7 MSB is 1 -> 0x1C predict taken to 0x08", 32'h1C, 1, 32'h08);
    check("entry 12 untouched -> 0x30 still taken to 0x20", 32'h30, 1, 32'h20);

    //Test 7: addresses 64 bytes apart share an entry
    check("0x70 shares entry 12 -> predict taken to 0x20", 32'h70, 1, 32'h20);
    update(32'h70, 0, 32'h0); //0x70 maps to entry 12 hence counter transitions: 10 → 01
    check("update at 0x70 not taken -> 0x30 now not taken", 32'h30, 0, 32'h0); //stored target in entry 12 is still 32'h20

    //Test 8 and 9: three branch_predictor functions
    reset = 1;
    @(posedge clk); #1;
    reset = 0; //reset all 3 check functions
    update(32'h30, 1, 32'h18); // counter transitions to state 10 for all three
    check("entry at address 0x30 in state 10 -> taken to 0x18", 32'h30, 1, 32'h18);
    check("entry at address 0x1C remains in state 01 -> not taken", 32'h1C, 0, 32'h0);
    check_off("BP_EN = 0: 0x30 in state 10 -> still never taken", 32'h30); //switch is off
    check_off("BP_EN = 0: 0x1C remains in state 01 -> never taken", 32'h1C);
    check_one("ENTRIES = 1: entry at address 0x30 in state 10 -> taken to 0x18 and occupies its only entry", 32'h30, 1, 32'h18);
    check_one("ENTRIES = 1: 0x1C shares the one entry -> taken", 32'h1C, 1, 32'h18);
    
    $display("\n%0d error(s)", errors);
    $finish;
end
endmodule
 