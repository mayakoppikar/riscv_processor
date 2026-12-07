`timescale 1ns / 1ps

module fetch_stage(CLK, RST, take_branch, branch_target, DE_PC, DE_IR, DE_V);
    input CLK;
    input RST;
    input take_branch;
    input [31:0] branch_target;

    output reg [31:0] DE_PC;
    output reg [31:0] DE_IR;
    output reg DE_V;

    reg [31:0] PC;
    wire [31:0] inst_mem_out;

    memory inst_mem (.clk(CLK), .rst(RST), .cs(1'b1), .we(1'b0), .size_sel(2'b11), .mar_addr(PC), .din(32'd0), .dout(inst_mem_out));

    always @(posedge CLK) begin
        if (RST) begin
            PC <= 32'd0;
            DE_PC <= 32'd0;
            DE_IR <= 32'd0;
            DE_V  <= 1'b0;
        end else begin
            PC <= take_branch ? branch_target : (PC + 32'd4);
            DE_PC <= PC;
            DE_IR <= inst_mem_out;
            DE_V  <= ~take_branch;
        end
    end
endmodule