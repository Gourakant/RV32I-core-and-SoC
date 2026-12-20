`timescale 1ns/1ps
// tb_npu.v : unit testbench for the NPU (tests N1-N8)
module tb_npu;
    reg clk = 1'b0;
    reg rst = 1'b1;
    always #5 clk = ~clk;

    reg         cfg_we   = 1'b0;
    reg  [4:0]  cfg_idx  = 5'd0;
    reg  [31:0] cfg_data = 32'd0;
    reg         start    = 1'b0;
    wire        idle, done, c_we;
    wire [31:0] cycles, a_addr, b_addr, c_addr, c_wdata, a_rdata, b_rdata;

    npu dut (.clk(clk), .rst(rst), .cfg_we(cfg_we), .cfg_idx(cfg_idx), .cfg_data(cfg_data),
             .start(start), .idle(idle), .done(done), .cycles(cycles),
             .a_addr(a_addr), .a_rdata(a_rdata), .b_addr(b_addr), .b_rdata(b_rdata),
             .c_we(c_we), .c_addr(c_addr), .c_wdata(c_wdata));

    // behavioural memories (combinational read, like the SoC)
    reg [31:0] mem0 [0:8191];
    reg [31:0] mem1 [0:8191];
    assign a_rdata = mem0[a_addr[14:2]];
    assign b_rdata = mem1[b_addr[14:2]];
    always @(posedge clk) if (c_we) mem0[c_addr[14:2]] <= c_wdata;

    localparam [31:0] A_BASE = 32'h0000, B_BASE = 32'h0000, C_BASE = 32'h2000;

    reg signed [7:0] Ae [0:4095];   // A[i][k] at i*1024+k
    reg signed [7:0] Be [0:4095];   // B[k][j] at k*4+j

    integer errors, checks, ii, t;
    integer cur_ldb;
    reg [31:0] cur_ctrl;

    task cfg;
        input [4:0]  idx;
        input [31:0] data;
        begin
            @(negedge clk); cfg_we = 1'b1; cfg_idx = idx; cfg_data = data;
            @(negedge clk); cfg_we = 1'b0;
        end
    endtask

    task chk32;
        input [8*20-1:0] name;
        input integer    idx;
        input [31:0]     got, expv;
        begin
            checks = checks + 1;
            if (got !== expv) begin
                errors = errors + 1;
                if (errors < 20) $display("FAIL %0s [%0d]: got %h exp %h", name, idx, got, expv);
            end
        end
    endtask

    // mode: 0 random, 1 A=B=-128, 2 A=127 B=-128, 3 A=B=127, 4 A=identity (k<4)
    task gen;
        input integer K;
        input integer mode;
        integer i, j, k;
        begin
            for (k = 0; k < K; k = k + 1) begin
                for (i = 0; i < 4; i = i + 1) begin
                    case (mode)
                        1:       Ae[i*1024+k] = -8'sd128;
                        2:       Ae[i*1024+k] = 8'sd127;
                        3:       Ae[i*1024+k] = 8'sd127;
                        4:       Ae[i*1024+k] = (i == k) ? 8'sd1 : 8'sd0;
                        default: Ae[i*1024+k] = $random;
                    endcase
                end
                for (j = 0; j < 4; j = j + 1) begin
                    case (mode)
                        1:       Be[k*4+j] = -8'sd128;
                        2:       Be[k*4+j] = -8'sd128;
                        3:       Be[k*4+j] = 8'sd127;
                        default: Be[k*4+j] = $random;
                    endcase
                end
            end
        end
    endtask

    // full_cfg=1: program all CFG regs; full_cfg=0: change only K (N7)
    task run_tile;
        input integer    K;
        input integer    ldb;
        input [31:0]     ctrl;
        input [8*20-1:0] name;
        input            full_cfg;
        integer i, j, k, w, n, acc, v, W;
        reg [31:0] got, expw;
        reg [7:0]  gb, eb;
        reg [31:0] use_ctrl;
        integer    use_ldb;
        begin
            if (full_cfg) begin use_ctrl = ctrl; use_ldb = ldb; end
            else          begin use_ctrl = cur_ctrl; use_ldb = cur_ldb; end

            for (k = 0; k < K; k = k + 1) begin
                mem0[(A_BASE>>2)+k] = {Ae[3*1024+k], Ae[2*1024+k], Ae[1*1024+k], Ae[0*1024+k]};
                mem1[(B_BASE>>2)+k*(use_ldb>>2)] = {Be[k*4+3], Be[k*4+2], Be[k*4+1], Be[k*4+0]};
            end
            for (w = 0; w < 16; w = w + 1) mem0[(C_BASE>>2)+w] = 32'hDEADBEEF;

            if (full_cfg) begin
                cfg(5'd0, A_BASE); cfg(5'd1, B_BASE); cfg(5'd2, C_BASE);
                cfg(5'd4, ldb);    cfg(5'd5, ctrl);
                cur_ldb = ldb; cur_ctrl = ctrl;
            end
            cfg(5'd3, K);

            @(negedge clk); start = 1'b1;          // s0 cycle
            @(negedge clk); start = 1'b0;          // now in cycle 2
            n = 2;
            while (!done && n < 6000) begin @(negedge clk); n = n + 1; end

            W = use_ctrl[6] ? 4 : 16;
            checks = checks + 1;
            if (n !== (K + W + 8) || cycles !== n) begin
                errors = errors + 1;
                $display("FAIL %0s: cycles measured=%0d reg=%0d expected=%0d", name, n, cycles, K+W+8);
            end

            for (i = 0; i < 4; i = i + 1)
                for (j = 0; j < 4; j = j + 1) begin
                    acc = 0;
                    for (k = 0; k < K; k = k + 1) acc = acc + Ae[i*1024+k] * Be[k*4+j];
                    if (!use_ctrl[6]) begin
                        got  = mem0[(C_BASE>>2) + 4*i + j];
                        expw = acc;
                        chk32(name, 4*i+j, got, expw);
                    end else begin
                        v = acc >>> use_ctrl[4:0];
                        if (v > 127)  v = 127;
                        if (v < -128) v = -128;
                        if (use_ctrl[5] && v < 0) v = 0;
                        eb  = v[7:0];
                        got = mem0[(C_BASE>>2) + j];
                        gb  = got[8*i +: 8];
                        chk32(name, 4*i+j, {24'd0, gb}, {24'd0, eb});
                    end
                end
            @(negedge clk);
        end
    endtask

    integer si, rl, sh, Kr, ldbr;
    reg [31:0] ctrlr;

    initial begin
        errors = 0; checks = 0;
        for (ii = 0; ii < 8192; ii = ii + 1) begin mem0[ii] = $random; mem1[ii] = $random; end
        repeat (4) @(negedge clk); rst = 1'b0; repeat (2) @(negedge clk);

        // N1: A = identity, so C must equal B
        gen(4, 4); run_tile(4, 4, 32'h0, "N1 identity K4", 1);

        // N2: assorted K, raw INT32
        gen(1, 0);    run_tile(1,    4, 32'h0, "N2 K1",    1);
        gen(4, 0);    run_tile(4,    4, 32'h0, "N2 K4",    1);
        gen(7, 0);    run_tile(7,    4, 32'h0, "N2 K7",    1);
        gen(64, 0);   run_tile(64,   8, 32'h0, "N2 K64",   1);
        gen(784, 0);  run_tile(784,  4, 32'h0, "N2 K784",  1);
        gen(1023, 0); run_tile(1023, 4, 32'h0, "N2 K1023", 1);

        // N3 / N4: extremes at K = 1023
        gen(1023, 1); run_tile(1023, 4, 32'h0, "N3 -128*-128", 1);
        chk32("N3 value", 0, mem0[(C_BASE>>2)], 32'd16760832);
        gen(1023, 2); run_tile(1023, 4, 32'h0, "N4 127*-128", 1);
        chk32("N4 value", 0, mem0[(C_BASE>>2)], -32'sd16629888);

        // N5: post-process (INT8 mode, bit6=1), shift 0/7/31 x relu 0/1
        for (si = 0; si < 3; si = si + 1)
            for (rl = 0; rl < 2; rl = rl + 1) begin
                sh = (si == 0) ? 0 : (si == 1) ? 7 : 31;
                gen(16, 0);
                run_tile(16, 4, 32'h40 | (rl ? 32'h20 : 32'h0) | sh, "N5 pp random", 1);
            end
        gen(64, 3); run_tile(64, 4, 32'h40,        "N5 +sat sh0",   1);   // 1032256 -> 127
        gen(64, 3); run_tile(64, 4, 32'h40 | 14,   "N5 no-sat sh14",1);   // 63
        gen(64, 2); run_tile(64, 4, 32'h40,        "N5 -sat sh0",   1);   // -> -128
        gen(64, 2); run_tile(64, 4, 32'h40 | 32'h20, "N5 -sat relu",1);   // -> 0
        gen(64, 2); run_tile(64, 4, 32'h40 | 31,   "N5 neg sh31",   1);   // floor -> -1
        gen(64, 2); run_tile(64, 4, 32'h40 | 32'h20 | 31, "N5 neg sh31 relu", 1);

        // N6: 100 random tiles (random K<=256, ldb, shift, relu, mode)
        for (t = 0; t < 100; t = t + 1) begin
            Kr    = 1 + ({$random} % 256);
            ldbr  = 4 * (1 + ({$random} % 3));
            ctrlr = {$random} & 32'h7F;
            gen(Kr, 0);
            run_tile(Kr, ldbr, ctrlr, "N6 random", 1);
        end

        // N7: back-to-back runs, only K changes (no state leakage)
        gen(3, 0);  run_tile(3,  0, 32'h0, "N7 K3 only-K",  0);
        gen(40, 0); run_tile(40, 0, 32'h0, "N7 K40 only-K", 0);
        gen(1, 0);  run_tile(1,  0, 32'h0, "N7 K1 only-K",  0);

        $display("tb_npu: %0d checks, %0d errors", checks, errors);
        if (errors == 0) $display("tb_npu: PASS"); else $display("tb_npu: FAIL");
        $finish;
    end

    initial begin #50000000; $display("tb_npu: GLOBAL TIMEOUT"); $finish; end
endmodule