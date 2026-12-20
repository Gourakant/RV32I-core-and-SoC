// pe.v : INT8 processing element (output-stationary MAC)
module pe (
    input  wire               clk,
    input  wire               clr,
    input  wire signed [7:0]  a_i,
    input  wire signed [7:0]  b_i,
    output reg  signed [7:0]  a_o,
    output reg  signed [7:0]  b_o,
    output reg  signed [31:0] acc
);
    always @(posedge clk) begin
        if (clr) begin
            a_o <= 8'sd0;
            b_o <= 8'sd0;
            acc <= 32'sd0;
        end else begin
            a_o <= a_i;
            b_o <= b_i;
            acc <= acc + a_i * b_i;
        end
    end
endmodule