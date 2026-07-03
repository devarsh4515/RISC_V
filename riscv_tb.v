`timescale 1ns/1ps
module riscv_tb;
    reg clk;
    reg reset;

    // Instantiate DUT
    riscv DUT(
        .clk(clk),
        .reset(reset)
    );

    // Clock generation: 10ns period
    initial clk = 0;
    always #5 clk = ~clk;

    // Stimulus
    initial begin
        reset = 1;
        #12;
        reset = 0;

        // 8 instructions, 1 per clock cycle (10ns) starting ~t=15ns
        // -> program finishes executing by ~t=85ns.
        // Run for 70ns after reset drops so sim ends at t=82ns,
        // right after the last real instruction (NOP) retires,
        // and BEFORE the PC starts fetching filler NOPs beyond it.
        #70;

        $display("\n==================== FINAL REGISTER VALUES ====================");
        $display("x1 = %0d (expected 10)", DUT.RF.registers[1]);
        $display("x2 = %0d (expected 20)", DUT.RF.registers[2]);
        $display("x3 = %0d (expected 30, x1+x2)", DUT.RF.registers[3]);
        $display("x4 = %0d (expected 10, x2-x1)", DUT.RF.registers[4]);
        $display("x5 = %0d (expected 0,  x1&x2)", DUT.RF.registers[5]);
        $display("x6 = %0d (expected 30, x1|x2)", DUT.RF.registers[6]);
        $display("x7 = %0d (expected 30, x1^x2)", DUT.RF.registers[7]);
        $display("=================================================================\n");
        $finish;
    end

    // Cycle-by-cycle trace
    initial begin
        $monitor("t=%0t | pc=%0d instr=%h | x1=%0d x2=%0d x3=%0d x4=%0d x5=%0d x6=%0d x7=%0d",
                  $time, DUT.pc, DUT.instruction,
                  DUT.RF.registers[1], DUT.RF.registers[2], DUT.RF.registers[3],
                  DUT.RF.registers[4], DUT.RF.registers[5], DUT.RF.registers[6],
                  DUT.RF.registers[7]);
    end

    // Waveform dump (optional)
    initial begin
        $dumpfile("riscv_tb.vcd");
        $dumpvars(0, riscv_tb);
    end
endmodule