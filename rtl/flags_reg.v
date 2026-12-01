// flags_reg.v -- the architectural Z, N, C, V registers
// Owner: member B -- this is YOUR module; you are individually examined
// on it at the oral defence.
// Spec: Section 5.8. Port list is FROZEN. Updated only by the eight
// flag-setting instructions (Section 2.3.3): ADD, SUB, AND, OR, XOR,
// SHL, SHR, CMP. Every other instruction -- including LD -- leaves all
// four flags unchanged (that is a deliberate design decision in the
// spec, not an oversight; see the "LD does not set flags" callout).

module flags_reg (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       flags_we,     // only for the eight flag-setting instructions
    input  wire [3:0] flags_in,     // {Z,N,C,V} from the ALU
    output reg  [3:0] flags_out     // {Z,N,C,V} architectural state
);

    // R7 requires a synchronous active low reset with all flags cleared.
    always @(posedge clk) begin
        if (!rst_n) begin
            flags_out <= 4'b0000;
        end else if (flags_we) begin
            flags_out <= flags_in;
        end
    end

endmodule
