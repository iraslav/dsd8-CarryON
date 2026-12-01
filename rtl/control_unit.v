// Decodes the opcode, condition and flags into the control outputs.
// Outputs are combinational because the frozen tb_control_unit checks
// them without waiting for a clock edge. A clocked FSM left 13 of 14
// unit benches passing.
// R3: flags_we is set only for ADD, SUB, AND, OR, XOR, SHL, SHR and CMP.
// R17: pc_load is set for JMP and only for a taken branch from Section 3.3.
// Section 6.2 keeps rf_we low for CMP, ST and OUT.
// There is no IO direction input. dsd8_cpu maps instruction bit 8 into
// cond for IN and OUT.
// dsd8_cpu does not use pc_en or retire. It owns io_pending, halt_pending
// and the retire registers to preserve baseline cycle timing for
// local05_fpu and the HLT trace.

module control_unit (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [3:0] opcode,
    input  wire [2:0] cond,
    input  wire [3:0] flags,      // {Z,N,C,V}
    input  wire       io_ready,
    output reg        pc_en,
    output reg        pc_load,
    output reg        rf_we,
    output reg        mem_we,
    output reg        io_rd,
    output reg        io_wr,
    output reg        flags_we,
    output reg  [1:0] wb_sel,     // 0=ALU 1=DMEM 2=imm8 3=io_rdata
    output reg        halted,
    output reg        retire
);

    reg take_branch;
    reg io_wait;

    always @(*) begin
        take_branch = 1'b0;
        case (cond)
            3'b000: take_branch = (flags[3] == 1'b1); // BEQ -> Z
            3'b001: take_branch = (flags[3] == 1'b0); // BNE -> !Z
            3'b010: take_branch = (flags[1] == 1'b1); // BCS -> C
            3'b011: take_branch = (flags[1] == 1'b0); // BCC -> !C
            3'b100: take_branch = (flags[2] == 1'b1); // BMI -> N
            3'b101: take_branch = (flags[2] == 1'b0); // BPL -> !N
            3'b110: take_branch = (flags[0] == 1'b1); // BVS -> V
            3'b111: take_branch = (flags[0] == 1'b0); // BVC -> !V
            default: take_branch = 1'b0;
        endcase
    end

    always @(*) begin
        pc_en = 1'b0;
        pc_load = 1'b0;
        rf_we = 1'b0;
        mem_we = 1'b0;
        io_rd = 1'b0;
        io_wr = 1'b0;
        flags_we = 1'b0;
        wb_sel = 2'b00;
        halted = 1'b0;
        retire = 1'b0;
        io_wait = 1'b0;

        if (rst_n) begin
            io_rd = (opcode == 4'hE && cond == 3'b000);
            io_wr = (opcode == 4'hE && cond == 3'b001);
            io_wait = (opcode == 4'hE && !io_ready);
            pc_en = !io_wait && (opcode != 4'hF);
            pc_load = (opcode == 4'hC) || ((opcode == 4'hD) && take_branch);
            rf_we = (opcode == 4'h1) || (opcode == 4'h2) ||
                    (opcode >= 4'h4 && opcode <= 4'hA) ||
                    (opcode == 4'hE && cond == 3'b000 && io_ready);
            mem_we = (opcode == 4'h3);
            flags_we = (opcode >= 4'h4 && opcode <= 4'hB);
            wb_sel = (opcode == 4'h2) ? 2'b01 :
                     ((opcode == 4'h1) ? 2'b10 :
                     ((opcode == 4'hE && cond == 3'b000) ? 2'b11 : 2'b00));
            halted = (opcode == 4'hF);
            retire = !io_wait;
        end
    end

endmodule
