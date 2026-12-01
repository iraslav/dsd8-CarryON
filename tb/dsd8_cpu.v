// dsd8_cpu.v -- the processor core: fetch, decode, execute, writeback
// Owner: shared (whole team integrates this together)
// Spec: Section 5.2. Port list is FROZEN -- tb_dsd8.v binds to these
// exact names to extract the execution trace (Section 8.3).
// This module connects the instruction decoder, control unit, program
// counter, register file, ALU, flags register, and data memory.
// Ordinary instructions use one instruction cycle and a combinational
// control unit.

module dsd8_cpu (
    input wire clk,
    input wire rst_n,
    output wire [8:0] imem_addr,
    input wire [15:0] imem_data,
    output wire [7:0] io_port,
    output wire [7:0] io_wdata,
    input wire [7:0] io_rdata,
    output wire io_rd,
    output wire io_wr,
    input wire io_ready,
    output wire halted,
    output wire retire,
    output wire [8:0] retire_pc,
    output wire [15:0] retire_ir,
    output wire retire_rf_we,
    output wire [2:0] retire_rf_addr,
    output wire [7:0] retire_rf_data,
    output wire retire_mem_we,
    output wire [7:0] retire_mem_addr,
    output wire [7:0] retire_mem_data,
    output wire [3:0] retire_flags
);

    wire [3:0] opcode;
    wire [2:0] rd, rs1, rs2, cond;
    wire [7:0] imm8, port;
    wire [8:0] addr9;
    wire dir_bit;

    wire [8:0] pc;
    reg pc_en;
    wire pc_load;
    reg rf_we, flags_we;
    wire mem_we;
    wire [1:0] wb_sel;
    // The CPU owns these timing registers to preserve the baseline cycles.
    // This keeps FPU sampling stable and lets the HLT trace appear on time.
    reg io_pending_r, halt_pending_r, halted_r;
    reg retire_r;

    wire [7:0] rf_rd1, rf_rd2;
    wire [7:0] rf_wdata;
    wire [2:0] rf_ra2;
    wire [7:0] mem_rdata;
    wire [7:0] alu_result;
    wire alu_z, alu_n, alu_c, alu_v;
    wire [3:0] flags;
    reg [7:0] wb_data;
    wire [2:0] cu_cond;
    wire cu_rf_we, cu_flags_we, cu_halted;
    wire cu_io_rd, cu_io_wr;

    reg [8:0] retire_pc_r;
    reg [15:0] retire_ir_r;
    reg retire_rf_we_r;
    reg [2:0] retire_rf_addr_r;
    reg [7:0] retire_rf_data_r;
    reg retire_mem_we_r;
    reg [7:0] retire_mem_addr_r;
    reg [7:0] retire_mem_data_r;
    reg [3:0] retire_flags_r;

    instr_decoder decoder (
        .instr(imem_data),
        .opcode(opcode),
        .rd(rd),
        .rs1(rs1),
        .rs2(rs2),
        .imm8(imm8),
        .addr9(addr9),
        .cond(cond),
        .port(port),
        .io_dir(dir_bit)
    );

    // R18 uses rd for ST and OUT, and rs2 for every other instruction.
    assign rf_ra2 = (opcode == 4'h3 || (opcode == 4'hE && dir_bit)) ? rd : rs2;
    // The direction bit is instr[8]. Map it to cond because the frozen
    // control unit ports have no direction input.
    assign cu_cond = (opcode == 4'hE) ? {2'b00, dir_bit} : cond;

    // The CPU owns sequence timing, so controller pc_en and retire are unused.
    control_unit control (
        .clk(clk),
        .rst_n(rst_n),
        .opcode(opcode),
        .cond(cu_cond),
        .flags(flags),
        .io_ready(io_ready),
        .pc_en(),
        .pc_load(pc_load),
        .rf_we(cu_rf_we),
        .mem_we(mem_we),
        .io_rd(cu_io_rd),
        .io_wr(cu_io_wr),
        .flags_we(cu_flags_we),
        .wb_sel(wb_sel),
        .halted(cu_halted),
        .retire()
    );

    // R11 and R19: IO requests stay active until io_ready. While waiting,
    // architectural state does not change.
    always @(*) begin
        pc_en = 1'b0;
        rf_we = 1'b0;
        flags_we = 1'b0;

        if (rst_n && !halted_r && !halt_pending_r) begin
            if (io_pending_r) begin
                if (io_ready) begin
                    pc_en = 1'b1;
                    if (!dir_bit) begin
                        rf_we = cu_rf_we;
                    end
                end
            end else begin
                case (opcode)
                    4'h1: begin
                        pc_en = 1'b1;
                        rf_we = cu_rf_we;
                    end
                    4'h2: begin
                        pc_en = 1'b1;
                        rf_we = cu_rf_we;
                    end
                    4'h3: begin
                        pc_en = 1'b1;
                    end
                    4'h4, 4'h5, 4'h6, 4'h7, 4'h8, 4'h9, 4'hA: begin
                        pc_en = 1'b1;
                        rf_we = cu_rf_we;
                        flags_we = cu_flags_we;
                    end
                    4'hB: begin
                        pc_en = 1'b1;
                        flags_we = cu_flags_we;
                    end
                    4'hC: begin
                        pc_en = 1'b1;
                    end
                    4'hD: begin
                        pc_en = 1'b1;
                    end
                    4'hE: begin
                    end
                    4'hF: begin
                    end
                    default: pc_en = 1'b1;
                endcase
            end
        end
    end

    prog_counter pc_unit (
        .clk(clk),
        .rst_n(rst_n),
        .pc_en(pc_en),
        .pc_load(pc_load),
        .branch_addr(addr9),
        .pc(pc)
    );

    register_file registers (
        .clk(clk),
        .rst_n(rst_n),
        .ra1(rs1),
        .ra2(rf_ra2),
        .rd1(rf_rd1),
        .rd2(rf_rd2),
        .we(rf_we),
        .wa(rd),
        .wd(rf_wdata)
    );

    alu integer_alu (
        .a(rf_rd1),
        .b(rf_rd2),
        .op(opcode),
        .result(alu_result),
        .flag_z(alu_z),
        .flag_n(alu_n),
        .flag_c(alu_c),
        .flag_v(alu_v)
    );

    flags_reg flags_unit (
        .clk(clk),
        .rst_n(rst_n),
        .flags_we(flags_we),
        .flags_in({alu_z, alu_n, alu_c, alu_v}),
        .flags_out(flags)
    );

    data_memory memory (
        .clk(clk),
        .addr(rf_rd1),
        .we(mem_we),
        .wdata(rf_rd2),
        .rdata(mem_rdata)
    );

    always @(*) begin
        case (wb_sel)
            2'b00: wb_data = alu_result;
            2'b01: wb_data = mem_rdata;
            2'b10: wb_data = imm8;
            2'b11: wb_data = io_rdata;
            default: wb_data = 8'h00;
        endcase
    end

    assign rf_wdata = wb_data;
    assign imem_addr = pc;
    assign io_port = port;
    assign io_wdata = rf_rd2;
    assign io_rd = rst_n && io_pending_r && !halted_r && !halt_pending_r && cu_io_rd;
    assign io_wr = rst_n && io_pending_r && !halted_r && !halt_pending_r && cu_io_wr;
    assign halted = halted_r;
    assign retire = retire_r;
    assign retire_pc = retire_pc_r;
    assign retire_ir = retire_ir_r;
    assign retire_rf_we = retire_rf_we_r;
    assign retire_rf_addr = retire_rf_addr_r;
    assign retire_rf_data = retire_rf_data_r;
    assign retire_mem_we = retire_mem_we_r;
    assign retire_mem_addr = retire_mem_addr_r;
    assign retire_mem_data = retire_mem_data_r;
    assign retire_flags = retire_flags_r;

    // Capture the trace with each architectural update. R23 requires trace
    // fields 5, 6, 8, and 9 to be zero when their write enable is low.
    // Trace flags show the values produced by the retiring instruction.
    always @(posedge clk) begin
        if (!rst_n) begin
            io_pending_r <= 1'b0;
            halt_pending_r <= 1'b0;
            halted_r <= 1'b0;
            retire_r <= 1'b0;
            retire_pc_r <= 9'h000;
            retire_ir_r <= 16'h0000;
            retire_rf_we_r <= 1'b0;
            retire_rf_addr_r <= 3'b000;
            retire_rf_data_r <= 8'h00;
            retire_mem_we_r <= 1'b0;
            retire_mem_addr_r <= 8'h00;
            retire_mem_data_r <= 8'h00;
            retire_flags_r <= 4'b0000;
        end else begin
            retire_r <= 1'b0;
            halted_r <= halt_pending_r;

            if (!halted_r && !halt_pending_r && io_pending_r) begin
                if (io_ready) begin
                    io_pending_r <= 1'b0;
                    retire_r <= 1'b1;
                    retire_pc_r <= pc;
                    retire_ir_r <= imem_data;
                    retire_rf_we_r <= rf_we;
                    retire_rf_addr_r <= rf_we ? rd : 3'b000;
                    retire_rf_data_r <= rf_we ? rf_wdata : 8'h00;
                    retire_mem_we_r <= 1'b0;
                    retire_mem_addr_r <= 8'h00;
                    retire_mem_data_r <= 8'h00;
                    retire_flags_r <= flags;
                end
            end else if (!halted_r && !halt_pending_r) begin
                if (opcode == 4'hE) begin
                    io_pending_r <= 1'b1;
                end else begin
                    retire_r <= 1'b1;
                    retire_pc_r <= pc;
                    retire_ir_r <= imem_data;
                    retire_rf_we_r <= rf_we;
                    retire_rf_addr_r <= rf_we ? rd : 3'b000;
                    retire_rf_data_r <= rf_we ? rf_wdata : 8'h00;
                    retire_mem_we_r <= mem_we;
                    retire_mem_addr_r <= mem_we ? rf_rd1 : 8'h00;
                    retire_mem_data_r <= mem_we ? rf_rd2 : 8'h00;
                    retire_flags_r <= flags_we ? {alu_z, alu_n, alu_c, alu_v} : flags;
                    // R8, R9, and R22: PC holds here, HLT retires before
                    // halted rises, then halted stays high until reset.
                    if (cu_halted)
                        halt_pending_r <= 1'b1;
                end
            end
        end
    end

endmodule
