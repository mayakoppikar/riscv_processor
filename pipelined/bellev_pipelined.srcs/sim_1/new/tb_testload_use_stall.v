`timescale 1ns / 1ps

module tb_testload_use_stall;
    reg CLK;
    reg RST;
    wire [31:0] dbg_pc;

    integer stall_count;
    integer errors;
    reg saw_x5, saw_x6, saw_x7;

    bellev_pipelined dut (
        .CLK(CLK),
        .RST(RST),
        .dbg_pc(dbg_pc)
    );

    always #5 CLK = ~CLK;

    initial begin
        CLK = 1'b0;
        RST = 1'b1;
        stall_count = 0;
        errors = 0;
        saw_x5 = 1'b0;
        saw_x6 = 1'b0;
        saw_x7 = 1'b0;

        repeat (2) @(negedge CLK);
        RST = 1'b0;

        repeat (12) @(posedge CLK);
        @(negedge CLK);

        if (stall_count != 1) begin
            $display("FAIL: expected 1 stall, saw %0d", stall_count);
            errors = errors + 1;
        end

        if (!(saw_x5 && saw_x6 && saw_x7)) begin
            $display("FAIL: expected writebacks x5=41, x6=42, x7=9");
            $display("      Correct writebacks seen: x5=%b x6=%b x7=%b",
                     saw_x5, saw_x6, saw_x7);
            errors = errors + 1;
        end

        if (errors == 0)
            $display("PASS: one bubble, correct forwarding and writebacks");
        else
            $display("FAIL: %0d checks failed", errors);

        $finish;
    end

    // Check the writeback signals consumed by the register file at this edge.
    always @(posedge CLK) begin
        if (!RST && dut.WB_V && dut.WB_REG_WRITE) begin
            case (dut.WB_DR)
                5'd5: saw_x5 = (dut.WB_VAL === 32'd41);
                5'd6: saw_x6 = (dut.WB_VAL === 32'd42);
                5'd7: saw_x7 = (dut.WB_VAL === 32'd9);
            endcase
        end
    end

    initial begin
        wait (RST == 1'b0);
        forever begin
            @(posedge CLK);
            if (dut.load_use_stall === 1'b1) begin
                stall_count = stall_count + 1;

                if (dut.EX_V !== 1'b1 || dut.EX_PC !== 32'h0c ||
                    dut.DE_V !== 1'b1 || dut.DE_PC !== 32'h10) begin
                    $display("FAIL: stall was not on the expected lw/addi pair");
                    errors = errors + 1;
                end

                // Wait for the pipeline registers to update.
                #1;
                if (dut.fetch.PC !== 32'h14 ||
                    dut.DE_PC !== 32'h10 ||
                    dut.DE_IR !== 32'h00128313 ||
                    dut.DE_V !== 1'b1 ||
                    dut.EX_V !== 1'b0 ||
                    dut.MEM_V !== 1'b1 ||
                    dut.MEM_IS_LOAD !== 1'b1 ||
                    dut.load_use_stall !== 1'b0) begin
                    $display("FAIL: expected Fetch hold, EX bubble, and load in MEM");
                    errors = errors + 1;
                end
            end

            #1;
            if (dut.EX_V === 1'b1 && dut.EX_PC === 32'h10) begin
                if (dut.execute.sr1_forwarding_select !== 2'b10 ||
                    dut.execute.current_sr1 !== 32'd41) begin
                    $display("FAIL: dependent addi did not forward 41 from WB");
                    errors = errors + 1;
                end
            end
        end
    end
endmodule