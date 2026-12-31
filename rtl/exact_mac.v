// Exact (conventional) MAC - baseline for comparing area / power / delay / error
module exact_mac #(
    parameter N   = 8,
    parameter ACC = 2*N + 4
)(
    input                 clk,
    input                 rst_n,
    input                 en,
    input                 clr,
    input      [N-1:0]    a,
    input      [N-1:0]    b,
    output reg [ACC-1:0]  acc
);
    wire [2*N-1:0] prod = a * b;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)      acc <= {ACC{1'b0}};
        else if (clr)    acc <= {ACC{1'b0}};
        else if (en)     acc <= acc + {{(ACC-2*N){1'b0}}, prod};
    end
endmodule
