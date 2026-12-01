// Binary16 multiplication.
// Unpack, multiply significands, add exponents and subtract the two hidden
// bit scales, normalize, round to nearest even, then pack.
// Overflow returns signed infinity. Underflow packs a subnormal or zero.
// A zero result keeps the XOR of the operand signs.
module fpu_mul (
    input wire [15:0] a,
    input wire [15:0] b,
    output reg [15:0] result,
    output reg invalid,
    output reg overflow,
    output reg underflow,
    output reg inexact
);
    integer ea, eb, base, ma, mb, product;
    reg sign_r;
    reg [4:0] exp_a, exp_b;
    reg [9:0] frac_a, frac_b;

    function integer rounded_right;
        input integer value;
        input integer amount;
        integer quotient, remainder, halfway;
        begin
            quotient = (amount >= 31) ? 0 : value >>> amount;
            // Remainder holds discarded bits; halfway is the guard threshold.
            // The quotient low bit breaks exact ties toward an even result.
            // There are no separate guard, round, or sticky fields.
            remainder = (amount >= 31) ? value : value & ((1 <<< amount) - 1);
            halfway = (amount > 0 && amount < 31) ? 1 <<< (amount - 1) : 0;
            if ((amount > 0) && ((remainder > halfway) ||
                ((remainder == halfway) && quotient[0]))) quotient = quotient + 1;
            rounded_right = quotient;
        end
    endfunction

    function [15:0] pack_value;
        input integer value;
        input integer value_base;
        input reg sign;
        integer top, target, sh, frac, ef, rounded;
        begin
            // Find the leading one and derive the unbiased result exponent.
            top = 0;
            while ((value >>> (top + 1)) != 0 && top < 30) top = top + 1;
            target = value_base + top;
            if (target >= -14) begin
                sh = top - 10;
                rounded = (sh > 0) ? rounded_right(value, sh) : value <<< (-sh);
                // A carry out of the retained significand raises the exponent.
                if (rounded >= 2048) begin rounded = rounded >>> 1; target = target + 1; end
                if (target >= 16) pack_value = {sign,5'h1f,10'h0};
                // The leading one is implicit, so only the low ten bits remain.
                else begin ef = target + 15; pack_value = {sign,ef[4:0],rounded[9:0]}; end
            end else begin
                // Scale to subnormal units of 2 to the power minus 24.
                sh = value_base + 24;
                frac = (sh >= 0) ? value <<< sh : rounded_right(value, -sh);
                // Rounding can promote the largest subnormal to the smallest normal.
                if (frac >= 1024) pack_value = {sign,5'h01,10'h0};
                else pack_value = {sign,5'h00,frac[9:0]};
            end
        end
    endfunction

    function pack_inexact;
        input integer value;
        input integer value_base;
        integer top, target, sh;
        begin
            top = 0;
            while ((value >>> (top + 1)) != 0 && top < 30) top = top + 1;
            target = value_base + top;
            if (target >= -14) begin
                sh = top - 10;
                pack_inexact = (sh > 0) && ((value & ((1 <<< sh) - 1)) != 0);
            end else begin
                sh = value_base + 24;
                pack_inexact = (sh < 0) && ((value & ((1 <<< (-sh)) - 1)) != 0);
            end
        end
    endfunction

    always @(*) begin
        result = 0; invalid = 0; overflow = 0; underflow = 0; inexact = 0;
        exp_a = a[14:10]; exp_b = b[14:10]; frac_a = a[9:0]; frac_b = b[9:0];
        sign_r = a[15] ^ b[15];
        // Handle NaNs, infinity times zero, infinities, and zeros first.
        if ((exp_a == 31 && frac_a != 0) || (exp_b == 31 && frac_b != 0)) begin
            result = 16'h7e00; invalid = 1;
        end else if ((exp_a == 31 && b[14:0] == 0) || (exp_b == 31 && a[14:0] == 0)) begin
            result = 16'h7e00; invalid = 1;
        end else if (exp_a == 31 || exp_b == 31) begin
            result = {sign_r,5'h1f,10'h0};
        end else if ((a[14:0] == 0) || (b[14:0] == 0)) begin
            result = {sign_r,15'h0};
        end else begin
            // Subnormals have no hidden one. The integer product has 11 by 11
            // significand bits; base accounts for both stored scales.
            ea = (exp_a == 0) ? -14 : exp_a - 15;
            eb = (exp_b == 0) ? -14 : exp_b - 15;
            ma = (exp_a == 0) ? frac_a : 1024 + frac_a;
            mb = (exp_b == 0) ? frac_b : 1024 + frac_b;
            product = ma * mb;
            base = ea + eb - 20;
            // Packing normalizes and rounds; the following flags describe that result.
            result = pack_value(product, base, sign_r);
            inexact = pack_inexact(product, base);
            if (result[14:10] == 31 && result[9:0] == 0) overflow = 1;
            if (overflow) inexact = 1;
            if (result[14:10] == 0 && inexact) underflow = 1;
        end
    end
endmodule
