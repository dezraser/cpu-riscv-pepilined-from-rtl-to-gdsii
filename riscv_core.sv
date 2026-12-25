`default_nettype none
`include "program_counter.sv"
`include "control_unit.sv"
`include "register_file.sv"
`include "extend.sv"
`include "alu.sv"
`include "hazard_unit.sv"
`include "branch_predictor.sv"

 module riscv_core #(parameter BP_EN = 1)
      (input  logic clk, reset,

       //instruction memory interface (Fetch)
       input  logic [31:0] InstrF,
       output logic [31:0] PCF,
       
       //data memory interface (Memory)
       input  logic [31:0] ReadDataM,
       output logic [31:0] ALUResultM, WriteDataM,  
       output logic        MemWriteM);

//SIGNAL DECLARATIONS
 //Fetch stage signals
    logic [31:0] PCNextF, PCPlus4F;

//Decode stage signals   
    logic [31:0] InstrD, PCD, PCPlus4D, RD1D, RD2D, ImmExtD;
    logic        RegWriteD, ALUSrcD, MemWriteD;
    logic [2:0]  ImmSrcD, PCCtrlD;
    logic [4:0]  ALUControlD;
    logic [1:0]  ResultSrcD;
    logic [4:0]  Rs1D, Rs2D, RdD;

 //Execute stage signals
    logic [31:0] RD1E, RD2E, ImmExtE, PCE, PCPlus4E;      
    logic [31:0] SrcAE, SrcBE, WriteDataE, ALUResultE, PCTargetE;  
    logic        RegWriteE, ALUSrcE, MemWriteE, ZeroE, NegativeE;
    logic [2:0]  PCCtrlE;
    logic [4:0]  ALUControlE;
    logic [1:0]  ResultSrcE, PCSrcE;
    logic [4:0]  Rs1E, Rs2E, RdE;
    logic [1:0]  ForwardAE, ForwardBE;

//Memory stage signals
    logic [31:0] PCPlus4M, ImmExtM, ForwardResultM;
    logic [4:0]  RdM;
    logic        RegWriteM;
    logic [1:0]  ResultSrcM;

//Writeback stage signals
    logic [31:0] ALUResultW, ReadDataW, PCPlus4W, ImmExtW, ResultW;
    logic        RegWriteW;
    logic [1:0]  ResultSrcW;
    logic [4:0]  RdW;

//Hazard unit signals
    logic StallF, StallD, FlushD, FlushE;   

 //Branch predictor signals
    logic        PredTakenF, PredTakenD, PredTakenE;
    logic [31:0] PredTargetF, PredTargetD, PredTargetE;
    logic        UpdateE, ActualTakenE, MispredictE;
    logic [31:0] ActualTargetE;

//IMPORTED LOGIC BLOCK DECLARATIONS
program_counter pc_module (.clk(clk), //.port_name(wire name)
                           .reset(reset),
                           .enable(~StallF), //NOT gate on the wire
                           .PCNext(PCNextF),
                           .PC(PCF));

extend e_module (.Instr(InstrD),
                 .ImmSrc(ImmSrcD),
                 .ImmExt(ImmExtD));

alu alu_module (.A(SrcAE),
                .B(SrcBE),
                .ALUControl(ALUControlE),
                .ALUResult(ALUResultE),
                .Zero(ZeroE),
                .Negative(NegativeE));

control_unit cu_module (.opcode   (InstrD[6:0]),
                        .funct3   (InstrD[14:12]),
                        .funct7b5 (InstrD[30]),
                        .RegWriteD   (RegWriteD),
                        .ImmSrcD     (ImmSrcD),
                        .ALUSrcD     (ALUSrcD),
                        .ALUControlD (ALUControlD),
                        .MemWriteD   (MemWriteD),
                        .ResultSrcD  (ResultSrcD),
                        .PCCtrlD     (PCCtrlD));

register_file rf_module (.clk  (clk),
                         .WE3  (RegWriteW), //from Writeback
                         .A1   (Rs1D),
                         .A2   (Rs2D),
                         .A3   (RdW), //from Writeback
                         .WD3  (ResultW), //from Writeback
                         .RD1  (RD1D),
                         .RD2  (RD2D));

hazard_unit hu_module (.Rs1D(Rs1D), 
                       .Rs2D(Rs2D),
                       .Rs1E(Rs1E),
                       .Rs2E(Rs2E), 
                       .RdE(RdE),
                       .RdM(RdM),
                       .RdW(RdW),
                       .RegWriteM(RegWriteM), 
                       .RegWriteW(RegWriteW),
                       .ResultSrcE(ResultSrcE), 
                       .MispredictE(MispredictE),
                       .ForwardAE(ForwardAE), 
                       .ForwardBE(ForwardBE),
                       .StallF(StallF), 
                       .StallD(StallD), 
                       .FlushD(FlushD), 
                       .FlushE(FlushE));

branch_predictor #(.ENTRIES(16), .BP_EN(BP_EN)) bp_module (.clk(clk), 
                                                           .reset(reset),
                                                           .PCF(PCF), 
                                                           .PredictedTakenF(PredTakenF), 
                                                           .PredictedTargetF(PredTargetF),
                                                           .UpdateE(UpdateE), 
                                                           .PCE(PCE), 
                                                           .TakenE(ActualTakenE), 
                                                           .TargetE(ActualTargetE));

//MULTIPLEXERS
//Every mux has its own always_comb because variables inside an always_comb block are outside of its trigger list
//Forwarding muxes use the output of the Result mux as one of its inputs
//Fowarding mux A
always_comb begin
     case (ForwardAE)
     2'b00: SrcAE = RD1E;
     2'b01: SrcAE = ResultW;
     2'b10: SrcAE = ForwardResultM;
     default: SrcAE = RD1E;
     endcase
end

//Fowarding mux B
always_comb begin
     case (ForwardBE) //SrcBE = WriteDataE
     2'b00: WriteDataE = RD2E;
     2'b01: WriteDataE = ResultW;
     2'b10: WriteDataE = ForwardResultM;
     default: WriteDataE = RD2E;
     endcase
end

//PCNext mux control signal (2'b00 for all the other instructions)
always_comb begin
    case (PCCtrlE)
        3'b001:  PCSrcE = 2'b01;                       //jal
        3'b010:  PCSrcE = 2'b10;                       //jalr
        3'b011:  PCSrcE = ZeroE ? 2'b01 : 2'b00;  //beq taken/not taken
        3'b100:  PCSrcE = ~ZeroE ? 2'b01 : 2'b00;  //bne taken/not taken
        3'b101:  PCSrcE = ($signed(SrcAE) <  $signed(WriteDataE)) ? 2'b01 : 2'b00;  //blt taken/not taken
        3'b110:  PCSrcE = ($signed(SrcAE) >= $signed(WriteDataE)) ? 2'b01 : 2'b00;  //bge taken/not taken
        default: PCSrcE = 2'b00;                      
    endcase
end
//$signed tells the CPU to read 32 bits as two's complement ensuring ALU outputs correct result when working with negative numbers

// PCNext mux  (select and targets are fed back from Execute)
always_comb begin
    if (MispredictE) PCNextF = ActualTakenE ? ActualTargetE : PCPlus4E; //correct a wrong guess
    else if (PredTakenF) PCNextF = PredTargetF; //follow the guess
    else PCNextF = PCPlus4F; //sequential
end

//Result mux
always_comb begin
    case (ResultSrcW)
        2'b00: ResultW = ImmExtW;
        2'b01: ResultW = ALUResultW;
        2'b10: ResultW = ReadDataW;
        2'b11: ResultW = PCPlus4W;
        default: ResultW = ALUResultW;
    endcase
end

//Memory-stage forwarding mux
always_comb begin
    case (ResultSrcM)
    2'b00: ForwardResultM = ImmExtM; //for lui instruction
    2'b11:   ForwardResultM = PCPlus4M; //for jal/jalr instructions
    default: ForwardResultM = ALUResultM;
    endcase //no 2'b10 case as it corresponds to lw which causes a stall rather than a forwarding
end

//----F/D pipeline register----
always_ff @(posedge clk) begin
    if (reset || FlushD) begin
        InstrD   <= 0;
        PCD      <= 0;
        PCPlus4D <= 0;
        PredTakenD <= 0; 
        PredTargetD <= 0;
    end 
else if (!StallD) begin
        InstrD   <= InstrF;
        PCD      <= PCF;
        PCPlus4D <= PCPlus4F;
        PredTakenD <= PredTakenF; 
        PredTargetD <= PredTargetF;
    end
end

//PIPELINE REGISTERS
//----D/E pipeline register----
always_ff @(posedge clk) begin
    if (reset || FlushE) begin 
        //control
        RegWriteE   <= 0;
        ResultSrcE  <= 0;
        MemWriteE   <= 0;
        ALUSrcE     <= 0;
        ALUControlE <= 0;
        PCCtrlE     <= 0;
        PredTakenE <= 0;
        // data
        RD1E        <= 0;
        RD2E        <= 0;
        ImmExtE     <= 32'b0;
        PCE         <= 32'b0;
        PCPlus4E    <= 32'b0;
        PredTargetE <= 0;
        // register numbers
        Rs1E        <= 5'b0;
        Rs2E        <= 5'b0;
        RdE         <= 5'b0;
    end 
    else begin
        // control
        RegWriteE   <= RegWriteD;
        ResultSrcE  <= ResultSrcD;
        MemWriteE   <= MemWriteD;
        ALUSrcE     <= ALUSrcD;
        ALUControlE <= ALUControlD;
        PCCtrlE     <= PCCtrlD;
        PredTakenE <= PredTakenD;
        // data
        RD1E        <= RD1D;
        RD2E        <= RD2D;
        ImmExtE     <= ImmExtD;
        PCE         <= PCD;
        PCPlus4E    <= PCPlus4D;
        PredTargetE <= PredTargetD;
        // register numbers
        Rs1E        <= Rs1D;
        Rs2E        <= Rs2D;
        RdE         <= RdD;
    end
end

//----E/M pipeline register----
always_ff @(posedge clk) begin
    if (reset) begin
        //control
        RegWriteM   <= 0;
        ResultSrcM  <= 0;
        MemWriteM   <= 0;
        // data
        ALUResultM  <= 32'b0;
        WriteDataM  <= 32'b0;
        ImmExtM     <= 32'b0;
        PCPlus4M    <= 32'b0;
        // register numbers
        RdM         <= 5'b0;
    end 
    else begin
        // control
        RegWriteM   <= RegWriteE;
        ResultSrcM  <= ResultSrcE;
        MemWriteM   <= MemWriteE;
        // data
        ALUResultM  <= ALUResultE;
        WriteDataM  <= WriteDataE;
        ImmExtM     <= ImmExtE;
        PCPlus4M    <= PCPlus4E;
        // register numbers
        RdM         <= RdE;
    end
end

//----M/W pipeline register----
always_ff @(posedge clk) begin
    if (reset) begin
        // control
        RegWriteW   <= 1'b0;
        ResultSrcW  <= 2'b00;
        // data
        ALUResultW  <= 32'b0;
        ReadDataW   <= 32'b0;
        PCPlus4W    <= 32'b0;
        ImmExtW     <= 32'b0;
        // register number
        RdW         <= 5'b0;
    end
    else begin
        // control
        RegWriteW   <= RegWriteM;
        ResultSrcW  <= ResultSrcM;
        // data
        ALUResultW  <= ALUResultM;
        ReadDataW   <= ReadDataM;
        PCPlus4W    <= PCPlus4M;
        ImmExtW     <= ImmExtM;
        // register number
        RdW         <= RdM;
    end
end

//CONTINIOUS ASSIGNMENTS
assign PCPlus4F = PCF + 4; //ALU computing next address automatically
assign SrcBE = ALUSrcE ? ImmExtE : WriteDataE; //ALUSrc mux
assign PCTargetE = PCE + ImmExtE; //brach/jump target PC address now computed in Execute stage
assign Rs1D = InstrD[19:15]; //needed for the hazard unit
assign Rs2D = InstrD[24:20];
assign RdD  = InstrD[11:7];

//CONTINIOUS BRANCH PREDICTION ASSIGNMENTS
assign UpdateE = (PCCtrlE != 3'b000); //a real branch/jump is in Execute
assign ActualTakenE = (PCSrcE != 2'b00); //what actually happens
assign ActualTargetE = (PCSrcE == 2'b10) ? {ALUResultE[31:1], 1'b0} : PCTargetE;   // jalr uses the ALU
//using {ALUResultE[31:1], 1'b0} instead of ALUResultE ensures that lsb is always zero, 
//hence the address PC jumps to is never odd (jalr requires lsb of the target address to be 0)
assign MispredictE = (PredTakenE != ActualTakenE) || (ActualTakenE && (PredTargetE != ActualTargetE));

endmodule
`default_nettype wire
