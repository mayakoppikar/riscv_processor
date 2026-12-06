`timescale 1ns / 1ps

module decode_stage(CLK, RST, take_branch, DE_PC, DE_IR, DE_V, EX_IMM, EX_PC, EX_SR1_VAL, EX_SR1_NUM, EX_SR2_VAL, EX_SR2_NUM, EX_DR, EX_ALUOP, EX_COMP_TYPE, EX_V, WB_DR, WB_V, WB_VAL, WB_REG_WRITE);
    input CLK;
    input RST;
    input take_branch;

    //inputs from fetch
    input [31:0] DE_PC;
    input [31:0] DE_IR;
    input DE_V;
    
    //inputs from WB (for the reg file)
    input [31:0] WB_VAL;
    input [4:0] WB_DR;
    input WB_V;
    input WB_REG_WRITE;
    
    //outputs to execute
    output reg [31:0] EX_IMM, EX_PC;
    output reg [31:0] EX_SR1_VAL, EX_SR2_VAL;
    output reg [4:0] EX_SR1_NUM, EX_SR2_NUM, EX_DR;
    output reg [1:0] EX_ALUOP;
    output reg [2:0] EX_COMP_TYPE;
    output reg EX_V;
    
    wire wb_write;
    assign wb_write = WB_V && WB_REG_WRITE && (WB_DR != 5'd0);
    assign dr = DE_IR[11:7];
    
    //internals
    wire [4:0] sr1_num, sr2_num, dr;
    assign sr1_num = DE_IR[19:15];
    assign sr2_num = DE_IR[24:20];
    wire [2:0] funct3 = DE_IR[14:12];
    wire [31:0] sext_out, sr1_val, sr2_val;

    sign_ext sign_ext_pipelined(.ir(DE_IR), .from_bus(1'b0), .isSigned(DE_IR[14]), .data_size(funct3[1:0]), .sext_out(sext_out));
    reg_file rf_pipelined(.clk(CLK), .rst(RST), .ld_reg(wb_write), .sr1(sr1_num), .sr2(sr2_num), .bus_in(WB_VAL), .dr(WB_DR), .sr1_out(sr1_val), .sr2_out(sr2_val));

    always @(posedge CLK) begin
        if (RST) begin
            EX_PC <= 32'd0;
            EX_V <= 1'b0;
        end else begin
            EX_PC <= DE_PC;
            EX_V <= DE_V && ~take_branch;
            EX_SR1_NUM <= sr1_num;
            EX_SR2_NUM <= sr2_num;
            EX_IMM <= sext_out;
            EX_DR <= dr;
            EX_SR1_VAL <= (wb_write && (sr1_num == WB_DR)) ? WB_VAL : sr1_val;
            EX_SR2_VAL <= (wb_write && (sr2_num == WB_DR)) ? WB_VAL : sr2_val;
        end
    end
endmodule