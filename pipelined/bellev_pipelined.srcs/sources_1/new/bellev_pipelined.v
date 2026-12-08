`timescale 1ns / 1ps

module bellev_pipelined(CLK, RST, dbg_pc);
    input CLK, RST;
    output [31:0] dbg_pc;

    // Decode PR
    wire [31:0] DE_PC;
    wire [31:0] DE_IR;
    wire DE_V;
    wire take_branch;
    wire [31:0] branch_target;
    wire load_use_stall;

    // Execute PR
    wire [31:0] EX_IMM, EX_PC;
    wire [31:0] EX_SR1_VAL, EX_SR2_VAL;
    wire [4:0] EX_SR1_NUM, EX_SR2_NUM, EX_DR;
    wire [1:0] EX_ALUOP;
    wire [2:0] EX_FUNCT3;
    wire [6:0] EX_OPCODE;
    wire EX_BIT30, EX_V;
    wire EX_REG_WRITE;

    // Memory PR
    wire [31:0] MEM_ALU_VAL;
    wire [4:0] MEM_DR;
    wire MEM_V, MEM_REG_WRITE;
    wire MEM_IS_LOAD;
    wire MEM_IS_STORE;
    wire [31:0] MEM_STORE_VAL;
    wire [2:0] MEM_FUNCT3;

    // Writeback PR
    wire [31:0] WB_VAL;
    wire [4:0] WB_DR;
    wire WB_V, WB_REG_WRITE;

    assign dbg_pc = DE_PC;    // for Yosys synthesis

    fetch_stage fetch(
        .CLK(CLK), .RST(RST), .take_branch(take_branch),
        .branch_target(branch_target), .DE_PC(DE_PC), .DE_IR(DE_IR),
        .DE_V(DE_V), .load_use_stall(load_use_stall)
    );

    decode_stage decode(
        .CLK(CLK), .RST(RST), .take_branch(take_branch),
        .DE_PC(DE_PC), .DE_IR(DE_IR), .DE_V(DE_V),
        .EX_IMM(EX_IMM), .EX_PC(EX_PC), .EX_SR1_VAL(EX_SR1_VAL),
        .EX_SR1_NUM(EX_SR1_NUM), .EX_SR2_VAL(EX_SR2_VAL), .EX_SR2_NUM(EX_SR2_NUM),
        .EX_DR(EX_DR), .EX_ALUOP(EX_ALUOP), .EX_FUNCT3(EX_FUNCT3),
        .EX_OPCODE(EX_OPCODE), .EX_BIT30(EX_BIT30), .EX_V(EX_V),
        .EX_REG_WRITE(EX_REG_WRITE),
        .WB_DR(WB_DR), .WB_V(WB_V), .WB_VAL(WB_VAL), .WB_REG_WRITE(WB_REG_WRITE),
        .load_use_stall(load_use_stall)
    );

    execute_stage execute(
        .CLK(CLK), .RST(RST), .take_branch(take_branch), .branch_target(branch_target),
        .EX_IMM(EX_IMM), .EX_PC(EX_PC), .EX_SR1_VAL(EX_SR1_VAL),
        .EX_SR1_NUM(EX_SR1_NUM), .EX_SR2_VAL(EX_SR2_VAL), .EX_SR2_NUM(EX_SR2_NUM),
        .EX_DR(EX_DR), .EX_ALUOP(EX_ALUOP), .EX_FUNCT3(EX_FUNCT3),
        .EX_OPCODE(EX_OPCODE), .EX_BIT30(EX_BIT30), .EX_V(EX_V),
        .EX_REG_WRITE(EX_REG_WRITE),
        .WB_V(WB_V), .WB_VAL(WB_VAL), .WB_REG_WRITE(WB_REG_WRITE), .WB_DR(WB_DR),
        .MEM_V(MEM_V), .MEM_DR(MEM_DR), .MEM_REG_WRITE(MEM_REG_WRITE),
        .MEM_ALU_VAL(MEM_ALU_VAL), .MEM_IS_LOAD(MEM_IS_LOAD),
        .MEM_IS_STORE(MEM_IS_STORE), .MEM_STORE_VAL(MEM_STORE_VAL),
        .MEM_FUNCT3(MEM_FUNCT3)
    );

    memory_stage mem(
        .CLK(CLK), .RST(RST), .MEM_ALU_VAL(MEM_ALU_VAL), .MEM_DR(MEM_DR),
        .MEM_V(MEM_V), .MEM_REG_WRITE(MEM_REG_WRITE), .MEM_IS_LOAD(MEM_IS_LOAD),
        .MEM_IS_STORE(MEM_IS_STORE), .MEM_STORE_VAL(MEM_STORE_VAL),
        .MEM_FUNCT3(MEM_FUNCT3), .WB_V(WB_V), .WB_REG_WRITE(WB_REG_WRITE),
        .WB_DR(WB_DR), .WB_VAL(WB_VAL)
    );

endmodule