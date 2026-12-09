module reg_file(clk, rst, ld_reg, sr1, sr2, bus_in, dr, sr1_out, sr2_out);
    input clk, rst, ld_reg;
    input [4:0] sr1, sr2, dr;
    input [31:0] bus_in;
    output [31:0] sr1_out, sr2_out;

    reg [31:0] REG [31:1];
    reg [31:1] REG_valid;

    assign sr1_out = (sr1 == 5'd0) ? 32'd0 : (REG_valid[sr1] ? REG[sr1] : 32'd0);
    assign sr2_out = (sr2 == 5'd0) ? 32'd0 : (REG_valid[sr2] ? REG[sr2] : 32'd0);

    always @(posedge clk) begin
        if (rst) begin
            REG_valid <= 31'd0;
        end else if (ld_reg && (dr != 5'd0)) begin
            REG[dr] <= bus_in;
            REG_valid[dr] <= 1'b1;
        end
    end
endmodule