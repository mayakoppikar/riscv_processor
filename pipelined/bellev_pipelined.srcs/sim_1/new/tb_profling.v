`timescale 1ns / 1ps

module tb_profling;
    // Marker mode starts after x30 = 1 writes back and ends at a write to x31.
    // Fixed mode starts after reset and counts MEASURE_CYCLES cycles.
    parameter USE_MARKERS = 1;
    parameter MEASURE_CYCLES = 100;
    parameter MAX_MARKER_CYCLES = 1000;

    reg CLK;
    reg RST;
    wire [31:0] dbg_pc;

    reg measuring;
    integer run_cycles;
    integer cycles, retired, load_stalls, redirects;
    wire wb_write, start_marker, end_marker;

    bellev_pipelined dut (
        .CLK(CLK),
        .RST(RST),
        .dbg_pc(dbg_pc)
    );

    assign wb_write = dut.WB_V && dut.WB_REG_WRITE && (dut.WB_DR != 5'd0);
    assign start_marker = wb_write && (dut.WB_DR == 5'd30) && (dut.WB_VAL == 32'd1);
    assign end_marker = wb_write && (dut.WB_DR == 5'd31);

    always #5 CLK = ~CLK;

    initial begin
        CLK = 1'b0;
        RST = 1'b1;
        measuring = !USE_MARKERS;
        run_cycles = 0;
        cycles = 0;
        retired = 0;
        load_stalls = 0;
        redirects = 0;

        repeat (2) @(negedge CLK);
        RST = 1'b0;
    end

    always @(posedge CLK) begin
        if (!RST) begin
            run_cycles = run_cycles + 1;

            if (measuring) begin
                cycles = cycles + 1;
                if (dut.WB_V)
                    retired = retired + 1;
                if (dut.load_use_stall)
                    load_stalls = load_stalls + 1;
                if (dut.take_branch)
                    redirects = redirects + 1;
            end

            if (measuring && ((USE_MARKERS && end_marker) ||
                              (!USE_MARKERS && cycles >= MEASURE_CYCLES))) begin
                print_profile;
            end else if (USE_MARKERS && run_cycles >= MAX_MARKER_CYCLES) begin
                $display("PROFILE: marker timeout (start seen=%b). Partial results:", measuring);
                print_profile;
            end else if (USE_MARKERS && start_marker) begin
                measuring = 1'b1;
            end
        end
    end

    task print_profile;
        begin
            $display("PROFILE: cycles=%0d retired=%0d load_stalls=%0d redirects=%0d",
                     cycles, retired, load_stalls, redirects);
            if (cycles != 0)
                $display("PROFILE: IPC=%0.3f", $itor(retired) / $itor(cycles));
            if (retired != 0)
                $display("PROFILE: CPI=%0.3f", $itor(cycles) / $itor(retired));
            $finish;
        end
    endtask
endmodule
