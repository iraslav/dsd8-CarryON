// io_bus.v -- port address decode and the io_ready handshake
// Owner: member C -- this is YOUR module; you are individually examined
// Decodes standard ports and provides io_ready for active requests.
// R11, R19, R20 and R21 define the request handshake and port behavior.
// 0x00 is switches, 0x01 buttons, 0x02 LEDs, and 0x10 and 0x11 control
// the seven segment display.
// Ports 0x20 through 0x4F go to the peripheral bus. This includes UART
// at 0x20 through 0x22, timer at 0x30 and 0x31, and slow echo at 0x40.
// FPU add on ports are 0x50 through 0x57.
// Ready is low without a request. The reference peripheral returns zero
// for unmapped reads, discards unmapped writes, and completes slow echo
// within seven cycles, so no standard port waits forever.

module io_bus (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [7:0]  io_port,
    input  wire [7:0]  io_wdata,
    output wire [7:0]  io_rdata,
    input  wire        io_rd,
    input  wire        io_wr,
    output wire        io_ready,

    input  wire [7:0]  switches,
    input  wire [4:0]  buttons,
    output reg  [7:0]  leds,
    output reg  [7:0]  seg_value,
    output reg  [7:0]  seg_enable,

    output wire [7:0]  periph_port,
    output wire [7:0]  periph_wdata,
    input  wire [7:0]  periph_rdata,
    output wire        periph_rd,
    output wire        periph_wr,
    input  wire        periph_ready
    ,input wire [7:0]  fpu_rdata
    ,output wire        fpu_rd
    ,output wire        fpu_wr
);

    reg [7:0] io_rdata_r;
    reg       periph_rd_r;
    reg       periph_wr_r;

    always @(*) begin
        io_rdata_r = 8'h00;
        periph_rd_r = 1'b0;
        periph_wr_r = 1'b0;

        case (io_port)
            8'h00: begin
                if (io_rd) io_rdata_r = switches;
            end
            8'h01: begin
                if (io_rd) io_rdata_r = {3'b000, buttons};
            end
            8'h02: begin
            end
            8'h10: begin
            end
            8'h11: begin
            end
            8'h50, 8'h51, 8'h52, 8'h53, 8'h54, 8'h55, 8'h56, 8'h57: begin
                if (io_rd) io_rdata_r = fpu_rdata;
            end
            default: begin
                if ((io_port >= 8'h20) && (io_port < 8'h50) && (io_rd || io_wr)) begin
                    periph_rd_r = io_rd;
                    periph_wr_r = io_wr;
                    if (io_rd) io_rdata_r = periph_rdata;
                end
            end
        endcase
    end

    assign periph_port = io_port;
    assign periph_wdata = io_wdata;
    assign periph_rd = periph_rd_r;
    assign periph_wr = periph_wr_r;
    assign fpu_rd = io_rd && (io_port >= 8'h50) && (io_port <= 8'h57);
    assign fpu_wr = io_wr && (io_port >= 8'h50) && (io_port <= 8'h57);
    assign io_rdata = io_rdata_r;
    assign io_ready = (io_rd || io_wr)
        ? (((io_port >= 8'h20) && (io_port < 8'h50)) ? periph_ready : 1'b1)
        : 1'b0;

    always @(posedge clk) begin
        if (!rst_n) begin
            leds <= 8'h00;
            seg_value <= 8'h00;
            seg_enable <= 8'h00;
        end else begin
            if (io_wr && io_port == 8'h02) leds <= io_wdata;
            if (io_wr && io_port == 8'h10) seg_value <= io_wdata;
            if (io_wr && io_port == 8'h11) seg_enable <= io_wdata;
        end
    end

endmodule
