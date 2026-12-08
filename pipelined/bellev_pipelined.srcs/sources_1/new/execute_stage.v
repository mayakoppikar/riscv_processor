`timescale 1ns / 1ps

module execute_stage(CLK, RST, take_branch, branch_target,
EX_IMM, EX_PC, EX_SR1_VAL, EX_SR2_VAL, EX_SR1_NUM, EX_SR2_NUM,
EX_DR, EX_ALUOP, EX_FUNCT3, EX_OPCODE, EX_BIT30, EX_V, EX_REG_WRITE,
WB_V, WB_VAL, WB_REG_WRITE, WB_DR, MEM_V, MEM_DR, MEM_REG_WRITE, MEM_ALU_VAL, MEM_IS_LOAD, MEM_IS_STORE, MEM_STORE_VAL, MEM_FUNCT3
);
    input CLK;
    input RST;

    //inputs from ID/EX
    input [31:0] EX_IMM, EX_PC;
    input [31:0] EX_SR1_VAL, EX_SR2_VAL;
    input [4:0] EX_SR1_NUM, EX_SR2_NUM, EX_DR;
    input [1:0] EX_ALUOP;
    input [2:0] EX_FUNCT3;
    input [6:0] EX_OPCODE;
    input EX_BIT30, EX_V, EX_REG_WRITE;

    //inputs from wb
    input [31:0] WB_VAL;
    input [4:0] WB_DR;
    input WB_V, WB_REG_WRITE;

    //outputs from EX/MEM
    output reg [31:0] MEM_ALU_VAL;
    output reg [4:0] MEM_DR;
    output reg MEM_V, MEM_REG_WRITE;
    output reg MEM_IS_LOAD;
    output reg MEM_IS_STORE;
    output reg [31:0] MEM_STORE_VAL;
    output reg [2:0] MEM_FUNCT3;

    output take_branch;
    output [31:0] branch_target;

    //internals
    wire condition_met;
    assign take_branch = EX_V & ((condition_met & (EX_OPCODE == 7'b1100011)) || ((EX_OPCODE == 7'b1101111) || (EX_OPCODE == 7'b1100111)));
    wire [1:0] sr1_forwarding_select, sr2_forwarding_select;
    wire [31:0] current_sr1, current_sr2, alu_in_a, alu_in_b;

    wire alu_a_use_pc = (EX_OPCODE == 7'b1100011) ||  // conditional branch
                      (EX_OPCODE == 7'b0010111) ||  // AUIPC
                      (EX_OPCODE == 7'b1101111);    // JAL

    wire alu_b_use_imm = (EX_OPCODE == 7'b0010011) ||  // immediate arithmetic
                       (EX_OPCODE == 7'b0000011) ||  // load
                       (EX_OPCODE == 7'b0100011) ||  // store
                       (EX_OPCODE == 7'b1100011) ||  // conditional branch
                       (EX_OPCODE == 7'b0110111) ||  // LUI
                       (EX_OPCODE == 7'b0010111) ||  // AUIPC
                       (EX_OPCODE == 7'b1101111) ||  // JAL
                       (EX_OPCODE == 7'b1100111);    // JALR

    /*
    sr1_forwarding_select and sr2_forwarding_select:
        2'b00: use EX_SR1_VAL or EX_SR2_VAL
        2'b01: use the ready ALU result in MEM_ALU_VAL
        2'b10: use forwarding from mem/wb PR or WB_VAL

    */
    // MEM has priority. If it matches a load, Decode must stall the consumer.
    // The load's address and any older WB value are both ineligible.
    assign sr1_forwarding_select = (MEM_V && MEM_REG_WRITE && (MEM_DR == EX_SR1_NUM) && (MEM_DR != 5'd0))
        ? (MEM_IS_LOAD ? 2'b00 : 2'b01)
        : (WB_V && WB_REG_WRITE && (WB_DR == EX_SR1_NUM) && (WB_DR != 5'd0)) ? 2'b10 : 2'b00;
    assign sr2_forwarding_select = (MEM_V && MEM_REG_WRITE && (MEM_DR == EX_SR2_NUM) && (MEM_DR != 5'd0))
        ? (MEM_IS_LOAD ? 2'b00 : 2'b01)
        : (WB_V && WB_REG_WRITE && (WB_DR == EX_SR2_NUM) && (WB_DR != 5'd0)) ? 2'b10 : 2'b00;
    assign current_sr1 = (sr1_forwarding_select == 2'b10) ? WB_VAL : ((sr1_forwarding_select == 2'b01) ? MEM_ALU_VAL : EX_SR1_VAL);
    assign current_sr2 = (sr2_forwarding_select == 2'b10) ? WB_VAL : ((sr2_forwarding_select == 2'b01) ? MEM_ALU_VAL : EX_SR2_VAL);
    assign alu_in_a = alu_a_use_pc ? EX_PC : current_sr1;
    assign alu_in_b = alu_b_use_imm ? EX_IMM : current_sr2;

    wire [31:0] alu_out;
    assign branch_target = (EX_OPCODE == 7'b1100111)? {alu_out[31:1], 1'b0} : alu_out; //clear bit 0 for jalr
    
    alu alu_pipelined(
    .in_a(alu_in_a),
    .in_b(alu_in_b),
    .opcode(EX_OPCODE),
    .funct3(EX_FUNCT3),
    .bit30(EX_BIT30),
    .alu_op(EX_ALUOP),
    .alu_out(alu_out));

    comparator comparator_pipelined(
    .in_a(current_sr1),
    .in_b(current_sr2),
    .funct3(EX_FUNCT3),
    .condition_met(condition_met)
    );

    always @(posedge CLK) begin
        if (RST) begin
            MEM_V <= 1'b0;
            MEM_IS_STORE <= 1'b0;
            MEM_IS_LOAD <= 1'b0;
        end else begin
            MEM_V <= EX_V;
            MEM_DR <= EX_DR;
            MEM_REG_WRITE <= EX_REG_WRITE;
            MEM_IS_LOAD <= (EX_OPCODE == 7'b0000011);
            
            MEM_ALU_VAL <= ((EX_OPCODE == 7'b1101111) ||  // JAL
                (EX_OPCODE == 7'b1100111))    // JALR
               ? (EX_PC + 32'd4)
               : alu_out;            
               
            MEM_IS_STORE <= (EX_OPCODE == 7'b0100011);
            MEM_STORE_VAL <= current_sr2;
            MEM_FUNCT3 <= EX_FUNCT3;
        end
    end
endmodule