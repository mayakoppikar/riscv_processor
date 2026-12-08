`timescale 1ns / 1ps

module decode_stage(
    CLK, RST, take_branch, DE_PC, DE_IR, DE_V,
    EX_IMM, EX_PC, EX_SR1_VAL, EX_SR1_NUM, EX_SR2_VAL, EX_SR2_NUM,
    EX_DR, EX_ALUOP, EX_FUNCT3, EX_OPCODE, EX_BIT30, EX_V,EX_REG_WRITE,
    WB_DR, WB_V, WB_VAL, WB_REG_WRITE, load_use_stall
);
    input CLK, RST, take_branch;

    // Fetch inputs
    input [31:0] DE_PC, DE_IR;
    input DE_V;

    // Writeback inputs
    input [31:0] WB_VAL;
    input [4:0] WB_DR;
    input WB_V, WB_REG_WRITE;

    // ID/EX register outputs
    output reg [31:0] EX_IMM, EX_PC;
    output reg [31:0] EX_SR1_VAL, EX_SR2_VAL;
    output reg [4:0] EX_SR1_NUM, EX_SR2_NUM, EX_DR;
    output reg [1:0] EX_ALUOP;
    output reg [2:0] EX_FUNCT3;
    output reg [6:0] EX_OPCODE;
    output reg EX_BIT30, EX_V;
    output reg EX_REG_WRITE;
    output load_use_stall; //load followed by use to stall 
    
        //aluop for alu
    localparam [1:0] ADDERS   = 2'b00,
                     SHIFTERS = 2'b01,
                     LOGICS   = 2'b10,
                     PASSTHRU = 2'b11;

    localparam [6:0] OP_REG = 7'b0110011,
                     OP_IMM = 7'b0010011,
                     LUI    = 7'b0110111;
    
    wire [4:0] sr1_num, sr2_num, dr;
    wire [2:0] funct3;
    wire [6:0] opcode;
    wire [31:0] sext_out, sr1_val, sr2_val;
    wire wb_write;
    reg [1:0] alu_op;

    assign sr1_num = DE_IR[19:15];
    assign sr2_num = DE_IR[24:20];
    assign dr = DE_IR[11:7];
    assign funct3 = DE_IR[14:12];
    assign opcode = DE_IR[6:0];
    
    wire reg_write = (opcode == OP_REG)     ||
                     (opcode == OP_IMM)     ||
                     (opcode == LUI)        ||
                     (opcode == 7'b0010111) ||  // AUIPC
                     (opcode == 7'b0000011) ||  // Load
                     (opcode == 7'b1101111) ||  // JAL
                     (opcode == 7'b1100111);    // JALR

    assign wb_write = WB_V && WB_REG_WRITE && (WB_DR != 5'd0);
    
    wire uses_sr1, uses_sr2;

    assign uses_sr2 = (opcode == OP_REG)     ||  // register-register ALU
                      (opcode == 7'b0100011) ||  // store data
                      (opcode == 7'b1100011);    // conditional branch
    
    assign uses_sr1 = uses_sr2               ||  // those also read rs1
                      (opcode == OP_IMM)     ||  // immediate ALU
                      (opcode == 7'b0000011) ||  // load base address
                      (opcode == 7'b1100111);    // JALR target base
                  
    assign load_use_stall = EX_V && (EX_OPCODE == 7'b0000011) &&
                        DE_V && (EX_DR != 5'd0) &&
                        ((uses_sr1 && (sr1_num == EX_DR)) ||
                         (uses_sr2 && (sr2_num == EX_DR)));
    always @(*) begin
        case (opcode)
            OP_REG, OP_IMM: begin
                case (funct3)
                    3'b001, 3'b101:          alu_op = SHIFTERS;
                    3'b100, 3'b110, 3'b111:  alu_op = LOGICS;
                    default:                 alu_op = ADDERS;
                endcase
            end
            LUI:     alu_op = PASSTHRU;
            // Branch targets and memory addresses use addition.
            default: alu_op = ADDERS;
        endcase
    end

    sign_ext sign_ext_pipelined(
        .ir(DE_IR),
        .from_bus(1'b0),
        .isSigned(DE_IR[14]),
        .data_size(funct3[1:0]),
        .sext_out(sext_out)
    );

    reg_file rf_pipelined(
        .clk(CLK),
        .rst(RST),
        .ld_reg(wb_write),
        .sr1(sr1_num),
        .sr2(sr2_num),
        .bus_in(WB_VAL),
        .dr(WB_DR),
        .sr1_out(sr1_val),
        .sr2_out(sr2_val)
    );

    always @(posedge CLK) begin
        if (RST) begin
            EX_PC <= 32'd0;
            EX_V  <= 1'b0;
            EX_REG_WRITE <= 1'b0;
        end 
        else begin
            EX_PC      <= DE_PC;
            EX_V       <= DE_V && !take_branch && !load_use_stall;
            EX_SR1_NUM <= sr1_num;
            EX_SR2_NUM <= sr2_num;
            EX_IMM     <= sext_out;
            EX_DR      <= dr;
            EX_ALUOP   <= alu_op;
            EX_FUNCT3  <= funct3;
            EX_OPCODE  <= opcode;
            EX_BIT30   <= DE_IR[30];
            EX_SR1_VAL <= (wb_write && (sr1_num == WB_DR)) ? WB_VAL : sr1_val;
            EX_SR2_VAL <= (wb_write && (sr2_num == WB_DR)) ? WB_VAL : sr2_val;
            EX_REG_WRITE <= reg_write;
        end
    end
endmodule
