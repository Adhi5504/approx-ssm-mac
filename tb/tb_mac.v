`timescale 1ns/1ps
// Testbench: runs SSM MAC and exact MAC side by side.
// Part 1: a few directed products (printed).
// Part 2: 10000 random single products -> error metrics (ER, MED, MRED).
// Part 3: 16-term accumulation -> final accumulator error.
module tb_mac;
    parameter N = 8, M = 4, ACC = 2*N + 4;

    reg clk = 0, rst_n = 0, en = 0, clr = 0;
    reg  [N-1:0]   a = 0, b = 0;
    wire [ACC-1:0] acc_ssm, acc_ex;

    ssm_mac   #(.N(N), .M(M), .ACC(ACC)) dut (.clk(clk), .rst_n(rst_n), .en(en), .clr(clr), .a(a), .b(b), .acc(acc_ssm));
    exact_mac #(.N(N),        .ACC(ACC)) u_ref (.clk(clk), .rst_n(rst_n), .en(en), .clr(clr), .a(a), .b(b), .acc(acc_ex));

    always #5 clk = ~clk;   // 100 MHz

    integer i, errs;
    real    ed, sum_ed, sum_red, maxred;

    // one MAC step: clear, load one product, read it back
    task one_product(input [N-1:0] x, input [N-1:0] y);
    begin
        @(negedge clk) clr = 1; en = 0;
        @(negedge clk) clr = 0; en = 1; a = x; b = y;
        @(negedge clk) en = 0;
    end
    endtask

    initial begin
        $dumpfile("mac.vcd"); $dumpvars(0, tb_mac);   // remove for xrun if you use SHM
        #12 rst_n = 1;

        // ---------- Part 1: directed ----------
        $display("\n   a    b |  exact   ssm");
        one_product(8'd13,  8'd11);  $display("%4d %4d | %6d %6d", 13, 11, acc_ex, acc_ssm);
        one_product(8'd100, 8'd7);   $display("%4d %4d | %6d %6d", 100, 7, acc_ex, acc_ssm);
        one_product(8'd200, 8'd150); $display("%4d %4d | %6d %6d", 200, 150, acc_ex, acc_ssm);
        one_product(8'd255, 8'd255); $display("%4d %4d | %6d %6d", 255, 255, acc_ex, acc_ssm);

        // ---------- Part 2: random error statistics ----------
        errs = 0; sum_ed = 0; sum_red = 0; maxred = 0;
        for (i = 0; i < 10000; i = i + 1) begin
            one_product($random, $random);
            ed = (acc_ex > acc_ssm) ? (acc_ex - acc_ssm) : (acc_ssm - acc_ex);
            if (ed != 0) errs = errs + 1;
            sum_ed = sum_ed + ed;
            if (acc_ex != 0) begin
                sum_red = sum_red + ed / acc_ex;
                if (ed / acc_ex > maxred) maxred = ed / acc_ex;
            end
        end
        $display("\nRandom test, 10000 vectors (N=%0d, M=%0d)", N, M);
        $display("  Error rate (ER)              = %0.2f %%", 100.0 * errs / 10000);
        $display("  Mean error distance (MED)    = %0.2f", sum_ed / 10000);
        $display("  Mean rel. error dist (MRED)  = %0.3f %%", 100.0 * sum_red / 10000);
        $display("  Max relative error           = %0.2f %%", 100.0 * maxred);

        // ---------- Part 3: 16-term accumulation ----------
        @(negedge clk) clr = 1;
        @(negedge clk) clr = 0; en = 1;
        for (i = 0; i < 16; i = i + 1) begin
            a = $random; b = $random;
            @(negedge clk);
        end
        en = 0;
        $display("\n16-term dot product: exact = %0d, ssm = %0d, rel err = %0.3f %%\n",
                 acc_ex, acc_ssm,
                 100.0 * ((acc_ex > acc_ssm) ? (acc_ex - acc_ssm) : (acc_ssm - acc_ex)) / acc_ex);
        $finish;
    end
endmodule
