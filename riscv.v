// =========================================================
// instruction_memory  (UPDATED: fills unused memory with NOP)
// =========================================================
module instruction_memory(
    input  [31:0] pc,
    output [31:0] instruction
);

    reg [31:0] memory [0:255];
    integer i;

    initial
    begin
        // Fill entire memory with NOP first, so PC running past
        // the end of the program never fetches garbage/X values
        for(i = 0; i < 256; i = i + 1)
            memory[i] = 32'h00000013; // NOP (ADDI x0,x0,0)

        // ADDI x1,x0,10
        memory[0] = 32'h00A00093;
        // ADDI x2,x0,20
        memory[1] = 32'h01400113;
        // ADD x3,x1,x2
        memory[2] = 32'h002081B3;
        // SUB x4,x2,x1
        memory[3] = 32'h40110233;
        // AND x5,x1,x2
        memory[4] = 32'h0020F2B3;
        // OR x6,x1,x2
        memory[5] = 32'h0020E333;
        // XOR x7,x1,x2
        memory[6] = 32'h0020C3B3;
        // NOP
        memory[7] = 32'h00000013;
    end

    assign instruction = memory[pc[9:2]];

endmodule