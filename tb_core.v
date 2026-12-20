`timescale 1ns/1ps
// tb_core.v : system testbench (core C1-C4, dot4 D1-D3, NPU through custom instructions S)
module tb_core;
    reg clk = 1'b0;
    reg rst = 1'b1;
    always #5 clk = ~clk;
    wire [31:0] tohost;
    wire        tohost_vld;
    soc_top dut (.clk(clk), .rst(rst), .tohost(tohost), .tohost_vld(tohost_vld));

    // ---------------------------------------------------------------- encoders
    function [31:0] RT; input [6:0] f7; input [4:0] rs2, rs1; input [2:0] f3; input [4:0] rd;
        RT = {f7, rs2, rs1, f3, rd, 7'b0110011}; endfunction
    function [31:0] IT; input [11:0] imm; input [4:0] rs1; input [2:0] f3; input [4:0] rd; input [6:0] op;
        IT = {imm, rs1, f3, rd, op}; endfunction
    function [31:0] ADDI;  input [4:0] rd, rs1; input [11:0] imm; ADDI  = IT(imm, rs1, 3'b000, rd, 7'b0010011); endfunction
    function [31:0] SLTI;  input [4:0] rd, rs1; input [11:0] imm; SLTI  = IT(imm, rs1, 3'b010, rd, 7'b0010011); endfunction
    function [31:0] SLTIU; input [4:0] rd, rs1; input [11:0] imm; SLTIU = IT(imm, rs1, 3'b011, rd, 7'b0010011); endfunction
    function [31:0] XORI;  input [4:0] rd, rs1; input [11:0] imm; XORI  = IT(imm, rs1, 3'b100, rd, 7'b0010011); endfunction
    function [31:0] ORI;   input [4:0] rd, rs1; input [11:0] imm; ORI   = IT(imm, rs1, 3'b110, rd, 7'b0010011); endfunction
    function [31:0] ANDI;  input [4:0] rd, rs1; input [11:0] imm; ANDI  = IT(imm, rs1, 3'b111, rd, 7'b0010011); endfunction
    function [31:0] SLLI;  input [4:0] rd, rs1; input [4:0] sh;   SLLI  = IT({7'b0000000, sh}, rs1, 3'b001, rd, 7'b0010011); endfunction
    function [31:0] SRLI;  input [4:0] rd, rs1; input [4:0] sh;   SRLI  = IT({7'b0000000, sh}, rs1, 3'b101, rd, 7'b0010011); endfunction
    function [31:0] SRAI;  input [4:0] rd, rs1; input [4:0] sh;   SRAI  = IT({7'b0100000, sh}, rs1, 3'b101, rd, 7'b0010011); endfunction
    function [31:0] ADD;   input [4:0] rd, rs1, rs2; ADD  = RT(7'b0000000, rs2, rs1, 3'b000, rd); endfunction
    function [31:0] SUB;   input [4:0] rd, rs1, rs2; SUB  = RT(7'b0100000, rs2, rs1, 3'b000, rd); endfunction
    function [31:0] SLL;   input [4:0] rd, rs1, rs2; SLL  = RT(7'b0000000, rs2, rs1, 3'b001, rd); endfunction
    function [31:0] SLT;   input [4:0] rd, rs1, rs2; SLT  = RT(7'b0000000, rs2, rs1, 3'b010, rd); endfunction
    function [31:0] SLTU;  input [4:0] rd, rs1, rs2; SLTU = RT(7'b0000000, rs2, rs1, 3'b011, rd); endfunction
    function [31:0] XOR;   input [4:0] rd, rs1, rs2; XOR  = RT(7'b0000000, rs2, rs1, 3'b100, rd); endfunction
    function [31:0] SRL;   input [4:0] rd, rs1, rs2; SRL  = RT(7'b0000000, rs2, rs1, 3'b101, rd); endfunction
    function [31:0] SRA;   input [4:0] rd, rs1, rs2; SRA  = RT(7'b0100000, rs2, rs1, 3'b101, rd); endfunction
    function [31:0] OR;    input [4:0] rd, rs1, rs2; OR   = RT(7'b0000000, rs2, rs1, 3'b110, rd); endfunction
    function [31:0] AND;   input [4:0] rd, rs1, rs2; AND  = RT(7'b0000000, rs2, rs1, 3'b111, rd); endfunction
    function [31:0] MUL;   input [4:0] rd, rs1, rs2; MUL  = RT(7'b0000001, rs2, rs1, 3'b000, rd); endfunction
    function [31:0] LUI;   input [4:0] rd; input [19:0] imm; LUI   = {imm, rd, 7'b0110111}; endfunction
    function [31:0] AUIPC; input [4:0] rd; input [19:0] imm; AUIPC = {imm, rd, 7'b0010111}; endfunction
    function [31:0] LW;    input [4:0] rd, rs1; input [11:0] imm; LW  = IT(imm, rs1, 3'b010, rd, 7'b0000011); endfunction
    function [31:0] LH;    input [4:0] rd, rs1; input [11:0] imm; LH  = IT(imm, rs1, 3'b001, rd, 7'b0000011); endfunction
    function [31:0] LHU;   input [4:0] rd, rs1; input [11:0] imm; LHU = IT(imm, rs1, 3'b101, rd, 7'b0000011); endfunction
    function [31:0] LB;    input [4:0] rd, rs1; input [11:0] imm; LB  = IT(imm, rs1, 3'b000, rd, 7'b0000011); endfunction
    function [31:0] LBU;   input [4:0] rd, rs1; input [11:0] imm; LBU = IT(imm, rs1, 3'b100, rd, 7'b0000011); endfunction
    function [31:0] ST;    input [2:0] f3; input [4:0] rs2, rs1; input [11:0] imm;
        ST = {imm[11:5], rs2, rs1, f3, imm[4:0], 7'b0100011}; endfunction
    function [31:0] SW;    input [4:0] rs2, rs1; input [11:0] imm; SW = ST(3'b010, rs2, rs1, imm); endfunction
    function [31:0] SH;    input [4:0] rs2, rs1; input [11:0] imm; SH = ST(3'b001, rs2, rs1, imm); endfunction
    function [31:0] SB;    input [4:0] rs2, rs1; input [11:0] imm; SB = ST(3'b000, rs2, rs1, imm); endfunction
    function [31:0] BR;    input [2:0] f3; input [4:0] rs1, rs2; input [12:0] imm;
        BR = {imm[12], imm[10:5], rs2, rs1, f3, imm[4:1], imm[11], 7'b1100011}; endfunction
    function [31:0] BEQ;   input [4:0] rs1, rs2; input [12:0] imm; BEQ  = BR(3'b000, rs1, rs2, imm); endfunction
    function [31:0] BNE;   input [4:0] rs1, rs2; input [12:0] imm; BNE  = BR(3'b001, rs1, rs2, imm); endfunction
    function [31:0] BLT;   input [4:0] rs1, rs2; input [12:0] imm; BLT  = BR(3'b100, rs1, rs2, imm); endfunction
    function [31:0] BGE;   input [4:0] rs1, rs2; input [12:0] imm; BGE  = BR(3'b101, rs1, rs2, imm); endfunction
    function [31:0] BLTU;  input [4:0] rs1, rs2; input [12:0] imm; BLTU = BR(3'b110, rs1, rs2, imm); endfunction
    function [31:0] BGEU;  input [4:0] rs1, rs2; input [12:0] imm; BGEU = BR(3'b111, rs1, rs2, imm); endfunction
    function [31:0] JAL;   input [4:0] rd; input [20:0] imm;
        JAL = {imm[20], imm[10:1], imm[11], imm[19:12], rd, 7'b1101111}; endfunction
    function [31:0] JALR;  input [4:0] rd, rs1; input [11:0] imm; JALR = IT(imm, rs1, 3'b000, rd, 7'b1100111); endfunction
    // custom instructions
    function [31:0] DOT4;    input [4:0] rd, rs1, rs2; DOT4 = {7'd0, rs2, rs1, 3'b000, rd, 7'b0001011}; endfunction
    function [31:0] NPU_CFG; input [6:0] idx; input [4:0] rs1; NPU_CFG = {idx, 5'd0, rs1, 3'b000, 5'd0, 7'b0101011}; endfunction
    function [31:0] NPU_RUN; input [4:0] rd; NPU_RUN = {7'd0, 5'd0, 5'd0, 3'b001, rd, 7'b0101011}; endfunction

    // ---------------------------------------------------------------- program loader
    integer pi;
    task emit; input [31:0] w; begin dut.imem[pi] = w; pi = pi + 1; end endtask
    task emit_li; input [4:0] rd; input [31:0] val;
        reg [31:0] hi;
        begin
            hi = (val + 32'h800) >> 12;
            emit(LUI(rd, hi[19:0]));
            emit(ADDI(rd, rd, val[11:0]));
        end
    endtask
    task emit_end;   // TOHOST <- 1, then spin
        begin
            emit_li(5'd31, 32'h4000_0000);
            emit(ADDI(5'd30, 5'd0, 12'd1));
            emit(SW(5'd30, 5'd31, 12'd0));
            emit(JAL(5'd0, 21'd0));
        end
    endtask

    // ---------------------------------------------------------------- run / check
    integer errors, checks;
    reg done_flag;
    initial done_flag = 1'b0;
    always @(posedge clk) if (tohost_vld) done_flag <= 1'b1;

    task run_prog;
        integer tcnt;
        begin
            done_flag = 1'b0;
            rst = 1'b1; repeat (3) @(negedge clk); rst = 1'b0;
            tcnt = 0;
            while (!done_flag && tcnt < 40000) begin @(negedge clk); tcnt = tcnt + 1; end
            if (!done_flag) begin errors = errors + 1; $display("FAIL: program timeout"); end
            repeat (8) @(negedge clk);
        end
    endtask

    task check;
        input [8*24-1:0] name;
        input [31:0] got, expv;
        begin
            checks = checks + 1;
            if (got !== expv) begin
                errors = errors + 1;
                $display("FAIL %0s: got %h exp %h", name, got, expv);
            end
        end
    endtask

    function [31:0] dot4_gold; input [31:0] a, b, c;
        integer q, s; reg signed [7:0] x, y;
        begin
            s = c;
            for (q = 0; q < 4; q = q + 1) begin x = a >> (8*q); y = b >> (8*q); s = s + x*y; end
            dot4_gold = s;
        end
    endfunction

    function [7:0] gold_pp; input integer acc; input integer sh; input rl;
        integer v;
        begin
            v = acc >>> sh;
            if (v > 127) v = 127;
            if (v < -128) v = -128;
            if (rl && v < 0) v = 0;
            gold_pp = v[7:0];
        end
    endfunction

    // ---------------------------------------------------------------- tests
    integer pc_a, pc_b, pc_c, n, i, j, k;
    reg [31:0] ra, rb, rc;
    reg [31:0] exp_d [0:127];
    reg signed [7:0] tA [0:31];   // A[i][k] -> i*8+k
    reg signed [7:0] tB [0:31];   // B[k][j] -> k*4+j
    reg [31:0] a0word;
    integer acc, accm [0:15];
    reg [31:0] ew;

    initial begin
        errors = 0; checks = 0;
        #1;

        // ---- C1: ALU / immediates (back-to-back dependences exercise forwarding)
        pi = 0;
        emit(ADDI(1,0,12'd5));  emit(ADDI(2,0,12'hFFD));
        emit(ADD(3,1,2));  emit(SUB(4,1,2));  emit(AND(5,1,2));  emit(OR(6,1,2));  emit(XOR(7,1,2));
        emit(SLL(8,1,1));  emit(SRL(9,2,1));  emit(SRA(10,2,1)); emit(SLT(11,2,1)); emit(SLTU(12,2,1));
        emit(SLTI(13,2,12'hFFE)); emit(SLTIU(14,1,12'd6)); emit(XORI(15,1,12'hFFF));
        emit(SLLI(17,1,5'd4)); emit(SRLI(18,2,5'd28)); emit(SRAI(19,2,5'd1));
        emit(LUI(20,20'h12345));
        pc_a = pi*4; emit(AUIPC(21,20'h00001));
        emit(ANDI(22,2,12'h0FF)); emit(ORI(23,1,12'h0F0));
        emit_end; run_prog;
        check("C1 add",   dut.u_core.rf[3],  32'd2);
        check("C1 sub",   dut.u_core.rf[4],  32'd8);
        check("C1 and",   dut.u_core.rf[5],  32'd5);
        check("C1 or",    dut.u_core.rf[6],  32'hFFFFFFFD);
        check("C1 xor",   dut.u_core.rf[7],  32'hFFFFFFF8);
        check("C1 sll",   dut.u_core.rf[8],  32'd160);
        check("C1 srl",   dut.u_core.rf[9],  32'h07FFFFFF);
        check("C1 sra",   dut.u_core.rf[10], 32'hFFFFFFFF);
        check("C1 slt",   dut.u_core.rf[11], 32'd1);
        check("C1 sltu",  dut.u_core.rf[12], 32'd0);
        check("C1 slti",  dut.u_core.rf[13], 32'd1);
        check("C1 sltiu", dut.u_core.rf[14], 32'd1);
        check("C1 xori",  dut.u_core.rf[15], 32'hFFFFFFFA);
        check("C1 slli",  dut.u_core.rf[17], 32'd80);
        check("C1 srli",  dut.u_core.rf[18], 32'h0000000F);
        check("C1 srai",  dut.u_core.rf[19], 32'hFFFFFFFE);
        check("C1 lui",   dut.u_core.rf[20], 32'h12345000);
        check("C1 auipc", dut.u_core.rf[21], pc_a + 32'h1000);
        check("C1 andi",  dut.u_core.rf[22], 32'h000000FD);
        check("C1 ori",   dut.u_core.rf[23], 32'h000000F5);

        // ---- C2: forwarding, load-use, sub-word loads/stores
        pi = 0;
        emit_li(10, 32'h1000_0000);
        emit(ADDI(11,0,12'h055)); emit(SW(11,10,12'd0));
        emit(LW(12,10,12'd0));    emit(ADD(13,12,12));            // load-use
        emit(ADDI(14,0,12'hFFF)); emit(SW(14,10,12'd4));
        emit(SB(0,10,12'd5));
        emit(LW(15,10,12'd4));  emit(LB(16,10,12'd4));  emit(LBU(17,10,12'd4));
        emit(LH(18,10,12'd6));  emit(LHU(19,10,12'd6)); emit(LB(20,10,12'd5));
        emit(SH(0,10,12'd6));   emit(LW(21,10,12'd4));
        emit(ADDI(1,0,12'd1)); emit(ADD(1,1,1)); emit(ADD(1,1,1)); emit(ADD(1,1,1));
        emit(ADDI(2,1,12'd1));
        emit(ADDI(3,0,12'd7)); emit(ADDI(4,0,12'd0)); emit(ADD(5,3,4));   // distance-2 forward
        emit(LW(6,10,12'd0)); emit(SW(6,10,12'd8)); emit(LW(7,10,12'd8)); // load -> store data
        emit_end; run_prog;
        check("C2 lw",      dut.u_core.rf[12], 32'h55);
        check("C2 load-use",dut.u_core.rf[13], 32'hAA);
        check("C2 sw/sb lw",dut.u_core.rf[15], 32'hFFFF00FF);
        check("C2 lb",      dut.u_core.rf[16], 32'hFFFFFFFF);
        check("C2 lbu",     dut.u_core.rf[17], 32'h000000FF);
        check("C2 lh",      dut.u_core.rf[18], 32'hFFFFFFFF);
        check("C2 lhu",     dut.u_core.rf[19], 32'h0000FFFF);
        check("C2 lb 2",    dut.u_core.rf[20], 32'h00000000);
        check("C2 sh",      dut.u_core.rf[21], 32'h000000FF);
        check("C2 fwd chain",dut.u_core.rf[1], 32'd8);
        check("C2 fwd +1",  dut.u_core.rf[2],  32'd9);
        check("C2 fwd d2",  dut.u_core.rf[5],  32'd7);
        check("C2 ld->st",  dut.u_core.rf[7],  32'h55);
        check("C2 mem[2]",  dut.dmem0[2],      32'h55);
        check("C2 x0 stays 0", dut.u_core.rf[0], 32'd0);

        // ---- C3: branches, jumps, loop
        pi = 0;
        emit(ADDI(1,0,12'd5)); emit(ADDI(2,0,12'd5)); emit(ADDI(3,0,12'd0));
        emit(BEQ(1,2,13'd8));  emit(ADDI(3,3,12'd100)); emit(ADDI(3,3,12'd1));
        emit(BNE(1,2,13'd8));  emit(ADDI(3,3,12'd10));
        emit(BLT(1,2,13'd8));  emit(ADDI(3,3,12'd20));
        emit(BGE(1,2,13'd8));  emit(ADDI(3,3,12'd1000));
        emit(ADDI(4,0,12'hFFF));
        emit(BLTU(1,4,13'd8)); emit(ADDI(3,3,12'd2000));
        emit(BLT(4,1,13'd8));  emit(ADDI(3,3,12'd2000));
        emit(BGEU(4,1,13'd8)); emit(ADDI(3,3,12'd2000));
        emit(BGE(4,1,13'd8));  emit(ADDI(3,3,12'd5));
        pc_b = pi*4; emit(JAL(5,21'd8)); emit(ADDI(3,3,12'd500));
        pc_a = pi*4; emit(AUIPC(6,20'd0)); emit(ADDI(6,6,12'd16));
        pc_c = pi*4; emit(JALR(7,6,12'd0)); emit(ADDI(3,3,12'd700));
        emit(ADDI(8,0,12'd77));
        emit(ADDI(20,0,12'd0)); emit(ADDI(21,0,12'd10));
        emit(ADDI(20,20,12'd3)); emit(ADDI(21,21,12'hFFF)); emit(BNE(21,0,13'h1FF8));
        emit_end; run_prog;
        check("C3 branch sum", dut.u_core.rf[3],  32'd36);
        check("C3 jal link",   dut.u_core.rf[5],  pc_b + 4);
        check("C3 jalr target",dut.u_core.rf[6],  pc_a + 16);
        check("C3 jalr link",  dut.u_core.rf[7],  pc_c + 4);
        check("C3 after jalr", dut.u_core.rf[8],  32'd77);
        check("C3 loop sum",   dut.u_core.rf[20], 32'd30);
        check("C3 loop cnt",   dut.u_core.rf[21], 32'd0);

        // ---- C4: MUL
        pi = 0;
        emit(ADDI(1,0,12'hF80)); emit(ADDI(2,0,12'hF80)); emit(MUL(3,1,2));
        emit(LUI(4,20'h80000));  emit(ADDI(5,0,12'd2));   emit(MUL(6,4,5));
        emit(LUI(8,20'h80000));  emit(ADDI(8,8,12'hFFF)); emit(MUL(9,8,5)); emit(MUL(10,1,5));
        emit_end; run_prog;
        check("C4 -128*-128", dut.u_core.rf[3],  32'd16384);
        check("C4 ovf",       dut.u_core.rf[6],  32'd0);
        check("C4 max*2",     dut.u_core.rf[9],  32'hFFFFFFFE);
        check("C4 neg*pos",   dut.u_core.rf[10], 32'hFFFFFF00);

        // ---- D1/D3: dot4 directed, chained, load-use on rd
        pi = 0;
        emit_li(1,32'h7F7F7F7F); emit_li(2,32'h7F7F7F7F); emit(ADDI(3,0,12'd0)); emit(DOT4(3,1,2));
        emit_li(4,32'h80808080); emit(ADDI(5,0,12'd0)); emit(DOT4(5,4,4));
        emit_li(6,32'hFC03FE01); emit_li(7,32'h08F90605);
        emit(ADDI(8,0,12'd100)); emit(DOT4(8,6,7));
        emit(ADDI(9,0,12'd0));
        emit(DOT4(9,6,7)); emit(DOT4(9,6,7)); emit(DOT4(9,6,7));
        emit(ADD(12,9,9));
        emit_li(10,32'h1000_0000); emit(ADDI(14,0,12'd1000)); emit(SW(14,10,12'd0));
        emit(LW(13,10,12'd0)); emit(DOT4(13,6,7));
        emit_end; run_prog;
        check("D1 127s",       dut.u_core.rf[3],  32'd64516);
        check("D1 -128s",      dut.u_core.rf[5],  32'd65536);
        check("D1 mixed+acc",  dut.u_core.rf[8],  32'd40);
        check("D3 chain x3",   dut.u_core.rf[9],  -32'sd180);
        check("D3 consumer",   dut.u_core.rf[12], -32'sd360);
        check("D3 ld-use rd",  dut.u_core.rf[13], 32'd940);

        // ---- D2: 128 random dot4 vs golden
        pi = 0;
        emit_li(10, 32'h1000_0000);
        for (n = 0; n < 128; n = n + 1) begin
            ra = $random; rb = $random; rc = $random;
            exp_d[n] = dot4_gold(ra, rb, rc);
            emit_li(1, ra); emit_li(2, rb); emit_li(3, rc);
            emit(DOT4(3,1,2)); emit(SW(3,10,n*4));
        end
        emit_end; run_prog;
        for (n = 0; n < 128; n = n + 1) check("D2 random dot4", dut.dmem0[n], exp_d[n]);

        // ---- S: NPU driven by custom instructions (K=8)
        for (k = 0; k < 8; k = k + 1) begin
            for (i = 0; i < 4; i = i + 1) tA[i*8+k] = $random;
            for (j = 0; j < 4; j = j + 1) tB[k*4+j] = $random;
        end
        for (k = 1; k < 8; k = k + 1) begin
            dut.dmem0[64+k] = {tA[3*8+k], tA[2*8+k], tA[1*8+k], tA[0*8+k]};
        end
        dut.dmem0[64] = 32'h0;                                    // word 0 is stored by the program
        for (k = 0; k < 8; k = k + 1) dut.dmem1[k] = {tB[k*4+3], tB[k*4+2], tB[k*4+1], tB[k*4+0]};
        a0word = {tA[3*8], tA[2*8], tA[1*8], tA[0*8]};

        pi = 0;
        emit_li(1, 32'h1000_0100); emit(NPU_CFG(7'd0,1));
        emit_li(1, 32'h2000_0000); emit(NPU_CFG(7'd1,1));
        emit_li(1, 32'h1000_0800); emit(NPU_CFG(7'd2,1));
        emit(ADDI(1,0,12'd8));     emit(NPU_CFG(7'd3,1));
        emit(ADDI(1,0,12'd4));     emit(NPU_CFG(7'd4,1));
        emit(NPU_CFG(7'd5,0));
        emit_li(26, 32'h1000_0100); emit_li(25, a0word);
        emit(SW(25,26,12'd0));                                    // core store right before run
        emit(NPU_RUN(20));
        emit(ADDI(21,20,12'd0));                                  // consume result immediately
        emit_li(1, 32'h1000_0900); emit(NPU_CFG(7'd2,1));
        emit(ADDI(1,0,12'd102));   emit(NPU_CFG(7'd5,1));         // INT8, ReLU, shift 6
        emit(NPU_RUN(22));
        emit_li(27, 32'h1000_0800); emit(LW(23,27,12'd0));
        emit_li(27, 32'h1000_0900); emit(LW(24,27,12'd0));
        emit_end; run_prog;

        for (i = 0; i < 4; i = i + 1)
            for (j = 0; j < 4; j = j + 1) begin
                acc = 0;
                for (k = 0; k < 8; k = k + 1) acc = acc + tA[i*8+k] * tB[k*4+j];
                accm[4*i+j] = acc;
                check("S int32 C", dut.dmem0[512 + 4*i + j], acc);
            end
        for (j = 0; j < 4; j = j + 1) begin
            ew = {gold_pp(accm[12+j],6,1'b1), gold_pp(accm[8+j],6,1'b1),
                  gold_pp(accm[4+j],6,1'b1),  gold_pp(accm[j],6,1'b1)};
            check("S int8 C", dut.dmem0[576 + j], ew);
        end
        check("S run#1 cycles",  dut.u_core.rf[20], 32'd32);   // K+16+8
        check("S run#1 fwd",     dut.u_core.rf[21], 32'd32);
        check("S run#2 cycles",  dut.u_core.rf[22], 32'd20);   // K+4+8
        check("S core reads C1", dut.u_core.rf[23], accm[0]);
        ew = {gold_pp(accm[12],6,1'b1), gold_pp(accm[8],6,1'b1), gold_pp(accm[4],6,1'b1), gold_pp(accm[0],6,1'b1)};
        check("S core reads C2", dut.u_core.rf[24], ew);

        $display("tb_core: %0d checks, %0d errors", checks, errors);
        if (errors == 0) $display("tb_core: PASS"); else $display("tb_core: FAIL");
        $finish;
    end

    initial begin #200000000; $display("tb_core: GLOBAL TIMEOUT"); $finish; end
endmodule