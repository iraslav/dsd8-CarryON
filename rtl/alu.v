// alu.v -- arithmetic, logic, shifts, and the four flag outputs
// Owner: member B -- this is YOUR module; you are individually examined
// on it at the oral defence, and it is the one Section 8.5 (R24-R25)
// requires a constrained-random self-checking testbench for.
// Spec: Section 5.7 and Section 2.3. ADD, SUB and CMP share one adder.
// Purely combinational; `op` is the instruction opcode directly (R15).
//
// This RTL implements the Section 2.3 flag definitions.

module alu (
    input  wire [7:0] a,
    input  wire [7:0] b,
    input  wire [3:0] op,     // instruction opcode: 0x4 ADD .. 0xB CMP
    output wire [7:0] result,
    output wire       flag_z,
    output wire       flag_n,
    output wire       flag_c,
    output wire       flag_v
);

    wire       is_sub = (op == 4'h5) || (op == 4'hB);
    wire [7:0] b_eff  = is_sub ? ~b : b;
    // R15 and Section 2.3.1: SUB and CMP use a + ~b + 1 on the shared
    // adder, so carry means no borrow. The ADD overflow formula also works
    // for SUB because ~b is its second adder operand.
    wire [8:0] sum    = {1'b0, a} + {1'b0, b_eff} + {8'b0, is_sub};

    reg [7:0] res;
    reg z, n, c, v;

    always @(*) begin
        res = 8'h00;
        z = 1'b0;
        n = 1'b0;
        c = 1'b0;
        v = 1'b0;

        case (op)
            4'h4, 4'h5, 4'hB: begin // ADD, SUB, CMP share one adder
                res = sum[7:0];
                c   = sum[8];
                z   = (res == 8'h00);
                n   = res[7];
                v   = (a[7] == b_eff[7]) && (res[7] != a[7]);
            end
            4'h6: begin // AND
                res = a & b;
                z = (res == 8'h00);
                n = res[7];
            end
            4'h7: begin // OR
                res = a | b;
                z = (res == 8'h00);
                n = res[7];
            end
            4'h8: begin // XOR
                res = a ^ b;
                z = (res == 8'h00);
                n = res[7];
            end
            4'h9: begin // SHL
                c = a[7];
                res = a << 1;
                z = (res == 8'h00);
                n = res[7];
            end
            4'hA: begin // SHR (logical)
                c = a[0];
                res = a >> 1;
                z = (res == 8'h00);
                n = res[7];
            end
            default: begin
                res = 8'h00;
            end
        endcase
    end

    assign result = res;
    assign flag_z = z;
    assign flag_n = n;
    assign flag_c = c;
    assign flag_v = v;

endmodule
