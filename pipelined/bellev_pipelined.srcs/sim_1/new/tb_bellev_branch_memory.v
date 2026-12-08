`timescale 1ns / 1ps

module tb_bellev_branch_memory;
    reg CLK;
    reg RST;
    wire [31:0] dbg_pc;

    integer cycle;
    integer writes;
    integer stores;
    reg saw_branch;

    bellev_pipelined dut(
        .CLK(CLK),
        .RST(RST),
        .dbg_pc(dbg_pc)
    );

    always #5 CLK = ~CLK;

    initial begin
        CLK = 1'b0;
        RST = 1'b1;
        cycle = 0;
        writes = 0;
        stores = 0;
        saw_branch = 1'b0;
        repeat (2) @(negedge CLK);
        RST = 1'b0;
    end

    task check_write;
        input [4:0] expected_rd;
        input [31:0] expected_val;
        begin
            if (dut.WB_DR !== expected_rd || dut.WB_VAL !== expected_val) begin
                $display("FAIL cycle %0d: expected WB x%0d=%08h, got x%0d=%08h",
                         cycle, expected_rd, expected_val, dut.WB_DR, dut.WB_VAL);
                $finish;
            end
        end
    endtask

    // 0x00  addi x1, x0, 5
    // 0x04  addi x2, x0, 8
    // 0x08  blt  x1, x2, target
    // 0x0C  addi x3, x0, 99        wrong path
    // 0x10  sw   x2, 64(x0)        wrong path
    // 0x14  add  x4, x1, x2        target
    // 0x18  sw   x4, 64(x0)
    // 0x1C  lw   x5, 64(x0)
    // 0x20  addi x6, x0, 1
    // 0x24  add  x7, x5, x6
    always @(posedge CLK) begin
        if (!RST) begin
            cycle = cycle + 1;

            if (dut.EX_V && (dut.EX_PC == 32'h08)) begin
                if (dut.take_branch !== 1'b1 || dut.branch_target !== 32'h14 ||
                    dut.execute.sr1_forwarding_select !== 2'b10 ||
                    dut.execute.sr2_forwarding_select !== 2'b01) begin
                    $display("FAIL cycle %0d: BLT take=%b target=%08h sr1_sel=%b sr2_sel=%b",
                             cycle, dut.take_branch, dut.branch_target,
                             dut.execute.sr1_forwarding_select,
                             dut.execute.sr2_forwarding_select);
                    $finish;
                end
                saw_branch = 1'b1;
            end

            if (dut.MEM_V && dut.MEM_IS_STORE) begin
                if (stores != 0 || dut.MEM_ALU_VAL !== 32'd64 ||
                    dut.MEM_STORE_VAL !== 32'd13 || dut.MEM_FUNCT3 !== 3'b010) begin
                    $display("FAIL cycle %0d: unexpected store #%0d addr=%08h data=%08h funct3=%b",
                             cycle, stores + 1, dut.MEM_ALU_VAL,
                             dut.MEM_STORE_VAL, dut.MEM_FUNCT3);
                    $finish;
                end
                stores = stores + 1;
            end

            if (dut.WB_V && dut.WB_REG_WRITE && (dut.WB_DR != 5'd0)) begin
                case (writes)
                    0: check_write(5'd1, 32'd5);
                    1: check_write(5'd2, 32'd8);
                    2: check_write(5'd4, 32'd13);
                    3: check_write(5'd5, 32'd13);
                    4: check_write(5'd6, 32'd1);
                    5: check_write(5'd7, 32'd14);
                endcase
                writes = writes + 1;

                if (writes == 6) begin
                    // Sample the register file after the write commits.
                    #1;
                    if (!saw_branch || stores != 1 ||
                        dut.decode.rf_pipelined.REG[3] !== 32'd0 ||
                        dut.decode.rf_pipelined.REG[5] !== 32'd13 ||
                        dut.decode.rf_pipelined.REG[7] !== 32'd14) begin
                        $display("FAIL final state: branch=%b stores=%0d x3=%08h x5=%08h x7=%08h",
                                 saw_branch, stores, dut.decode.rf_pipelined.REG[3],
                                 dut.decode.rf_pipelined.REG[5],
                                 dut.decode.rf_pipelined.REG[7]);
                        $finish;
                    end
                    $display("PASS: branch forwarding, wrong-path flush, and store/load round trip");
                    $finish;
                end
            end

            if (cycle >= 25) begin
                $display("FAIL timeout: branch=%b stores=%0d writes=%0d", saw_branch, stores, writes);
                $finish;
            end
        end
    end
endmodule
