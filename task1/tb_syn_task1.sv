// Testbench to test task1 synthesis

`timescale 1ps / 1ps

module tb_syn_task1();

    // error signal
    logic err;

    // DUT signals
    logic       clk;
    logic [3:0] KEY;
    logic [9:0] SW;
    logic [6:0] HEX0;
    logic [6:0] HEX1;
    logic [6:0] HEX2;
    logic [6:0] HEX3;
    logic [6:0] HEX4;
    logic [6:0] HEX5;
    logic [9:0] LEDR;

    // instantiate DUT
    task1 DUT (
        .CLOCK_50 (clk),
        .KEY      (KEY),
        .SW       (SW),
        .HEX0     (HEX0),
        .HEX1     (HEX1),
        .HEX2     (HEX2),
        .HEX3     (HEX3),
        .HEX4     (HEX4),
        .HEX5     (HEX5),
        .LEDR     (LEDR)
        );

    // clock
    initial begin
        clk = 1'b0;
        forever #10 clk = !clk;
    end

    // test
    initial begin
        // begin test
        err = 1'b0;
        KEY = 4'b1111;
        SW  = 10'b0000000000;
        $display("[%0t] Testing task1", $time);
        @(posedge clk);

        // hold reset for 5 cycles
        KEY[3] = 1'b0;
        $display("[%0t] Resetting", $time);
        repeat (5) @(posedge clk);
        KEY[3] = 1'b1;

        // wait until rdy asserted
        wait (LEDR[0] == 1'b1);
        $display("[%0t] Resetting done. Checking memory contents.", $time);

        // check memory contents
        for (int i = 0; i < 256; i++) begin
            if (DUT.\s|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[i] != i) begin
                err = 1'b1;
                $display("[%0t] Error: Memory content incorrect. addr = %0d, data = %0d, expected = %0d",
                    $time, i, DUT.\s|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[i], i);
                $stop;
            end
        end

        // tests complete
        if (err != 1'b0) begin
            $display("\n[%0t] Test complete. There were failing tests.", $time);
            $stop;
        end else begin
            $display("\n[%0t] Test complete. All tests passed.", $time);
            $stop;
        end
    end

endmodule: tb_syn_task1
