// Gate-level vs RTL equivalence by simulation: same inputs, accumulators must match every cycle.
`timescale 1ns/1ps
module tb_eq;
  parameter MM = 4;
  reg clk = 0, rst_n = 0, en = 0, clr = 0;
  reg [7:0] a = 0, b = 0;
  wire [19:0] acc_rtl, acc_gl;
`ifdef EXACT
  exact_mac            rtl (.clk(clk), .rst_n(rst_n), .en(en), .clr(clr), .a(a), .b(b), .acc(acc_rtl));
  exact_mac_gl         gl  (.clk(clk), .rst_n(rst_n), .en(en), .clr(clr), .a(a), .b(b), .acc(acc_gl));
`else
  ssm_mac #(.M(MM))    rtl (.clk(clk), .rst_n(rst_n), .en(en), .clr(clr), .a(a), .b(b), .acc(acc_rtl));
  ssm_mac_gl           gl  (.clk(clk), .rst_n(rst_n), .en(en), .clr(clr), .a(a), .b(b), .acc(acc_gl));
`endif
  always #5 clk = ~clk;
  integer i, bad = 0;
  initial begin
    #12 rst_n = 1;
    for (i = 0; i < 20000; i = i + 1) begin
      @(negedge clk);
      a = $random; b = $random; en = $random; clr = ($random % 16) == 0;
      @(posedge clk); #1;
      if (acc_rtl !== acc_gl) begin
        bad = bad + 1;
        if (bad < 5) $display("MISMATCH i=%0d rtl=%0d gl=%0d", i, acc_rtl, acc_gl);
      end
    end
    $display("cycles=20000 mismatches=%0d", bad);
    $finish;
  end
endmodule
