// soc_top.v : core + NPU + memories + MMIO
//   IMEM  0x0000_0000 (16 KB)   DMEM0 0x1000_0000 (32 KB)   DMEM1 0x2000_0000 (32 KB)
//   MMIO  0x4000_0000 TOHOST (w), 0x4000_0004 CYCLE (r), 0x4000_0008 INSTRET (r)
module soc_top (
    input  wire        clk,
    input  wire        rst,
    output reg  [31:0] tohost,
    output reg         tohost_vld
);
    reg [31:0] imem  [0:4095];
    reg [31:0] dmem0 [0:8191];
    reg [31:0] dmem1 [0:8191];

    integer ii;
    initial begin
        for (ii = 0; ii < 4096; ii = ii + 1) imem[ii] = 32'h0000_0013;
        for (ii = 0; ii < 8192; ii = ii + 1) begin dmem0[ii] = 32'd0; dmem1[ii] = 32'd0; end
    end

    wire [31:0] imem_addr, imem_rdata, dmem_addr, dmem_wdata, dmem_rdata;
    wire [3:0]  dmem_wstrb;
    wire        cfg_we, npu_start, npu_idle, npu_done, retire;
    wire [4:0]  cfg_idx;
    wire [31:0] cfg_data, npu_cycles;
    wire [31:0] na_addr, nb_addr, nc_addr, nc_wdata;
    wire        nc_we;

    rv32_core u_core (
        .clk(clk), .rst(rst),
        .imem_addr(imem_addr), .imem_rdata(imem_rdata),
        .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata), .dmem_wstrb(dmem_wstrb), .dmem_rdata(dmem_rdata),
        .npu_cfg_we(cfg_we), .npu_cfg_idx(cfg_idx), .npu_cfg_data(cfg_data),
        .npu_start(npu_start), .npu_idle(npu_idle), .npu_done(npu_done), .npu_cycles(npu_cycles),
        .retire(retire));

    npu u_npu (
        .clk(clk), .rst(rst),
        .cfg_we(cfg_we), .cfg_idx(cfg_idx), .cfg_data(cfg_data),
        .start(npu_start), .idle(npu_idle), .done(npu_done), .cycles(npu_cycles),
        .a_addr(na_addr), .a_rdata(dmem0[na_addr[14:2]]),
        .b_addr(nb_addr), .b_rdata(dmem1[nb_addr[14:2]]),
        .c_we(nc_we), .c_addr(nc_addr), .c_wdata(nc_wdata));

    assign imem_rdata = imem[imem_addr[13:2]];

    wire sel0 = (dmem_addr[31:28] == 4'h1);
    wire sel1 = (dmem_addr[31:28] == 4'h2);
    wire selm = (dmem_addr[31:28] == 4'h4);

    reg [31:0] cycle_cnt, instret_cnt;
    wire [31:0] mmio_rd = (dmem_addr[3:2] == 2'd0) ? tohost :
                          (dmem_addr[3:2] == 2'd1) ? cycle_cnt :
                          (dmem_addr[3:2] == 2'd2) ? instret_cnt : 32'd0;

    assign dmem_rdata = sel0 ? dmem0[dmem_addr[14:2]] :
                        sel1 ? dmem1[dmem_addr[14:2]] :
                        selm ? mmio_rd : 32'd0;

    reg [31:0] w0, w1;
    always @(posedge clk) begin                      // DMEM0: NPU write has priority (core is stalled)
        if (nc_we) dmem0[nc_addr[14:2]] <= nc_wdata;
        else if (sel0 && (dmem_wstrb != 4'b0000)) begin
            w0 = dmem0[dmem_addr[14:2]];
            if (dmem_wstrb[0]) w0[7:0]   = dmem_wdata[7:0];
            if (dmem_wstrb[1]) w0[15:8]  = dmem_wdata[15:8];
            if (dmem_wstrb[2]) w0[23:16] = dmem_wdata[23:16];
            if (dmem_wstrb[3]) w0[31:24] = dmem_wdata[31:24];
            dmem0[dmem_addr[14:2]] <= w0;
        end
    end
    always @(posedge clk) begin                      // DMEM1 (weights)
        if (sel1 && (dmem_wstrb != 4'b0000)) begin
            w1 = dmem1[dmem_addr[14:2]];
            if (dmem_wstrb[0]) w1[7:0]   = dmem_wdata[7:0];
            if (dmem_wstrb[1]) w1[15:8]  = dmem_wdata[15:8];
            if (dmem_wstrb[2]) w1[23:16] = dmem_wdata[23:16];
            if (dmem_wstrb[3]) w1[31:24] = dmem_wdata[31:24];
            dmem1[dmem_addr[14:2]] <= w1;
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            cycle_cnt <= 32'd0; instret_cnt <= 32'd0; tohost <= 32'd0; tohost_vld <= 1'b0;
        end else begin
            cycle_cnt  <= cycle_cnt + 32'd1;
            if (retire) instret_cnt <= instret_cnt + 32'd1;
            tohost_vld <= 1'b0;
            if (selm && dmem_wstrb[0] && dmem_addr[3:2] == 2'd0) begin
                tohost <= dmem_wdata; tohost_vld <= 1'b1;
            end
        end
    end
endmodule