// Binary16 addition and subtraction.
// Unpack, align significands, combine signed magnitudes, normalize, round
// to nearest even, then pack. Normal values use a hidden one; subnormals do not.
// Overflow returns signed infinity. Underflow packs a subnormal or zero.
// A zero magnitude is packed as positive zero.
module fpu_add (
    input wire [15:0] a,
    input wire [15:0] b,
    input wire sub,
    output reg [15:0] result,
    output reg invalid,
    output reg overflow,
    output reg underflow,
    output reg inexact
);
    integer ea, eb, ebase, diff, k, shift, exp_unbiased;
    integer sa, sb, ma, mb, va, vb, sum, mag, q, rem, half;
    reg sign_a, sign_b, sign_r;
    reg [4:0] exp_a, exp_b;
    reg [9:0] frac_a, frac_b;
    reg [10:0] sig;

    function integer rounded_right;
        input integer value;
        input integer amount;
        integer quotient, remainder, halfway;
        begin
            if (amount <= 0) rounded_right = value <<< (-amount);
            else if (amount >= 31) rounded_right = 0;
            else begin
                quotient = value >>> amount;
                // Remainder holds discarded bits; halfway is the guard threshold.
                // The quotient low bit breaks exact ties toward an even result.
                // There are no separate guard, round, or sticky fields.
                remainder = value & ((1 <<< amount) - 1);
                halfway = 1 <<< (amount - 1);
                if ((remainder > halfway) ||
                    ((remainder == halfway) && quotient[0]))
                    quotient = quotient + 1;
                rounded_right = quotient;
            end
        end
    endfunction

    function [15:0] pack_value;
        input integer value;
        input integer base;
        input reg sign;
        integer top, target, sh, frac, ef, rounded;
        begin
            // A zero magnitude returns positive zero regardless of sign.
            if (value == 0) pack_value = 16'h0000;
            else begin
                // Find the leading one and derive the unbiased result exponent.
                top = 0;
                while ((value >>> (top + 1)) != 0 && top < 30) top = top + 1;
                target = base + top;
                if (target >= -14) begin
                    sh = top - 10;
                    rounded = rounded_right(value, sh);
                    // A carry out of the retained significand raises the exponent.
                    if (rounded >= 2048) begin
                        rounded = rounded >>> 1;
                        target = target + 1;
                    end
                    if (target >= 16) begin
                        pack_value = {sign, 5'h1f, 10'h000};
                    end else begin
                        ef = target + 15;
                        // The leading one is implicit, so only the low ten bits remain.
                        pack_value = {sign, ef[4:0], rounded[9:0]};
                    end
                end else begin
                    // Scale to subnormal units of 2 to the power minus 24.
                    sh = base + 24;
                    frac = (sh >= 0) ? (value <<< sh) : rounded_right(value, -sh);
                    // Rounding can promote the largest subnormal to the smallest normal.
                    if (frac >= 1024)
                        pack_value = {sign, 5'h01, 10'h000};
                    else
                        pack_value = {sign, 5'h00, frac[9:0]};
                end
            end
        end
    endfunction

    function pack_inexact;
        input integer value;
        input integer base;
        integer top, target, sh;
        begin
            top = 0;
            while ((value >>> (top + 1)) != 0 && top < 30) top = top + 1;
            target = base + top;
            if (target >= -14) begin
                sh = top - 10;
                pack_inexact = (sh > 0) && ((value & ((1 <<< sh) - 1)) != 0);
            end else begin
                sh = base + 24;
                pack_inexact = (sh < 0) && ((value & ((1 <<< (-sh)) - 1)) != 0);
            end
        end
    endfunction

    always @(*) begin
        result = 16'h0000;
        invalid = 1'b0;
        overflow = 1'b0;
        underflow = 1'b0;
        inexact = 1'b0;
        // Subtraction flips B before the signs and magnitudes are combined.
        sign_a = a[15]; sign_b = b[15] ^ sub;
        exp_a = a[14:10]; exp_b = b[14:10];
        frac_a = a[9:0]; frac_b = b[9:0];

        // Unpack and handle NaNs and infinities before finite arithmetic.
        if ((exp_a == 31 && frac_a != 0) || (exp_b == 31 && frac_b != 0)) begin
            result = 16'h7e00; invalid = 1'b1;
        end else if (exp_a == 31 || exp_b == 31) begin
            if ((exp_a == 31 && exp_b == 31 && sign_a != sign_b)) begin
                result = 16'h7e00; invalid = 1'b1;
            end else result = (exp_a == 31) ? {sign_a,5'h1f,10'h0} : {sign_b,5'h1f,10'h0};
        end else if ((a[14:0] == 0) && (b[14:0] == 0)) begin
            result = 16'h0000;
        end else begin
            // Subnormals have no hidden one. Align both integer significands
            // to the smaller effective exponent without first rounding them.
            ea = (exp_a == 0) ? -14 : exp_a - 15;
            eb = (exp_b == 0) ? -14 : exp_b - 15;
            ma = (exp_a == 0) ? frac_a : 1024 + frac_a;
            mb = (exp_b == 0) ? frac_b : 1024 + frac_b;
            if (ea - eb > 20) begin
                result = {sign_a, exp_a, frac_a};
                inexact = (mb != 0);
            end else if (eb - ea > 20) begin
                result = {sign_b, exp_b, frac_b};
                inexact = (ma != 0);
            end else begin
                ebase = ((ea < eb) ? ea : eb) - 10;
                va = ma <<< (ea - 10 - ebase);
                vb = mb <<< (eb - 10 - ebase);
                // Signed integer addition also handles subtraction and cancellation.
                sum = sign_a ? -va : va;
                sum = sum + (sign_b ? -vb : vb);
                sign_r = (sum < 0);
                mag = sign_r ? -sum : sum;
                // Packing normalizes and rounds; the following flags describe that result.
                result = pack_value(mag, ebase, sign_r);
                inexact = pack_inexact(mag, ebase);
                if (result[14:10] == 31 && result[9:0] == 0) overflow = 1'b1;
                if (overflow) inexact = 1'b1;
                if (result[14:10] == 0 && mag != 0 && inexact) underflow = 1'b1;
            end
        end
    end
endmodule
