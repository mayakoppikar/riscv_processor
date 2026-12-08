`timescale 1ns / 1ps

module first_test;
    reg CLK;
    reg RST;
    wire [31:0] dbg_pc;

    integer cycle;
    integer writes;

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
        repeat (2) @(negedge CLK);
        RST = 1'b0;
    end

    // simple_addition.mem starts with:
    // 93 00 70 00    addi x1, x0, 7
    // 33 81 10 00    add  x2, x1, x1
    // Follow them with NOP words (13 00 00 00).
    always @(posedge CLK) begin
        if (!RST) begin
            cycle = cycle + 1;

            // Sample the pipeline values before this edge advances them.
            case (cycle)
                2: begin
                    if (dut.DE_V !== 1'b1 || dbg_pc !== 32'h00000000 ||
                        dut.DE_IR !== 32'h00700093) begin
                        $display("FAIL: First fetch: valid=%b PC=%08h IR=%08h",
                               dut.DE_V, dbg_pc, dut.DE_IR);
                        $finish;
                    end
                end
                3: begin
                    if (dut.DE_V !== 1'b1 || dbg_pc !== 32'h00000004 ||
                        dut.DE_IR !== 32'h00108133) begin
                        $display("FAIL: Second fetch: valid=%b PC=%08h IR=%08h",
                               dut.DE_V, dbg_pc, dut.DE_IR);
                        $finish;
                    end
                end
                4: begin
                    if (dut.EX_V !== 1'b1 || dut.EX_PC !== 32'h00000004 ||
                        dut.execute.sr1_forwarding_select !== 2'b01 ||
                        dut.execute.sr2_forwarding_select !== 2'b01) begin
                        $display("FAIL: ADD in EX: valid=%b PC=%08h sr1_sel=%b sr2_sel=%b",
                               dut.EX_V, dut.EX_PC,
                               dut.execute.sr1_forwarding_select,
                               dut.execute.sr2_forwarding_select);
                        $finish;
                    end
                end
            endcase

            if (dut.WB_V && dut.WB_REG_WRITE && (dut.WB_DR != 5'd0)) begin
                case (writes)
                    0: begin
                        if (cycle != 5 || dut.WB_DR !== 5'd1 || dut.WB_VAL !== 32'd7) begin
                            $display("FAIL: First write: cycle=%0d rd=x%0d value=%08h",
                                   cycle, dut.WB_DR, dut.WB_VAL);
                            $finish;
                        end
                    end
                    1: begin
                        if (cycle != 6 || dut.WB_DR !== 5'd2 || dut.WB_VAL !== 32'd14) begin
                            $display("FAIL: Second write: cycle=%0d rd=x%0d value=%08h",
                                   cycle, dut.WB_DR, dut.WB_VAL);
                            $finish;
                        end
                    end
                endcase
                writes = writes + 1;

                if (writes == 2) begin
                    // Let the register file's nonblocking write commit.
                    #1;
                    if (dut.decode.rf_pipelined.REG[1] !== 32'd7 ||
                        dut.decode.rf_pipelined.REG[2] !== 32'd14) begin
                        $display("FAIL: Register file: x1=%08h x2=%08h",
                               dut.decode.rf_pipelined.REG[1],
                               dut.decode.rf_pipelined.REG[2]);
                        $finish;
                    end

                    $display("PASS: x1 = 7, x2 = 14 and both ADD operands forwarded from EX/MEM");
                    $finish;
                end
            end

            if (cycle >= 12) begin
                $display("FAIL: Timeout: saw %0d of the 2 expected register writes", writes);
                $finish;
            end
        end
    end
endmodule
