`default_nettype none

module control_unit(input  logic [6:0] opcode,
                    input  logic [2:0] funct3,
                    input  logic       funct7b5,
                    output logic       RegWriteD,
                    output logic [2:0] ImmSrcD,
                    output logic       ALUSrcD,
                    output logic [4:0] ALUControlD,
                    output logic       MemWriteD,
                    output logic [1:0] ResultSrcD, 
                    output logic [2:0] PCCtrlD);

always_comb begin
    // defaults
    RegWriteD = 0; ImmSrcD = 3'b000; ALUSrcD = 0; ALUControlD = 5'b00000;
    MemWriteD = 0; ResultSrcD = 2'b00; PCCtrlD = 3'b000; 
    
    case (opcode)
        //R-type
        7'b0110011: begin
            RegWriteD  = 1;
            ImmSrcD    = 3'b000;    
            ALUSrcD    = 0;         
            MemWriteD  = 0;
            ResultSrcD = 2'b01;     //ALU result
            PCCtrlD = 3'b000; 
            case (funct3)
            3'b000: ALUControlD = funct7b5 ? 5'b01010 : 5'b00010;  // sub or add
                3'b110: ALUControlD = 5'b00111;   //or
                3'b111: ALUControlD = 5'b00011;   //and
                3'b001: ALUControlD = 5'b00000;   //sll
                3'b101: ALUControlD = 5'b10000;   //srl
                3'b010: ALUControlD = 5'b00001;   //slt
                default: ALUControlD = 5'b00000;
            endcase
        end

               //I-type 
        7'b0010011: begin
            RegWriteD  = 1;
            ImmSrcD    = 3'b000;
            ALUSrcD    = 1;
            MemWriteD  = 0;
            ResultSrcD = 2'b01;
            PCCtrlD = 3'b000;
            case (funct3)
                3'b000: ALUControlD = 5'b00010;   //addi
                3'b110: ALUControlD = 5'b00111;   //ori
                3'b111: ALUControlD = 5'b00011;   //andi
                3'b001: ALUControlD = 5'b00000;   //slli
                3'b101: ALUControlD = 5'b10000;   //srli
                3'b010: ALUControlD = 5'b00001;   //slti
                default: ALUControlD = 5'b00000;
            endcase
        end

         // B-type
        7'b1100011: begin
            RegWriteD  = 0;
            ImmSrcD    = 3'b010;
            ALUSrcD    = 0;
            ALUControlD = 5'b01010; //sub for all
            MemWriteD  = 0;
            ResultSrcD = 2'b00;     // dont care state
            case (funct3)
                3'b000: PCCtrlD = 3'b011;       //beq
                3'b001: PCCtrlD = 3'b100;      //bne
                3'b100: PCCtrlD = 3'b101;   //blt
                3'b101: PCCtrlD = 3'b110;  //bge
                default: PCCtrlD = 3'b000; //default
            endcase
        end

         //lw
         7'b0000011: begin
         RegWriteD  = 1;
         ImmSrcD    = 3'b000;
         ALUSrcD = 1;
         MemWriteD = 0;
         ResultSrcD = 2'b10;
         ALUControlD = 5'b00010;
         PCCtrlD = 3'b000; 
         end

            //sw
         7'b0100011: begin
         RegWriteD  = 0;
         ImmSrcD    = 3'b001;
         ALUSrcD = 1;
         MemWriteD = 1;
         ResultSrcD = 2'b00;
         ALUControlD = 5'b00010;
         PCCtrlD = 3'b000; 
         end

         //jal
         7'b1101111: begin
         RegWriteD  = 1;
         ImmSrcD    = 3'b100;
         ALUSrcD = 0;
         MemWriteD = 0;
         ResultSrcD = 2'b11;
         ALUControlD = 5'b00000;
         PCCtrlD = 3'b001; 
         end
 
        //jalr
         7'b1100111: begin
         RegWriteD  = 1;
         ImmSrcD    = 3'b000;
         ALUSrcD = 1;
         MemWriteD = 0;
         ResultSrcD = 2'b11;
         ALUControlD = 5'b00010;
         PCCtrlD = 3'b010; 
         end

         //lui
         7'b0110111: begin
         RegWriteD  = 1;
         ImmSrcD    = 3'b011;
         ALUSrcD = 0;
         MemWriteD = 0;
         ResultSrcD = 2'b00;
         ALUControlD = 5'b00000;
         PCCtrlD = 3'b000; 
         end
        
        default: begin
            RegWriteD = 0; ImmSrcD = 3'b000; ALUSrcD = 0; ALUControlD = 5'b00000;
            MemWriteD = 0; ResultSrcD = 2'b00; PCCtrlD = 3'b000;  
        end
    endcase
end

endmodule

`default_nettype wire