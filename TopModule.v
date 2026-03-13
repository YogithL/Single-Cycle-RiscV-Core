module RISCV_Top(
    input wire clk,
    input wire reset,
    output wire [7:0] led
    );

reg [31:0] PC;
wire [31:0] PC4;
wire [31:0] JALR;
wire [31:0] PCImm;

wire [31:0] instr;
wire [6:0] opcode;
wire [2:0] funct3;
wire [4:0] rs1;
wire [4:0] rs2;
wire [4:0] rd_addr;
wire instr30;

wire [31:0] imm;

wire branchEnable;
wire [2:0] branchType;
wire JALF, JALRF;
wire [3:0] regLine_wire;
wire WE, RE, regWrite;
wire B, HW, W, sign;
wire [3:0] ALUOpp;
wire ALUSRC;

wire [1:0] controlLine;
wire [31:0] D1, D2;
wire [31:0] ram_rd;

wire [31:0] alu_result;

wire [31:0] src_mux_out;
wire [31:0] reg_mux_out;
wire [31:0] pc_mux_out;

assign PC4 = PC + 4;
assign JALR = alu_result & 32'hFFFF_FFFE;
assign PCImm = PC + imm;
assign led = alu_result[7:0];

always @(posedge clk) 
begin
    if (reset) 
    begin
        PC <= 32'b0;
    end 
    
    else 
    begin
        PC <= pc_mux_out;
    end
end

InstructionROM instructionrom(
    PC, 
    instr
);

Instruction instruction(
    instr,
    opcode,
    funct3,
    rs1,
    rs2,
    rd_addr,
    instr30
);

ImmGen immgen(
    instr,
    imm
);

Control control(
    funct3,
    opcode,
    instr30,
    branchEnable,
    branchType,
    JALF,
    JALRF,
    regLine_wire, 
    WE,
    RE,
    regWrite,
    B,
    HW,
    W,
    sign,
    ALUOpp,
    ALUSRC
);

controlManager controlmanager(
    D1,
    D2,
    branchEnable,
    branchType,
    JALF,
    JALRF,
    controlLine
);

ALU alu(
    D1,
    src_mux_out,
    ALUOpp,
    alu_result
);

RegFile regfile(
    clk,
    reset,
    regWrite,
    rs1,
    rs2,
    rd_addr,
    reg_mux_out,
    D1,
    D2
);

RAM ram (
    clk,
    B,
    HW,
    W,
    sign,
    WE,
    RE,
    alu_result,
    D2,
    ram_rd
);

controlMUX controlmux(
    PC4,
    JALR,
    PCImm,
    controlLine,
    pc_mux_out
);

regMUX regmux(
    alu_result,
    imm,
    ram_rd,
    PC4,
    PCImm,
    regLine_wire[2:0],
    reg_mux_out
);

srcMUX srcmux ( 
    D2,
    imm,
    ALUSRC,
    src_mux_out
);

endmodule