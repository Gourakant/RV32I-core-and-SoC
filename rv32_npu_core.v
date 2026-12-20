// rv32_npu_core.v : SYNTHESIS TOP = core + NPU. Memories and MMIO are outside this block.
module rv32_npu_core (
    input  wire        clk,
    input  wire        rst,
    output wire [31:0] imem_addr,
    input  wire [31:0] imem_rdata,
    output wire [31:0] dmem_addr,
    output wire [31:0] dmem_wdata,
    output wire [3:0]  dmem_wstrb,
    input  wire [31:0] dmem_rdata,
    output wire [31:0] npu_a_addr,
    input  wire [31:0] npu_a_rdata,
    output wire [31:0] npu_b_addr,
    input  wire [31:0] npu_b_rdata,
    output wire        npu_c_we,
    output wire [31:0] npu_c_addr,
    output wire [31:0] npu_c_wdata,
    output wire        retire
);
    wire        cfg_we, npu_start, npu_idle, npu_done;
    wire [4:0]  cfg_idx;
    wire [31:0] cfg_data, npu_cycles;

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
        .a_addr(npu_a_addr), .a_rdata(npu_a_rdata),
        .b_addr(npu_b_addr), .b_rdata(npu_b_rdata),
        .c_we(npu_c_we), .c_addr(npu_c_addr), .c_wdata(npu_c_wdata));
endmodule