`timescale 1ns / 1ps

module comparator(
    input [31:0] in_a,
    input [31:0] in_b,
    input [2:0] funct3,
    output reg condition_met
);
    wire equal_operands = (in_a == in_b);
    wire signed_less    = ($signed(in_a) < $signed(in_b));
    wire unsigned_less  = (in_a < in_b);

    always @(*) begin
        case (funct3)
            3'b000: condition_met = equal_operands;   // BEQ
            3'b001: condition_met = !equal_operands;  // BNE
            3'b100: condition_met = signed_less;      // BLT
            3'b101: condition_met = !signed_less;     // BGE
            3'b110: condition_met = unsigned_less;    // BLTU
            3'b111: condition_met = !unsigned_less;   // BGEU
            default: condition_met = 1'b0;
        endcase
    end
endmodule
