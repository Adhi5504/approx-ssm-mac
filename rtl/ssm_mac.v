// Static Segmented MAC (SSM-based approximate multiply-accumulate)
//
// Static Segment Method (Narayanamoorthy et al., IEEE TVLSI 2015):
//   For each N-bit operand, keep only an M-bit segment:
//     if the upper (N-M) bits are all zero -> take the LOW  M bits, shift = 0
//     else                                 -> take the HIGH M bits, shift = N-M
//   Multiply the two M-bit segments with a small M x M multiplier, then shift
//   the product back by (shiftA + shiftB). The result is then accumulated.
//
// N = operand width, M = segment width (M >= N/2), ACC = accumulator width.

module ssm_mac #(
    parameter N   = 8,
    parameter M   = 4,
    parameter ACC = 2*N + 4
)(
    input                 clk,
    input                 rst_n,   // async active-low reset
    input                 en,      // accumulate when high
    input                 clr,     // synchronous clear of accumulator
    input      [N-1:0]    a,
    input      [N-1:0]    b,
    output reg [ACC-1:0]  acc
);
    localparam S = N - M;           // segment shift amount

    // ---- segment selection (static, one 2:1 mux per operand) ----
    wire          a_hi = |a[N-1:M];
    wire          b_hi = |b[N-1:M];
    wire [M-1:0]  a_seg = a_hi ? a[N-1:S] : a[M-1:0];
    wire [M-1:0]  b_seg = b_hi ? b[N-1:S] : b[M-1:0];

    // ---- reduced M x M multiplier ----
    wire [2*M-1:0] p_seg = a_seg * b_seg;

    // ---- shift back: 0, S or 2S ----
    wire [1:0]     sh  = {1'b0, a_hi} + {1'b0, b_hi};
    reg  [2*N-1:0] prod;
    always @(*) begin
        case (sh)
            2'd0:    prod = {{(2*N-2*M){1'b0}}, p_seg};
            2'd1:    prod = {{(2*N-2*M){1'b0}}, p_seg} << S;
            default: prod = {{(2*N-2*M){1'b0}}, p_seg} << (2*S);
        endcase
    end

    // ---- accumulator ----
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)      acc <= {ACC{1'b0}};
        else if (clr)    acc <= {ACC{1'b0}};
        else if (en)     acc <= acc + {{(ACC-2*N){1'b0}}, prod};
    end
endmodule
