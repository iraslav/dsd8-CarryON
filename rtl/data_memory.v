// data_memory.v -- 256 x 8 read/write memory
// Owner: member C -- this is YOUR module; you are individually examined
// 256 byte memory with combinational read and clocked write.
// R5 and R16 define its size and reset behavior. The initial block
// clears all bytes at simulation start. There is no rst_n port, so the
// array is not cleared by rst_n.

module data_memory (
    input  wire       clk,
    input  wire [7:0] addr,
    input  wire       we,
    input  wire [7:0] wdata,
    output wire [7:0] rdata     // combinational read
);

    reg [7:0] mem [0:255];
    integer i;

    initial begin
        for (i = 0; i < 256; i = i + 1) begin
            mem[i] = 8'h00;
        end
    end

    always @(posedge clk) begin
        if (we) begin
            mem[addr] <= wdata;
        end
    end

    assign rdata = mem[addr];

endmodule
