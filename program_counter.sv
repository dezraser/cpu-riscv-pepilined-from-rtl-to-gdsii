`default_nettype none

module program_counter (input logic clk,
                        input logic reset,
                        input logic enable,
                        input logic [31:0] PCNext, 
                        output logic [31:0] PC);

always_ff @(posedge clk)    //Synchronous reset waits for the next clock edge
            if(reset) PC <= 0;
            else if (enable) PC <= PCNext; //if enable is 0 PC gets stalled
            
//Aynchronous reset clears PC the instant reset asserts
//always_ff @(posedge clk, posedge reset)
//            if (reset) PC <= 0;
//            else       PC <= PCNext;
endmodule

`default_nettype wire