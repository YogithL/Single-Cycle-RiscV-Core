`include "defines.vh" 

module ALU(
    input wire[31:0] A,
    input wire[31:0] B,
    input wire[3:0] ALUOpp,
    output reg[31:0] result
);

always @(*)
begin    
    case(ALUOpp)
        `AND: result = A & B;
        `OR: result = A | B;
        `XOR: result = A ^ B;
        
        `SLT: result = $signed(A) < $signed(B) ? 1:0;
        `LSL: result = A << B;
        `LSR: result = A >> B;
        `ASR: result = $signed(A) >>> B;
        
        `ADD: result = A + B;
        `SUB: result = A - B;
        default: result = 32'b0;
    endcase
end
endmodule



module RegFile(
    input wire clk,
    input wire reset,
    input wire WE,
    input wire[4:0] Add1, Add2, Add3,
    input wire[31:0] D3,
    output wire[31:0] D1, D2
);

reg[31:0] regFile [31:0];
integer i;

always @ (posedge clk or posedge reset)
begin   
    if(reset)
    begin
        for(i=0; i<32; i=i+1)
        begin
            regFile[i] = 32'b0;
        end
    end

    else if(WE && Add3 != 5'b0)
    begin
        regFile[Add3] <= D3;
    end   
end

assign D1 = (Add1 == 5'b0) ? 32'b0 : regFile[Add1];
assign D2 = (Add2 == 5'b0) ? 32'b0 : regFile[Add2];

endmodule



module Instruction(
    input wire[31:0] instr,
    output wire[6:0] opcode,
    output wire[2:0] funct3,
    output wire[4:0] rs1,
    output wire[4:0] rs2,
    output wire[4:0] rd,
    output wire instr30
    );

assign opcode = instr[6:0];
assign funct3 = instr[14:12];
assign rs1 = instr[19:15];
assign rs2 = instr[24:20];
assign rd = instr[11:7];
assign instr30 = instr[30];

endmodule



module ImmGen(
    input wire[31:0] instr,
    output reg[31:0] imm
    );

wire[6:0] opcode;
assign opcode = instr[6:0];

always @(*)
begin
    imm = 32'b0;
    
    case(opcode)
        `I_Type_ALU, `L_Type: imm = { {20{instr[31]}} , instr[31:20] };
        `LUI, `AUIPC: imm = { instr[31:12] , 12'b0 };
        `S_Type: imm = { {20{instr[31]}} , instr[31:25] , instr[11:7] };
        `B_Type: imm = { {19{instr[31]}} , instr[31] , instr[7] , instr[30:25] , instr[11:8] , 1'b0 };
        `JAL: imm = { {11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0 };
    
        default: imm = 32'b0;
    endcase
end
    
endmodule   



module RAM(
    input wire clk,
    input wire B, HW, W, sign,
    input wire WE,
    input wire RE,
    input wire[31:0] rs1_imm_Addr,
    input wire[31:0] rs2,
    output reg[31:0] rd
    );

wire [11:0] addr = rs1_imm_Addr[11:2];
wire [1:0] laneSel = rs1_imm_Addr[1:0];
reg[31:0] ram[0:4095];

always @(negedge clk)
begin
    if(WE & B)
    begin
        case(laneSel)
            2'b00: ram[addr][7:0] <= rs2[7:0];
            2'b01: ram[addr][15:8] <= rs2[7:0];
            2'b10: ram[addr][23:16] <= rs2[7:0];
            2'b11: ram[addr][31:24] <= rs2[7:0];
        endcase
    end
     
    else if(WE & HW)
    begin
        case(laneSel)
            2'b00: ram[addr][15:0] <= rs2[15:0];
            2'b10: ram[addr][23:16] <= rs2[15:0];
        endcase
    end
     
     else if(WE & W)
     begin
        ram[addr] <= rs2[31:0];
     end
end

always @(negedge clk)
begin
    if(RE) 
    begin
        if(B)
        begin
            case(laneSel)
                2'b00: rd <= sign ? {{24{ram[addr][7]}},  ram[addr][7:0]}   : {24'b0, ram[addr][7:0]};
                2'b01: rd <= sign ? {{24{ram[addr][15]}}, ram[addr][15:8]}  : {24'b0, ram[addr][15:8]};
                2'b10: rd <= sign ? {{24{ram[addr][23]}}, ram[addr][23:16]} : {24'b0, ram[addr][23:16]};
                2'b11: rd <= sign ? {{24{ram[addr][31]}}, ram[addr][31:24]} : {24'b0, ram[addr][31:24]};
            endcase
        end
        
        else if(HW)
        begin
            if(laneSel[1])
                rd <= sign ? {{16{ram[addr][31]}}, ram[addr][31:16]} : {16'b0, ram[addr][31:16]};
            else           
                rd <= sign ? {{16{ram[addr][15]}}, ram[addr][15:0]}  : {16'b0, ram[addr][15:0]};
        end
        
        else if(W)
        begin
            rd <= ram[addr];
        end
    end
    else 
    begin
        rd <= 32'b0; 
    end
end
endmodule
        
        

module Control(
    input wire[2:0] funct3,
    input wire[6:0] opcode,
    input wire instr30,
    output reg branchEnable,
    output reg [2:0] branchType,
    output reg JAL, JALR,
    output reg[3:0] regMUX,
    output reg WE, RE, regWrite,
    output reg B, HW, W, sign,
    output reg[3:0] ALUOpp,
    output reg ALUSRC
    );

always @(*)
begin
    branchEnable = 1'b0;
    branchType = 3'b0;
    JAL = 1'b0;
    JALR = 1'b0;
    regMUX = 3'b0;
    WE = 1'b0;
    RE = 1'b0;
    regWrite = 1'b0;
    B = 1'b0;
    HW = 1'b0;
    W = 1'b0;
    sign = 1'b0;
    ALUOpp = 4'b0;
    ALUSRC = 1'b0;
    
    case(opcode)
    `R_Type: begin
        regWrite = 1'b1;
        ALUSRC = 1'b0;
        regMUX = 3'b000;
        
        case(funct3)
            3'b000: ALUOpp = (instr30) ? `SUB : `ADD;
            3'b001: ALUOpp = `LSL;
            3'b010: ALUOpp = `SLT;
            3'b100: ALUOpp = `XOR;
            3'b101: ALUOpp = (instr30) ? `ASR : `LSR;
            3'b110: ALUOpp = `OR;
            3'b111: ALUOpp = `AND;
            default: ALUOpp = `ADD;
        endcase
    end
    
    `I_Type_ALU: begin
        regWrite = 1'b1;
        ALUSRC = 1'b1;
        regMUX = 3'b000;
        
        case(funct3)
            3'b000: ALUOpp = `ADD;
            3'b001: ALUOpp = `LSL;
            3'b010: ALUOpp = `SLT;
            3'b100: ALUOpp = `XOR;
            3'b101: ALUOpp = (instr30) ? `ASR : `LSR;
            3'b110: ALUOpp = `OR;
            3'b111: ALUOpp = `AND;
            default: ALUOpp = `ADD;
        endcase
    end
    
    `L_Type: begin
        regWrite = 1'b1;
        ALUSRC = 1'b1;
        ALUOpp = `ADD;
        RE = 1'b1;
        regMUX = 3'b010;
        
        case(funct3)
            3'b000: {B, sign} = 2'b11;
            3'b001: {HW, sign} = 2'b11;
            3'b010: W = 1'b1;
            3'b100: {B, sign} = 2'b10;
            3'b101: {HW, sign} = 2'b10;
            default: W = 1'b1;
         endcase
     end
     
     `JALR: begin
        regWrite = 1'b1;
        ALUSRC = 1'b1;
        ALUOpp = `ADD;
        regMUX = 3'b011;
        JALR = 1'b1;
      end
      
      `S_Type: begin
         ALUSRC = 1'b1;
         WE = 1'b1;
         ALUOpp = `ADD;
         
         case(funct3)
            3'b000: B = 1'b1;
            3'b001: HW = 1'b1;
            3'b010: W = 1'b1;
            default: W = 1'b1;
         endcase
       end
       
      `B_Type: begin
         branchEnable = 1'b1;
         case(funct3)
            3'b000: branchType = `BR_BEQ;
            3'b001: branchType = `BR_BNE;
            3'b100: branchType = `BR_BLT;
            3'b101: branchType = `BR_BGE;
            3'b110: branchType = `BR_BLTU;
            3'b111: branchType = `BR_BGEU;
        endcase
       end
        
      `LUI: begin
         regWrite = 1'b1;
         regMUX = 3'b001;
       end
       
      `AUIPC: begin
         regWrite = 1'b1;
         regMUX = 3'b111;
       end
        
      `JAL: begin
         regWrite = 1'b1;
         regMUX = 3'b011;
         JAL = 1'b1;
       end
   endcase
end
endmodule       
  
  

module controlManager(
    input wire[31:0] DS1,
    input wire[31:0] DS2,
    input wire branchEnable,
    input wire[2:0] branchType,
    input wire JAL, JALR,
    output reg[1:0] controlLine
    );
    
always @(*)
begin
    controlLine = 2'b00;
    
    if(branchEnable)
    begin
        case(branchType)
            `BR_BEQ: controlLine = (DS2 == DS1) ? 2'b10 : 2'b00; 
            `BR_BNE: controlLine = (DS2 != DS1) ? 2'b10 : 2'b00;
            `BR_BLT: controlLine = ($signed(DS1) < $signed(DS2)) ? 2'b10 : 2'b00; 
            `BR_BGE: controlLine = ($signed(DS1) >= $signed(DS2)) ? 2'b10 : 2'b00;
            `BR_BLTU: controlLine = (DS1 < DS2) ? 2'b10 : 2'b00; 
            `BR_BGEU: controlLine = (DS1 >= DS2) ? 2'b10 : 2'b00;
            
            default: controlLine = 2'b00;
        endcase
    end
    
    if(JAL)
        controlLine = 2'b10;
    else if(JALR)
        controlLine = 2'b01;
end
endmodule



module InstructionROM(
    input  wire [31:0] PC,  
    output reg [31:0] instr  
);
    reg [31:0] ROM [0:1023]; 

    initial begin
        $readmemh("program.mem", ROM);
    end
    
    always @(*)
    begin
        instr = ROM[PC[31:2]]; 
    end
    
endmodule    


        
module srcMUX(
    input wire[31:0] D2,
    input wire[31:0] imm,
    input wire srcLine,
    output wire [31:0] out 
    );
    
assign out = srcLine ? imm : D2;

endmodule



module controlMUX(
    input wire [31:0] pc4,    
    input wire [31:0] jalr,   
    input wire [31:0] br_jal, 
    input wire [1:0]  controlLine,
    output reg [31:0] out     
);

always @(*) begin
    case(controlLine)
        2'b01:   out = jalr;
        2'b10:   out = br_jal;
        2'b00:   out = pc4;
        default: out = pc4; 
    endcase
end

endmodule



module regMUX(
    input wire[31:0] ALUResult,
    input wire[31:0] LUI,
    input wire[31:0] Load,
    input wire[31:0] pc4,
    input wire[31:0] AUIPC,
    input wire[2:0] regLine,
    output reg[31:0] out
    );
    
always @(*)
begin
    case(regLine)
        3'b000: out = ALUResult;
        3'b001: out = LUI;
        3'b010: out = Load;
        3'b011: out = pc4;
        3'b111: out = AUIPC;
        
        default: out = ALUResult;
    endcase
end
endmodule    

