// Team add on outside the frozen processor spec. Programs reach it only
// through I/O ports; it adds no instruction to the CPU.
// Values use IEEE 754 binary16: bit 15 is sign, bits 14:10 are exponent,
// bits 9:0 are fraction, and the bias is 15. Normal values have a hidden
// leading one. Exponent zero has no hidden one and uses exponent minus 14
// for subnormals. Exponent 31 with zero fraction is infinity; nonzero
// fraction is NaN. NaNs become canonical quiet NaN and set invalid.
//
// Address  Access  Register
// 0x50     read/write  operand A low byte
// 0x51     read/write  operand A high byte
// 0x52     read/write  operand B low byte
// 0x53     read/write  operand B high byte
// 0x54     write       start in bit 0, operation in bits 2:1
// 0x55     read        busy bit 0, done bit 1, invalid bit 2,
//                      overflow bit 3, underflow bit 4, inexact bit 5
// 0x56     read        result low byte
// 0x57     read        result high byte
//
// Operations are add 00, subtract 01, multiply 10, and reserved 11.
// A start is accepted only while idle; writes while busy are ignored.
// An accepted start clears done and the exception flags. Result reads before
// done return the previous result. Software polls status bit 1 for done.
// Both arithmetic units are combinational and run together. Add handles
// codes 00 and 01; multiply handles code 10. The selected result and flags
// are committed after three clock cycles for either operation.
module fpu_top (
    input wire clk,
    input wire rst_n,
    input wire [7:0] port,
    input wire [7:0] wdata,
    output reg [7:0] rdata,
    input wire rd,
    input wire wr,
    output wire ready,
    output reg [15:0] operand_a,
    output reg [15:0] operand_b,
    output reg [15:0] result,
    output reg busy,
    output reg done,
    output reg invalid,
    output reg overflow,
    output reg underflow,
    output reg inexact
);
    wire [15:0] add_result, mul_result;
    wire add_invalid, add_overflow, add_underflow, add_inexact;
    wire mul_invalid, mul_overflow, mul_underflow, mul_inexact;
    reg [1:0] operation;
    reg [1:0] cycles;
    wire start = wr && port == 8'h54 && wdata[0] && !busy;

    // Both units see the stored operands; operation selects the committed output.
    fpu_add add_unit (
        .a(operand_a), .b(operand_b), .sub(operation == 2'b01),
        .result(add_result), .invalid(add_invalid), .overflow(add_overflow),
        .underflow(add_underflow), .inexact(add_inexact)
    );
    fpu_mul mul_unit (
        .a(operand_a), .b(operand_b), .result(mul_result),
        .invalid(mul_invalid), .overflow(mul_overflow),
        .underflow(mul_underflow), .inexact(mul_inexact)
    );

    assign ready = 1'b1;

    always @(*) begin
        rdata = 8'h00;
        case (port)
            8'h50: rdata = operand_a[7:0];
            8'h51: rdata = operand_a[15:8];
            8'h52: rdata = operand_b[7:0];
            8'h53: rdata = operand_b[15:8];
            8'h55: rdata = {2'b00, inexact, underflow, overflow, invalid, done, busy};
            8'h56: rdata = result[7:0];
            8'h57: rdata = result[15:8];
            default: rdata = 8'h00;
        endcase
    end

    // Reset is synchronous and active low; registers and flags reset to zero.
    always @(posedge clk) begin
        if (!rst_n) begin
            operand_a <= 0; operand_b <= 0; result <= 0; operation <= 0;
            busy <= 0; done <= 0; invalid <= 0; overflow <= 0;
            underflow <= 0; inexact <= 0; cycles <= 0;
        end else begin
            if (wr && !busy) begin
                case (port)
                    8'h50: operand_a[7:0] <= wdata;
                    8'h51: operand_a[15:8] <= wdata;
                    8'h52: operand_b[7:0] <= wdata;
                    8'h53: operand_b[15:8] <= wdata;
                    8'h54: begin
                        if (wdata[0]) begin
                            operation <= wdata[2:1];
                            busy <= 1'b1;
                            done <= 1'b0;
                            invalid <= 1'b0;
                            overflow <= 1'b0;
                            underflow <= 1'b0;
                            inexact <= 1'b0;
                            // Two countdown edges are followed by one commit edge.
                            // Busy therefore lasts three clock cycles after start.
                            // local05_fpu polls this timing, so changing it changes
                            // the program's behavior.
                            cycles <= 2'd2;
                        end
                    end
                    default: begin end
                endcase
            end else if (busy) begin
                if (cycles != 0) cycles <= cycles - 1'b1;
                else begin
                    // The operation code chooses which combinational result to store.
                    if (operation == 2'b11) begin
                        result <= 16'h7e00;
                        invalid <= 1'b1;
                        overflow <= 1'b0;
                        underflow <= 1'b0;
                        inexact <= 1'b0;
                    end else if (operation == 2'b10) begin
                        result <= mul_result;
                        invalid <= mul_invalid; overflow <= mul_overflow;
                        underflow <= mul_underflow; inexact <= mul_inexact;
                    end else begin
                        result <= add_result;
                        invalid <= add_invalid; overflow <= add_overflow;
                        underflow <= add_underflow; inexact <= add_inexact;
                    end
                    busy <= 1'b0;
                    done <= 1'b1;
                end
            end
        end
    end
endmodule
