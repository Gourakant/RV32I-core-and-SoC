// npu.v : 4x4 output-stationary INT8 systolic array + controller
// npu.run duration = K + W + 8 cycles (W = 16 INT32 out, 4 INT8 out); K = 1..1023
// Memory read ports are combinational (external memory must return data in the same cycle)
module npu (
    input  wire        clk,
    input  wire        rst,
    input  wire        cfg_we,
    input  wire [4:0]  cfg_idx,
    input  wire [31:0] cfg_data,
    input  wire        start,
    output wire        idle,
    output wire        done,
    output wire [31:0] cycles,
    output wire [31:0] a_addr,
    input  wire [31:0] a_rdata,
    output wire [31:0] b_addr,
    input  wire [31:0] b_rdata,
    output wire        c_we,
    output wire [31:0] c_addr,
    output wire [31:0] c_wdata
);
    localparam [2:0] S_IDLE = 3'd0, S_RUN = 3'd1, S_DRAIN = 3'd2,
                     S_WRITE = 3'd3, S_DONE = 3'd4;

    reg [31:0] cfg_a, cfg_b, cfg_c, cfg_k, cfg_ldb, cfg_ctrl;
    always @(posedge clk) begin
        if (rst) begin
            cfg_a <= 32'd0; cfg_b <= 32'd0; cfg_c <= 32'd0;
            cfg_k <= 32'd0; cfg_ldb <= 32'd0; cfg_ctrl <= 32'd0;
        end else if (cfg_we) begin
            case (cfg_idx)
                5'd0: cfg_a    <= cfg_data;
                5'd1: cfg_b    <= cfg_data;
                5'd2: cfg_c    <= cfg_data;
                5'd3: cfg_k    <= cfg_data;
                5'd4: cfg_ldb  <= cfg_data;
                5'd5: cfg_ctrl <= cfg_data;
                default: ;
            endcase
        end
    end
    wire [4:0] shamt = cfg_ctrl[4:0];
    wire       relu  = cfg_ctrl[5];
    wire       out8  = cfg_ctrl[6];

    reg [2:0]  state;
    reg [11:0] cnt;
    reg [31:0] a_ptr, b_ptr, cyc;
    wire go  = start && (state == S_IDLE);
    wire clr = rst | go;
    wire [11:0] k_m1   = cfg_k[11:0] - 12'd1;
    wire [11:0] last_w = out8 ? 12'd3 : 12'd15;

    assign idle   = (state == S_IDLE);
    assign done   = (state == S_DONE);
    assign cycles = cyc + 32'd2;
    assign a_addr = a_ptr;
    assign b_addr = b_ptr;

    always @(posedge clk) begin
        if (rst) begin
            state <= S_IDLE; cnt <= 12'd0;
            a_ptr <= 32'd0; b_ptr <= 32'd0; cyc <= 32'd0;
        end else begin
            case (state)
                S_IDLE: if (start) begin
                    a_ptr <= cfg_a; b_ptr <= cfg_b; cnt <= 12'd0; cyc <= 32'd0;
                    state <= (cfg_k[11:0] == 12'd0) ? S_DRAIN : S_RUN;
                end
                S_RUN: begin
                    a_ptr <= a_ptr + 32'd4;
                    b_ptr <= b_ptr + cfg_ldb;
                    cyc   <= cyc + 32'd1;
                    if (cnt == k_m1) begin cnt <= 12'd0; state <= S_DRAIN; end
                    else cnt <= cnt + 12'd1;
                end
                S_DRAIN: begin
                    cyc <= cyc + 32'd1;
                    if (cnt == 12'd5) begin cnt <= 12'd0; state <= S_WRITE; end
                    else cnt <= cnt + 12'd1;
                end
                S_WRITE: begin
                    cyc <= cyc + 32'd1;
                    if (cnt == last_w) begin cnt <= 12'd0; state <= S_DONE; end
                    else cnt <= cnt + 12'd1;
                end
                default: state <= S_IDLE;
            endcase
        end
    end

    wire        fetch = (state == S_RUN);
    wire [31:0] a_w   = fetch ? a_rdata : 32'd0;
    wire [31:0] b_w   = fetch ? b_rdata : 32'd0;

    reg [7:0] a1_d1, a2_d1, a2_d2, a3_d1, a3_d2, a3_d3;
    reg [7:0] b1_d1, b2_d1, b2_d2, b3_d1, b3_d2, b3_d3;
    always @(posedge clk) begin
        if (clr) begin
            a1_d1 <= 8'd0; a2_d1 <= 8'd0; a2_d2 <= 8'd0;
            a3_d1 <= 8'd0; a3_d2 <= 8'd0; a3_d3 <= 8'd0;
            b1_d1 <= 8'd0; b2_d1 <= 8'd0; b2_d2 <= 8'd0;
            b3_d1 <= 8'd0; b3_d2 <= 8'd0; b3_d3 <= 8'd0;
        end else begin
            a1_d1 <= a_w[15:8];
            a2_d1 <= a_w[23:16]; a2_d2 <= a2_d1;
            a3_d1 <= a_w[31:24]; a3_d2 <= a3_d1; a3_d3 <= a3_d2;
            b1_d1 <= b_w[15:8];
            b2_d1 <= b_w[23:16]; b2_d2 <= b2_d1;
            b3_d1 <= b_w[31:24]; b3_d2 <= b3_d1; b3_d3 <= b3_d2;
        end
    end
    wire [31:0] a_row = {a3_d3, a2_d2, a1_d1, a_w[7:0]};
    wire [31:0] b_col = {b3_d3, b2_d2, b1_d1, b_w[7:0]};

    wire [127:0] a_out, b_out;
    wire [511:0] acc_bus;
    genvar gi, gj;
    generate
        for (gi = 0; gi < 4; gi = gi + 1) begin : ROW
            for (gj = 0; gj < 4; gj = gj + 1) begin : COL
                wire [7:0] a_src, b_src;
                if (gj == 0) begin : AL
                    assign a_src = a_row[8*gi +: 8];
                end else begin : AR
                    assign a_src = a_out[8*(4*gi+gj-1) +: 8];
                end
                if (gi == 0) begin : BT
                    assign b_src = b_col[8*gj +: 8];
                end else begin : BB
                    assign b_src = b_out[8*(4*(gi-1)+gj) +: 8];
                end
                pe u_pe (
                    .clk(clk), .clr(clr),
                    .a_i(a_src), .b_i(b_src),
                    .a_o(a_out[8*(4*gi+gj) +: 8]),
                    .b_o(b_out[8*(4*gi+gj) +: 8]),
                    .acc(acc_bus[32*(4*gi+gj) +: 32])
                );
            end
        end
    endgenerate

    function [7:0] pp8;
        input [31:0] x;
        input [4:0]  sh;
        input        rl;
        reg signed [31:0] xs, v;
        begin
            xs = x;
            v  = xs >>> sh;
            if (v > 127)       v = 127;
            else if (v < -128) v = -128;
            if (rl && (v < 0)) v = 0;
            pp8 = v[7:0];
        end
    endfunction

wire [1:0] jj = cnt[1:0];

// 9-bit bit offsets into the 512-bit accumulator bus
wire [8:0] base0 = {2'b00, jj, 5'b00000};
wire [8:0] base1 = base0 + 9'd128;
wire [8:0] base2 = base0 + 9'd256;
wire [8:0] base3 = base0 + 9'd384;

// Select four 32-bit accumulator values
wire [31:0] c0 = acc_bus[base0 +: 32];
wire [31:0] c1 = acc_bus[base1 +: 32];
wire [31:0] c2 = acc_bus[base2 +: 32];
wire [31:0] c3 = acc_bus[base3 +: 32];

    wire [31:0] w8  = {pp8(c3, shamt, relu), pp8(c2, shamt, relu),
                       pp8(c1, shamt, relu), pp8(c0, shamt, relu)};
    wire [31:0] w32 = acc_bus[32*cnt[3:0] +: 32];

    assign c_we    = (state == S_WRITE);
    assign c_addr  = cfg_c + {18'd0, cnt, 2'b00};
    assign c_wdata = out8 ? w8 : w32;
endmodule
