// =============================================================================
// Comprehensive Self-Checking Testbench - 4-bit RISC-V-style Processor
// =============================================================================
// Tests covered (9 total):
//   T1 : Reset initialisation       - all registers = 0, PC = 0
//   T2 : R0 hardwired zero          - ADDI R0,R0,#5 must not change R0
//   T3 : ADDI (I-type)              - R1=3, R2=2 via ADDI
//   T4 : ADD  (R-type)              - R3 = R1+R2 = 5
//   T5 : SUB  (R-type)              - R3 = R1-R2 = 1
//   T6 : AND  (R-type)              - R3 = R1&R2 = 2
//   T7 : OR   (R-type)              - R3 = R1|R2 = 3
//   T8 : BEQ not taken              - PC advances normally when rs1 != rs2
//   T9 : BEQ taken + skip proof     - PC jumps, addr10 (R3=7) is skipped
//   T10: Overflow detection         - 15+1 wraps to 0, overflow flag = 1
//   T11: HALT                       - PC freezes, halt flag asserted
// =============================================================================
`timescale 1ns / 1ps

module riscv4bit_tb;

    // ── DUT signals ──────────────────────────────────────────────────────────
    reg  clk, reset;
    wire [3:0] pc;
    wire [3:0] r0, r1, r2, r3;
    wire        halt, overflow;

    // ── Scoreboard ───────────────────────────────────────────────────────────
    integer pass_count, fail_count;

    // ── DUT ──────────────────────────────────────────────────────────────────
    riscv4bit_top DUT (
        .clk(clk), .reset(reset),
        .pc_out(pc),
        .r0_out(r0), .r1_out(r1), .r2_out(r2), .r3_out(r3),
        .halt_out(halt),
        .overflow_out(overflow)
    );

    // ── Clock: 10 ns period ──────────────────────────────────────────────────
    initial clk = 0;
    always  #5 clk = ~clk;

    // ── VCD dump for GTKWave ─────────────────────────────────────────────────
    initial begin
        $dumpfile("riscv4bit_tb.vcd");
        $dumpvars(0, riscv4bit_tb);
    end

    // ────────────────────────────────────────────────────────────────────────
    // Check task - compares actual vs expected, prints PASS / FAIL with context
    // ────────────────────────────────────────────────────────────────────────
    task automatic chk;
        input [200*8-1:0] label;
        input [3:0]       actual;
        input [3:0]       expected;
        begin
            if (actual === expected) begin
                $display("   %-52s  PASS  (got %0d)", label, actual);
                pass_count = pass_count + 1;
            end else begin
                $display("   %-52s  FAIL  (got %0d, expected %0d)",
                          label, actual, expected);
                fail_count = fail_count + 1;
            end
        end
    endtask

    // ── Banner helper ────────────────────────────────────────────────────────
    task print_banner;
        input [200*8-1:0] s;
        begin
            $display("");
            $display("┌─────────────────────────────────────────────────────────────┐");
            $display("│  %0s", s);
            $display("└─────────────────────────────────────────────────────────────┘");
        end
    endtask

    // ── Cycle trace (fires every rising edge after reset released) ───────────
    integer cycle_num;
    always @(posedge clk) begin
        if (!reset) begin
            cycle_num = cycle_num + 1;
            $display("  [Cyc%02d] PC=%-2d  R0=%-2d R1=%-2d R2=%-2d R3=%-2d  halt=%b ovf=%b",
                      cycle_num, pc, r0, r1, r2, r3, halt, overflow);
        end
    end

    // ════════════════════════════════════════════════════════════════════════
    // MAIN TEST SEQUENCE
    // ════════════════════════════════════════════════════════════════════════
    initial begin
        $display("");
        $display("╔═════════════════════════════════════════════════════════════╗");
        $display("║   4-bit RISC-V-style Processor - Comprehensive Testbench   ║");
        $display("╚═════════════════════════════════════════════════════════════╝");

        pass_count = 0;
        fail_count = 0;
        cycle_num  = 0;

        // ─────────────────────────────────────────────────
        // T1: Reset
        // ─────────────────────────────────────────────────
        print_banner("T1: Reset initialisation");
        reset = 1;
        @(posedge clk); @(posedge clk);   // hold reset 2 cycles
        #1;
        chk("PC  after reset == 0", pc, 4'd0);
        chk("R0  after reset == 0", r0, 4'd0);
        chk("R1  after reset == 0", r1, 4'd0);
        chk("R2  after reset == 0", r2, 4'd0);
        chk("R3  after reset == 0", r3, 4'd0);
        chk("halt after reset == 0", {3'b000, halt}, 4'd0);

        $display("");
        $display("  Releasing reset - cycle trace begins:");
        $display("  ──────────────────────────────────────────────────────────");
        reset = 0;

        // ─────────────────────────────────────────────────
        // Cycle 1:  ADDI R0, R0, #5  → R0 must remain 0
        // ─────────────────────────────────────────────────
        @(posedge clk); #1;
        print_banner("T2: R0 hardwired zero  (ADDI R0,R0,#5 - R0 must stay 0)");
        chk("R0 == 0  (write to R0 silently discarded)", r0, 4'd0);
        chk("PC advanced to 1", pc, 4'd1);

        // ─────────────────────────────────────────────────
        // Cycle 2:  ADDI R1, R0, #3  → R1 = 3
        // Cycle 3:  ADDI R2, R0, #2  → R2 = 2
        // ─────────────────────────────────────────────────
        @(posedge clk); #1;
        print_banner("T3a: ADDI  - R1 = R0 + 3 = 3");
        chk("R1 == 3", r1, 4'd3);
        chk("PC advanced to 2", pc, 4'd2);

        @(posedge clk); #1;
        print_banner("T3b: ADDI  - R2 = R0 + 2 = 2");
        chk("R2 == 2", r2, 4'd2);
        chk("PC advanced to 3", pc, 4'd3);

        // ─────────────────────────────────────────────────
        // Cycle 4:  ADD R3, R1, R2   → R3 = 3+2 = 5
        // ─────────────────────────────────────────────────
        @(posedge clk); #1;
        print_banner("T4: ADD  - R3 = R1 + R2 = 3 + 2 = 5");
        chk("R3 == 5",           r3, 4'd5);
        chk("R1 unchanged == 3", r1, 4'd3);
        chk("R2 unchanged == 2", r2, 4'd2);
        chk("PC advanced to 4",  pc, 4'd4);

        // ─────────────────────────────────────────────────
        // Cycle 5:  SUB R3, R1, R2   → R3 = 3-2 = 1
        // ─────────────────────────────────────────────────
        @(posedge clk); #1;
        print_banner("T5: SUB  - R3 = R1 - R2 = 3 - 2 = 1");
        chk("R3 == 1",           r3, 4'd1);
        chk("R1 unchanged == 3", r1, 4'd3);
        chk("R2 unchanged == 2", r2, 4'd2);
        chk("PC advanced to 5",  pc, 4'd5);

        // ─────────────────────────────────────────────────
        // Cycle 6:  AND R3, R1, R2   → R3 = 0011 & 0010 = 0010 = 2
        // ─────────────────────────────────────────────────
        @(posedge clk); #1;
        print_banner("T6: AND  - R3 = R1 & R2 = 3 & 2 = 2  (0011 & 0010)");
        chk("R3 == 2  (0010)",   r3, 4'd2);
        chk("R1 unchanged == 3", r1, 4'd3);
        chk("R2 unchanged == 2", r2, 4'd2);
        chk("PC advanced to 6",  pc, 4'd6);

        // ─────────────────────────────────────────────────
        // Cycle 7:  OR  R3, R1, R2   → R3 = 0011 | 0010 = 0011 = 3
        // ─────────────────────────────────────────────────
        @(posedge clk); #1;
        print_banner("T7: OR   - R3 = R1 | R2 = 3 | 2 = 3  (0011 | 0010)");
        chk("R3 == 3  (0011)",   r3, 4'd3);
        chk("R1 unchanged == 3", r1, 4'd3);
        chk("R2 unchanged == 2", r2, 4'd2);
        chk("PC advanced to 7",  pc, 4'd7);

        // ─────────────────────────────────────────────────
        // Cycle 8:  BEQ R1, R2, #1   → 3 ≠ 2, NOT taken; PC → 8
        // ─────────────────────────────────────────────────
        @(posedge clk); #1;
        print_banner("T8: BEQ not taken  - R1(3) != R2(2), PC must go to 8");
        chk("PC == 8  (sequential, branch NOT taken)", pc, 4'd8);
        chk("R3 unchanged == 3  (no side-effect)",     r3, 4'd3);

        // ─────────────────────────────────────────────────
        // Cycle 9:  ADDI R2, R0, #3  → R2 = 3  (make R1==R2 for next BEQ)
        // ─────────────────────────────────────────────────
        @(posedge clk); #1;
        print_banner("T9a: Setup for BEQ-taken  - ADDI R2,R0,#3  R2 = 3");
        chk("R2 == 3",           r2, 4'd3);
        chk("PC advanced to 9",  pc, 4'd9);

        // ─────────────────────────────────────────────────
        // Cycle 10: BEQ R1, R2, #1   → 3 == 3, TAKEN; PC → 11
        //           addr10 (ADDI R3,R0,#7) is SKIPPED
        // ─────────────────────────────────────────────────
        @(posedge clk); #1;
        print_banner("T9b: BEQ taken + skip proof  - R1(3)==R2(3), PC must jump to 11");
        chk("PC == 11  (branch TAKEN, jumped over addr10)", pc, 4'd11);
        chk("R3 == 3   (addr10 skipped, R3 not set to 7)",  r3, 4'd3);

        // ─────────────────────────────────────────────────
        // Cycle 11: ADDI R1, R0, #15 → R1 = 15
        // Cycle 12: ADDI R2, R0, #1  → R2 = 1
        // ─────────────────────────────────────────────────
        @(posedge clk); #1;
        print_banner("T10a: Overflow setup - ADDI R1,R0,#15  R1 = 15");
        chk("R1 == 15  (0xF)",  r1, 4'd15);
        chk("PC advanced to 12", pc, 4'd12);

        @(posedge clk); #1;
        print_banner("T10b: Overflow setup - ADDI R2,R0,#1   R2 = 1");
        chk("R2 == 1",           r2, 4'd1);
        chk("PC advanced to 13", pc, 4'd13);

        // ─────────────────────────────────────────────────
        // Cycle 13: ADD R3, R1, R2   → 15+1 = 16 = 0x10
        //           4-bit result = 0, overflow = 1
        // ─────────────────────────────────────────────────
        @(posedge clk); #1;
        print_banner("T10c: Overflow  - ADD R3,R1,R2  (15+1=16 → 4-bit wraps to 0, ovf=1)");
        chk("R3 == 0   (4-bit result of 15+1 wraps)",  r3, 4'd0);
        chk("overflow == 1",  {3'b000, overflow}, 4'd1);
        chk("PC advanced to 14", pc, 4'd14);

        // ─────────────────────────────────────────────────
        // Cycle 14: HALT
        // ─────────────────────────────────────────────────
        @(posedge clk); #1;
        print_banner("T11: HALT  - halt flag asserted, PC freezes at 14");
        chk("halt == 1", {3'b000, halt}, 4'd1);
        chk("PC frozen at 14", pc, 4'd14);

        // Wait 3 more cycles to confirm PC truly stays frozen
        @(posedge clk); @(posedge clk); @(posedge clk); #1;
        chk("PC still 14 after 3 extra cycles", pc, 4'd14);

        // ─────────────────────────────────────────────────
        // Final summary
        // ─────────────────────────────────────────────────
        $display("");
        $display("╔═════════════════════════════════════════════════════════════╗");
        $display("║                    FINAL REGISTER STATE                    ║");
        $display("╠═════════════════════════════════════════════════════════════╣");
        $display("║  R0 = %-2d (hardwired zero)                                 ║", r0);
        $display("║  R1 = %-2d                                                  ║", r1);
        $display("║  R2 = %-2d                                                  ║", r2);
        $display("║  R3 = %-2d (15+1 overflow wrap)                             ║", r3);
        $display("║  PC = %-2d  halt = %0b  overflow = %0b                         ║", pc, halt, overflow);
        $display("╠═════════════════════════════════════════════════════════════╣");
        $display("║  Tests PASSED : %-3d                                        ║", pass_count);
        $display("║  Tests FAILED : %-3d                                        ║", fail_count);
        if (fail_count == 0)
        $display("║  Result       : *** ALL TESTS PASSED ***                   ║");
        else
        $display("║  Result       : !!! %0d FAILURE(S) - CHECK ABOVE !!!        ║", fail_count);
        $display("╚═════════════════════════════════════════════════════════════╝");

        $finish;
    end

endmodule