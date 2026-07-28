// =============================================================================
// 4-bit RISC-V-style Single-Cycle Processor  (v2 - comprehensive test build)
// =============================================================================
// INSTRUCTION ENCODING (10-bit custom ISA, RISC-V-inspired)
//
//  Registers : R0-R3 (2-bit address), R0 hardwired to 0 (like RISC-V x0)
//  Data width: 4 bits
//  IMEM      : 16 x 10-bit ROM  (4-bit PC → 16 addressable locations)
//
//  opcode[9:8] | Format  | Operation
//  ────────────┼─────────┼──────────────────────────────────────
//     00        | R-type  | ADD/SUB/AND/OR
//     01        | I-type  | ADDI
//     10        | B-type  | BEQ
//     11        | -       | HALT
//
//  R-type : [9:8]=00 | [7:6]=funct | [5:4]=rd | [3:2]=rs1 | [1:0]=rs2
//           funct  00=ADD  01=SUB  10=AND  11=OR
//
//  I-type : [9:8]=01 | [7:6]=rd | [5:4]=rs1 | [3:0]=imm4 (unsigned)
//
//  B-type : [9:8]=10 | [7:6]=rs1 | [5:4]=rs2 | [3:0]=imm4
//           branch_target = PC+1+imm4  (taken when rs1==rs2)
//
//  HALT   : [9:8]=11  (PC freezes, halt flag raised)
// =============================================================================

// ---------------------------------------------------------------------------
// 1. Program Counter
// ---------------------------------------------------------------------------
module program_counter (
    input  wire       clk,
    input  wire       reset,
    input  wire       halt,
    input  wire [3:0] pc_next,
    output reg  [3:0] pc
);
    always @(posedge clk or posedge reset) begin
        if (reset) pc <= 4'd0;
        else if (!halt) pc <= pc_next;
    end
endmodule

// ---------------------------------------------------------------------------
// 2. Instruction Memory - 16 × 10-bit ROM
//    Comprehensive test program (16 instructions covering all ISA features)
// ---------------------------------------------------------------------------
module instruction_memory (
    input  wire [3:0] addr,
    output wire [9:0] instr
);
    reg [9:0] imem [0:15];

    initial begin
        //  addr  binary       description
        imem[0]  = 10'b0100000101; // ADDI R0,R0,#5   → R0 stays 0 (hardwired-zero test)
        imem[1]  = 10'b0101000011; // ADDI R1,R0,#3   → R1=3
        imem[2]  = 10'b0110000010; // ADDI R2,R0,#2   → R2=2
        imem[3]  = 10'b0000110110; // ADD  R3,R1,R2   → R3=5
        imem[4]  = 10'b0001110110; // SUB  R3,R1,R2   → R3=1
        imem[5]  = 10'b0010110110; // AND  R3,R1,R2   → R3=2  (0011 & 0010 = 0010)
        imem[6]  = 10'b0011110110; // OR   R3,R1,R2   → R3=3  (0011 | 0010 = 0011)
        imem[7]  = 10'b1001100001; // BEQ  R1,R2,#1   → NOT taken (3≠2), PC→8
        imem[8]  = 10'b0110000011; // ADDI R2,R0,#3   → R2=3  (now R1==R2)
        imem[9]  = 10'b1001100001; // BEQ  R1,R2,#1   → TAKEN (3==3), PC→11
        imem[10] = 10'b0111000111; // ADDI R3,R0,#7   → MUST BE SKIPPED by branch
        imem[11] = 10'b0101001111; // ADDI R1,R0,#15  → R1=15 (overflow test setup)
        imem[12] = 10'b0110000001; // ADDI R2,R0,#1   → R2=1  (overflow test setup)
        imem[13] = 10'b0000110110; // ADD  R3,R1,R2   → R3=0, overflow=1 (15+1=16→0)
        imem[14] = 10'b1100000000; // HALT
        imem[15] = 10'b1100000000; // HALT (safety)
    end

    assign instr = imem[addr];
endmodule

// ---------------------------------------------------------------------------
// 3. Register File - 4 × 4-bit, R0 hardwired to 0
// ---------------------------------------------------------------------------
module register_file (
    input  wire       clk,
    input  wire       reset,
    input  wire       reg_write,
    input  wire [1:0] rs1_addr,
    input  wire [1:0] rs2_addr,
    input  wire [1:0] rd_addr,
    input  wire [3:0] wr_data,
    output wire [3:0] rs1_data,
    output wire [3:0] rs2_data
);
    reg [3:0] regs [0:3];
    integer i;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            for (i = 0; i < 4; i = i+1) regs[i] <= 4'd0;
        end else if (reg_write && rd_addr != 2'b00) begin
            regs[rd_addr] <= wr_data;   // R0 is never written
        end
    end

    // Combinational read; R0 always returns 0
    assign rs1_data = (rs1_addr == 2'b00) ? 4'd0 : regs[rs1_addr];
    assign rs2_data = (rs2_addr == 2'b00) ? 4'd0 : regs[rs2_addr];
endmodule

// ---------------------------------------------------------------------------
// 4. 4-bit ALU
// ---------------------------------------------------------------------------
module alu4bit (
    input  wire [3:0] a,
    input  wire [3:0] b,
    input  wire [1:0] alu_ctrl,   // 00=ADD 01=SUB 10=AND 11=OR
    output reg  [3:0] result,
    output wire        zero,
    output reg         overflow
);
    always @(*) begin
        overflow = 1'b0;
        case (alu_ctrl)
            2'b00: {overflow, result} = {1'b0, a} + {1'b0, b}; // ADD
            2'b01: {overflow, result} = {1'b0, a} - {1'b0, b}; // SUB
            2'b10: result = a & b;                               // AND
            2'b11: result = a | b;                               // OR
            default: result = 4'd0;
        endcase
    end

    assign zero = (result == 4'd0);
endmodule

// ---------------------------------------------------------------------------
// 5. Control Unit
// ---------------------------------------------------------------------------
module control_unit (
    input  wire [9:0] instr,
    output reg         reg_write,
    output reg         branch,
    output reg         halt,
    output reg  [1:0]  alu_ctrl,
    output reg  [1:0]  rd_addr,
    output reg  [1:0]  rs1_addr,
    output reg  [1:0]  rs2_addr,
    output reg  [3:0]  imm
);
    wire [1:0] opcode = instr[9:8];
    wire [1:0] funct  = instr[7:6];

    always @(*) begin
        // safe defaults
        {reg_write, branch, halt} = 3'b000;
        alu_ctrl = 2'b00;
        rd_addr  = 2'b00;
        rs1_addr = 2'b00;
        rs2_addr = 2'b00;
        imm      = 4'b0000;

        case (opcode)
            2'b00: begin                  // R-type
                reg_write = 1'b1;
                alu_ctrl  = funct;
                rd_addr   = instr[5:4];
                rs1_addr  = instr[3:2];
                rs2_addr  = instr[1:0];
            end
            2'b01: begin                  // I-type: ADDI
                reg_write = 1'b1;
                alu_ctrl  = 2'b00;        // always ADD
                rd_addr   = instr[7:6];
                rs1_addr  = instr[5:4];
                imm       = instr[3:0];
            end
            2'b10: begin                  // B-type: BEQ
                branch   = 1'b1;
                alu_ctrl = 2'b01;         // SUB → zero flag for equality
                rs1_addr = instr[7:6];
                rs2_addr = instr[5:4];
                imm      = instr[3:0];
            end
            2'b11: halt = 1'b1;           // HALT
        endcase
    end
endmodule

// ---------------------------------------------------------------------------
// 6. Top-level Datapath
// ---------------------------------------------------------------------------
module riscv4bit_top (
    input  wire clk,
    input  wire reset,
    // Observation ports
    output wire [3:0] pc_out,
    output wire [3:0] r0_out,
    output wire [3:0] r1_out,
    output wire [3:0] r2_out,
    output wire [3:0] r3_out,
    output wire        halt_out,
    output reg         overflow_out
);
    // ---- Internal wires ----
    wire [3:0] pc, pc_plus1, pc_next, branch_target;
    wire [9:0] instr;

    wire        reg_write, branch, halt;
    wire [1:0]  alu_ctrl, rd_addr, rs1_addr, rs2_addr;
    wire [3:0]  imm;

    wire [3:0]  rs1_data, rs2_data, alu_b_in, alu_result;
    wire         alu_zero, alu_overflow;

    // ---- PC ----
    program_counter PC_REG (
        .clk(clk), .reset(reset), .halt(halt),
        .pc_next(pc_next), .pc(pc)
    );

    assign pc_plus1     = pc + 4'd1;
    assign branch_target = pc_plus1 + imm;
    assign pc_next      = (branch && alu_zero) ? branch_target : pc_plus1;

    // ---- Instruction Memory ----
    instruction_memory IMEM (.addr(pc), .instr(instr));

    // ---- Control Unit ----
    control_unit CTRL (
        .instr(instr),
        .reg_write(reg_write), .branch(branch), .halt(halt),
        .alu_ctrl(alu_ctrl),
        .rd_addr(rd_addr), .rs1_addr(rs1_addr), .rs2_addr(rs2_addr),
        .imm(imm)
    );

    // ---- Register File ----
    register_file RF (
        .clk(clk), .reset(reset),
        .reg_write(reg_write),
        .rs1_addr(rs1_addr), .rs2_addr(rs2_addr), .rd_addr(rd_addr),
        .wr_data(alu_result),
        .rs1_data(rs1_data), .rs2_data(rs2_data)
    );

    // ALUSrc mux: I-type → immediate, R/B-type → rs2
    assign alu_b_in = (instr[9:8] == 2'b01) ? imm : rs2_data;

    // ---- ALU ----
    alu4bit ALU (
        .a(rs1_data), .b(alu_b_in), .alu_ctrl(alu_ctrl),
        .result(alu_result), .zero(alu_zero), .overflow(alu_overflow)
    );

    // ---- Output assignments ----
    assign pc_out       = pc;
    assign halt_out     = halt;
    // Register overflow so it holds its value after PC advances past the
    // instruction that caused it (purely combinational overflow_out would
    // drop to 0 on the very next cycle when a different instruction is fetched)
    always @(posedge clk or posedge reset) begin
        if (reset) overflow_out <= 1'b0;
        else        overflow_out <= alu_overflow;
    end
    assign r0_out       = 4'd0;            // R0 always 0
    assign r1_out       = RF.regs[1];
    assign r2_out       = RF.regs[2];
    assign r3_out       = RF.regs[3];

endmodule