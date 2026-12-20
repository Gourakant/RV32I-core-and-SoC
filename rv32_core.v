// rv32_core.v : RV32I + MUL, 5-stage pipeline, custom-0 dot4, custom-1 npu.cfg / npu.run
module rv32_core (
    input  wire        clk,
    input  wire        rst,
    output wire [31:0] imem_addr,
    input  wire [31:0] imem_rdata,
    output wire [31:0] dmem_addr,
    output wire [31:0] dmem_wdata,
    output wire [3:0]  dmem_wstrb,
    input  wire [31:0] dmem_rdata,
    output wire        npu_cfg_we,
    output wire [4:0]  npu_cfg_idx,
    output wire [31:0] npu_cfg_data,
    output wire        npu_start,
    input  wire        npu_idle,
    input  wire        npu_done,
    input  wire [31:0] npu_cycles,
    output wire        retire
);
    localparam [31:0] NOP = 32'h0000_0013;

    reg  [31:0] pc;
    reg  [31:0] ifid_pc, ifid_instr;
    reg         ifid_valid;

    reg  [31:0] idex_pc, idex_imm, idex_rs1v, idex_rs2v, idex_rdv;
    reg  [4:0]  idex_rs1, idex_rs2, idex_rd;
    reg  [2:0]  idex_f3;
    reg  [6:0]  idex_f7;
    reg         idex_valid, idex_alt, idex_is_op, idex_src_imm, idex_regw;
    reg         idex_is_load, idex_is_store, idex_is_branch, idex_is_jal, idex_is_jalr;
    reg         idex_is_lui, idex_is_auipc, idex_is_mul, idex_is_dot4, idex_is_cfg, idex_is_run;

    reg  [31:0] exmem_alu, exmem_sdata;
    reg  [4:0]  exmem_rd;
    reg  [2:0]  exmem_f3;
    reg         exmem_valid, exmem_regw, exmem_is_load, exmem_is_store;

    reg  [31:0] memwb_result;
    reg  [4:0]  memwb_rd;
    reg         memwb_valid, memwb_regw;

    reg  [31:0] rf [0:31];

    wire redirect, load_use, npu_stall;
    wire [31:0] redirect_pc;

    assign imem_addr = pc;
    assign retire    = memwb_valid;

    wire [6:0] opcode = ifid_instr[6:0];
    wire [4:0] id_rd  = ifid_instr[11:7];
    wire [2:0] id_f3  = ifid_instr[14:12];
    wire [4:0] id_rs1 = ifid_instr[19:15];
    wire [4:0] id_rs2 = ifid_instr[24:20];
    wire [6:0] id_f7  = ifid_instr[31:25];

    wire d_lui   = (opcode == 7'b0110111);
    wire d_auipc = (opcode == 7'b0010111);
    wire d_jal   = (opcode == 7'b1101111);
    wire d_jalr  = (opcode == 7'b1100111);
    wire d_br    = (opcode == 7'b1100011);
    wire d_load  = (opcode == 7'b0000011);
    wire d_store = (opcode == 7'b0100011);
    wire d_opi   = (opcode == 7'b0010011);
    wire d_op    = (opcode == 7'b0110011);
    wire d_c0    = (opcode == 7'b0001011);
    wire d_c1    = (opcode == 7'b0101011);
    wire d_dot4  = d_c0 && (id_f3 == 3'd0);
    wire d_cfg   = d_c1 && (id_f3 == 3'd0);
    wire d_run   = d_c1 && (id_f3 == 3'd1);
    wire d_mul   = d_op && (id_f7 == 7'b0000001) && (id_f3 == 3'd0);
    wire d_regw  = d_lui | d_auipc | d_jal | d_jalr | d_load | d_opi | d_op | d_dot4 | d_run;

    wire uses_rs1 = ~(d_lui | d_auipc | d_jal | d_run);
    wire uses_rs2 = d_op | d_store | d_br | d_dot4;
    wire uses_rd3 = d_dot4;

    reg [31:0] id_imm;
    always @* begin
        case (opcode)
            7'b0110111, 7'b0010111: id_imm = {ifid_instr[31:12], 12'd0};
            7'b1101111: id_imm = {{12{ifid_instr[31]}}, ifid_instr[19:12], ifid_instr[20], ifid_instr[30:21], 1'b0};
            7'b1100011: id_imm = {{20{ifid_instr[31]}}, ifid_instr[7], ifid_instr[30:25], ifid_instr[11:8], 1'b0};
            7'b0100011: id_imm = {{20{ifid_instr[31]}}, ifid_instr[31:25], ifid_instr[11:7]};
            default:    id_imm = {{20{ifid_instr[31]}}, ifid_instr[31:20]};
        endcase
    end

    wire        rf_we = memwb_regw && (memwb_rd != 5'd0);
    wire [31:0] rf_r1 = (rf_we && memwb_rd == id_rs1) ? memwb_result : rf[id_rs1];
    wire [31:0] rf_r2 = (rf_we && memwb_rd == id_rs2) ? memwb_result : rf[id_rs2];
    wire [31:0] rf_r3 = (rf_we && memwb_rd == id_rd ) ? memwb_result : rf[id_rd];

    integer k;
    always @(posedge clk) begin
        if (rst) begin
            for (k = 0; k < 32; k = k + 1) rf[k] <= 32'd0;
        end else if (rf_we) begin
            rf[memwb_rd] <= memwb_result;
        end
    end

    assign load_use = idex_is_load && (idex_rd != 5'd0) &&
                      ((uses_rs1 && id_rs1 == idex_rd) ||
                       (uses_rs2 && id_rs2 == idex_rd) ||
                       (uses_rd3 && id_rd  == idex_rd));

    wire exmem_fwd = exmem_regw && !exmem_is_load && (exmem_rd != 5'd0);
    wire memwb_fwd = memwb_regw && (memwb_rd != 5'd0);

    wire [31:0] fwd_a = (exmem_fwd && exmem_rd == idex_rs1) ? exmem_alu :
                        (memwb_fwd && memwb_rd == idex_rs1) ? memwb_result : idex_rs1v;
    wire [31:0] fwd_b = (exmem_fwd && exmem_rd == idex_rs2) ? exmem_alu :
                        (memwb_fwd && memwb_rd == idex_rs2) ? memwb_result : idex_rs2v;
    wire [31:0] fwd_c = (exmem_fwd && exmem_rd == idex_rd ) ? exmem_alu :
                        (memwb_fwd && memwb_rd == idex_rd ) ? memwb_result : idex_rdv;

    wire [31:0] opb = idex_src_imm ? idex_imm : fwd_b;

    wire signed [31:0] fa_s     = fwd_a;
    wire signed [31:0] fb_s     = fwd_b;
    wire signed [31:0] opb_s    = opb;
    wire signed [31:0] sra_res  = fa_s >>> opb[4:0];
    wire               slt_res  = (fa_s < opb_s);
    wire               sltu_res = (fwd_a < opb);

    reg [31:0] alu_out;
    always @* begin
        case (idex_f3)
            3'd0:    alu_out = (idex_is_op && idex_alt) ? (fwd_a - opb) : (fwd_a + opb);
            3'd1:    alu_out = fwd_a << opb[4:0];
            3'd2:    alu_out = {31'd0, slt_res};
            3'd3:    alu_out = {31'd0, sltu_res};
            3'd4:    alu_out = fwd_a ^ opb;
            3'd5:    alu_out = idex_alt ? sra_res : (fwd_a >> opb[4:0]);
            3'd6:    alu_out = fwd_a | opb;
            default: alu_out = fwd_a & opb;
        endcase
    end

    wire [31:0] mul_res = fwd_a * opb;

    wire signed [7:0]  da0 = fwd_a[7:0],   da1 = fwd_a[15:8], da2 = fwd_a[23:16], da3 = fwd_a[31:24];
    wire signed [7:0]  db0 = fwd_b[7:0],   db1 = fwd_b[15:8], db2 = fwd_b[23:16], db3 = fwd_b[31:24];
    wire signed [31:0] dsum = da0*db0 + da1*db1 + da2*db2 + da3*db3;
    wire        [31:0] dot4_res = fwd_c + dsum;

    wire [31:0] addr_sum = fwd_a + idex_imm;

    wire [31:0] ex_result =
        idex_is_lui                      ? idex_imm :
        idex_is_auipc                    ? (idex_pc + idex_imm) :
        (idex_is_jal | idex_is_jalr)     ? (idex_pc + 32'd4) :
        (idex_is_load | idex_is_store)   ? addr_sum :
        idex_is_dot4                     ? dot4_res :
        idex_is_run                      ? npu_cycles :
        idex_is_mul                      ? mul_res : alu_out;

    reg br_taken;
    always @* begin
        case (idex_f3)
            3'b000:  br_taken = (fwd_a == fwd_b);
            3'b001:  br_taken = (fwd_a != fwd_b);
            3'b100:  br_taken = (fa_s <  fb_s);
            3'b101:  br_taken = (fa_s >= fb_s);
            3'b110:  br_taken = (fwd_a <  fwd_b);
            3'b111:  br_taken = (fwd_a >= fwd_b);
            default: br_taken = 1'b0;
        endcase
    end

    assign redirect    = idex_valid && ((idex_is_branch && br_taken) || idex_is_jal || idex_is_jalr);
    assign redirect_pc = idex_is_jalr ? (addr_sum & 32'hFFFF_FFFE) : (idex_pc + idex_imm);

    assign npu_cfg_we   = idex_valid && idex_is_cfg;
    assign npu_cfg_idx  = idex_f7[4:0];
    assign npu_cfg_data = fwd_a;
    assign npu_start    = idex_valid && idex_is_run && npu_idle;
    assign npu_stall    = idex_valid && idex_is_run && !npu_done;

    wire [1:0]  mem_off = exmem_alu[1:0];
    wire [31:0] rsh     = dmem_rdata >> {mem_off, 3'b000};

    reg [31:0] ldata;
    always @* begin
        case (exmem_f3)
            3'b000:  ldata = {{24{rsh[7]}},  rsh[7:0]};
            3'b001:  ldata = {{16{rsh[15]}}, rsh[15:0]};
            3'b100:  ldata = {24'd0, rsh[7:0]};
            3'b101:  ldata = {16'd0, rsh[15:0]};
            default: ldata = rsh;
        endcase
    end

    reg [31:0] sdata;
    reg [3:0]  sstrb;
    always @* begin
        sdata = exmem_sdata;
        sstrb = 4'b0000;
        if (exmem_is_store) begin
            case (exmem_f3[1:0])
                2'b00:   begin sdata = {4{exmem_sdata[7:0]}};  sstrb = 4'b0001 << mem_off; end
                2'b01:   begin sdata = {2{exmem_sdata[15:0]}}; sstrb = mem_off[1] ? 4'b1100 : 4'b0011; end
                default: begin sdata = exmem_sdata;            sstrb = 4'b1111; end
            endcase
        end
    end

    assign dmem_addr  = exmem_alu;
    assign dmem_wdata = sdata;
    assign dmem_wstrb = sstrb;

    wire stall_front = load_use | npu_stall;

    always @(posedge clk) begin
        if (rst)                pc <= 32'd0;
        else if (redirect)      pc <= redirect_pc;
        else if (!stall_front)  pc <= pc + 32'd4;
    end

    always @(posedge clk) begin
        if (rst || redirect) begin
            ifid_instr <= NOP; ifid_pc <= 32'd0; ifid_valid <= 1'b0;
        end else if (!stall_front) begin
            ifid_instr <= imem_rdata; ifid_pc <= pc; ifid_valid <= 1'b1;
        end
    end

    always @(posedge clk) begin
        if (rst || redirect || load_use) begin
            idex_valid <= 1'b0; idex_alt <= 1'b0; idex_is_op <= 1'b0; idex_src_imm <= 1'b0;
            idex_regw <= 1'b0; idex_is_load <= 1'b0; idex_is_store <= 1'b0; idex_is_branch <= 1'b0;
            idex_is_jal <= 1'b0; idex_is_jalr <= 1'b0; idex_is_lui <= 1'b0; idex_is_auipc <= 1'b0;
            idex_is_mul <= 1'b0; idex_is_dot4 <= 1'b0; idex_is_cfg <= 1'b0; idex_is_run <= 1'b0;
            idex_pc <= 32'd0; idex_imm <= 32'd0; idex_rs1v <= 32'd0; idex_rs2v <= 32'd0; idex_rdv <= 32'd0;
            idex_rs1 <= 5'd0; idex_rs2 <= 5'd0; idex_rd <= 5'd0; idex_f3 <= 3'd0; idex_f7 <= 7'd0;
        end else if (!npu_stall) begin
            idex_valid <= ifid_valid; idex_alt <= ifid_instr[30]; idex_is_op <= d_op; idex_src_imm <= d_opi;
            idex_regw <= d_regw; idex_is_load <= d_load; idex_is_store <= d_store; idex_is_branch <= d_br;
            idex_is_jal <= d_jal; idex_is_jalr <= d_jalr; idex_is_lui <= d_lui; idex_is_auipc <= d_auipc;
            idex_is_mul <= d_mul; idex_is_dot4 <= d_dot4; idex_is_cfg <= d_cfg; idex_is_run <= d_run;
            idex_pc <= ifid_pc; idex_imm <= id_imm; idex_rs1v <= rf_r1; idex_rs2v <= rf_r2; idex_rdv <= rf_r3;
            idex_rs1 <= id_rs1; idex_rs2 <= id_rs2; idex_rd <= id_rd; idex_f3 <= id_f3; idex_f7 <= id_f7;
        end
    end

    always @(posedge clk) begin
        if (rst || npu_stall) begin
            exmem_valid <= 1'b0; exmem_regw <= 1'b0; exmem_is_load <= 1'b0; exmem_is_store <= 1'b0;
            exmem_rd <= 5'd0; exmem_alu <= 32'd0; exmem_sdata <= 32'd0; exmem_f3 <= 3'd0;
        end else begin
            exmem_valid <= idex_valid; exmem_regw <= idex_regw;
            exmem_is_load <= idex_is_load; exmem_is_store <= idex_is_store;
            exmem_rd <= idex_rd; exmem_alu <= ex_result; exmem_sdata <= fwd_b; exmem_f3 <= idex_f3;
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            memwb_valid <= 1'b0; memwb_regw <= 1'b0; memwb_rd <= 5'd0; memwb_result <= 32'd0;
        end else begin
            memwb_valid <= exmem_valid; memwb_regw <= exmem_regw; memwb_rd <= exmem_rd;
            memwb_result <= exmem_is_load ? ldata : exmem_alu;
        end
    end
endmodule