// dsd8_top.v -- system top level
// Owner: shared (whole team integrates this together)
// Spec: Section 5.1. Port list is FROZEN -- do not rename or resize.

module dsd8_top #(
    parameter IMAGE = "program.hex"
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [7:0] switches,
    input  wire [4:0] buttons,
    output wire [7:0] leds,
    output wire [6:0] seg,
    output wire [3:0] an,
    output wire       halted
);

    wire [8:0] imem_addr;
    wire [15:0] imem_data;
    wire [7:0] io_port;
    wire [7:0] io_wdata;
    wire [7:0] io_rdata;
    wire [7:0] seg_value;
    wire [7:0] seg_enable;
    wire [7:0] fpu_rdata;
    wire fpu_rd, fpu_wr;
    wire io_rd;
    wire io_wr;
    wire io_ready;
    wire retire;
    wire [8:0] retire_pc;
    wire [15:0] retire_ir;
    wire retire_rf_we;
    wire [2:0] retire_rf_addr;
    wire [7:0] retire_rf_data;
    wire retire_mem_we;
    wire [7:0] retire_mem_addr;
    wire [7:0] retire_mem_data;
    wire [3:0] retire_flags;

    dsd8_cpu cpu (
        .clk(clk),
        .rst_n(rst_n),
        .imem_addr(imem_addr),
        .imem_data(imem_data),
        .io_port(io_port),
        .io_wdata(io_wdata),
        .io_rdata(io_rdata),
        .io_rd(io_rd),
        .io_wr(io_wr),
        .io_ready(io_ready),
        .halted(halted),
        .retire(retire),
        .retire_pc(retire_pc),
        .retire_ir(retire_ir),
        .retire_rf_we(retire_rf_we),
        .retire_rf_addr(retire_rf_addr),
        .retire_rf_data(retire_rf_data),
        .retire_mem_we(retire_mem_we),
        .retire_mem_addr(retire_mem_addr),
        .retire_mem_data(retire_mem_data),
        .retire_flags(retire_flags)
    );

    instr_memory #(.IMAGE(IMAGE)) imem (
        .clk(clk),
        .addr(imem_addr),
        .data(imem_data)
    );

    io_bus bus (
        .clk(clk),
        .rst_n(rst_n),
        .io_port(io_port),
        .io_wdata(io_wdata),
        .io_rdata(io_rdata),
        .io_rd(io_rd),
        .io_wr(io_wr),
        .io_ready(io_ready),
        .switches(switches),
        .buttons(buttons),
        .leds(leds),
        .seg_value(seg_value),
        .seg_enable(seg_enable),
        .periph_port(),
        .periph_wdata(),
        .periph_rdata(8'h00),
        .periph_rd(),
        .periph_wr(),
        .periph_ready(1'b1)
        ,.fpu_rdata(fpu_rdata), .fpu_rd(fpu_rd), .fpu_wr(fpu_wr)
    );

    fpu_top fpu (
        .clk(clk), .rst_n(rst_n), .port(io_port), .wdata(io_wdata),
        .rdata(fpu_rdata), .rd(fpu_rd), .wr(fpu_wr), .ready()
    );

    assign seg = seg_value[6:0];
    assign an = seg_enable[3:0];

endmodule
