`timescale 1ns / 1ps

module memory_stage(CLK, RST, MEM_ALU_VAL, MEM_DR,MEM_V, MEM_REG_WRITE,
    MEM_IS_LOAD,MEM_IS_STORE, MEM_STORE_VAL, MEM_FUNCT3, WB_V, WB_REG_WRITE, WB_DR, WB_VAL
    );
    input CLK, RST;
    
    //inputs from execute
    input [31:0] MEM_ALU_VAL;
    input [4:0] MEM_DR;
    input MEM_V, MEM_REG_WRITE;
    input MEM_IS_LOAD;
    input MEM_IS_STORE;
    input [31:0] MEM_STORE_VAL;
    input [2:0] MEM_FUNCT3;
    
    // outputs to wb
    output reg [31:0] WB_VAL;
    output reg [4:0] WB_DR;
    output reg WB_V, WB_REG_WRITE;
    
    //internals
    wire [31:0] mem_out, load_val;
    memory data_mem (.clk(CLK), .rst(RST), .cs(MEM_V && (MEM_IS_LOAD || MEM_IS_STORE)), .we(MEM_IS_STORE), .size_sel(MEM_FUNCT3[1:0]), .mar_addr(MEM_ALU_VAL), .din(MEM_STORE_VAL), .dout(mem_out));
    
    sign_ext sign_ext_mem(
        .ir(mem_out),
        .from_bus(1'b1),
        .isSigned(MEM_FUNCT3[2]),
        .data_size(MEM_FUNCT3[1:0]),
        .sext_out(load_val)
    );

     always @(posedge CLK) begin
        if (RST) begin
            WB_V <= 1'b0;
            WB_REG_WRITE <= 1'b0;
        end else begin
            WB_V <= MEM_V;
            WB_DR <= MEM_DR;
            WB_VAL <= MEM_IS_LOAD ? load_val : MEM_ALU_VAL;
            WB_REG_WRITE <= MEM_REG_WRITE;
        end
    end
        
endmodule
