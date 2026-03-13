//DECODER OPCODES
`define R_Type     7'b0110011

`define I_Type_ALU 7'b0010011
`define L_Type     7'b0000011
`define JALR       7'b1100111

`define S_Type     7'b0100011

`define B_Type     7'b1100011

`define LUI        7'b0110111
`define AUIPC      7'b0010111

`define JAL        7'b1101111



//ALU CONTROLS
//Logical
`define AND 4'b0000
`define OR 4'b0001
`define XOR 4'b0010

`define SLT 4'b0011
`define LSL 4'b0100
`define LSR 4'b0101
`define ASR 4'b0110

//Arithmetic
`define ADD 4'b0111
`define SUB 4'b1000



//BRANCH TYPES
`define BR_BEQ  3'b000
`define BR_BNE  3'b001
`define BR_BLT  3'b100
`define BR_BGE  3'b101
`define BR_BLTU 3'b110
`define BR_BGEU 3'b111