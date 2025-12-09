// Testbench to test task5 synthesis

`timescale 1ps / 1ps

module tb_syn_task5();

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
    task5 DUT (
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

    //test
    initial begin
        // test1

        // load test cyphertext
        #10; // delay to avoid interfering with altsyncram initial block
        $readmemh("test3.memh",DUT.\ct|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem);

        // begin test
        err = 1'b0;
        KEY = 4'b1111;
        SW  = 10'b0000000000;
        $display("[%0t] Testing task4, test #1", $time);
        @(posedge clk);

        // hold reset for 5 cycles
        KEY[3] = 1'b0;
        $display("[%0t] Resetting", $time);
        repeat (5) @(posedge clk);
        KEY[3] = 1'b1;

        // wait until rdy asserted
        wait (LEDR[0] == 1'b1);
        @(posedge clk);
        $display("[%0t] Resetting done. Checking key.", $time);

        //checking if key is valid (expected key is 0'h000001)
        if (!(HEX5 == 7'b1000000 && // 0
              HEX4 == 7'b1000000 && // 0
              HEX3 == 7'b1000000 && // 0
              HEX2 == 7'b1000000 && // 0
              HEX1 == 7'b1000000 && // 0
              HEX0 == 7'b1111001    // 1
            )) begin
            err = 1'b1;
            $display("[%0t] Error: key is wrong.", $time);
            $display("Key is %0h %0h %0h %0h %0h %0h, expected %0h %0h %0h %0h %0h %0h",
                HEX5, HEX4, HEX3, HEX2, HEX1, HEX0, 7'b1000000, 7'b1000000, 7'b1000000, 7'b1000000, 7'b1000000, 7'b1111001);
        end else begin
            $display("[%0t] Test 1 passed", $time);
        end

        repeat (100) @(posedge clk);

        // test2

        // load test cyphertext
        $readmemh("test4.memh",DUT.\ct|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem);

        // begin test
        err = 1'b0;
        KEY = 4'b1111;
        SW  = 10'b0000000000;
        $display("\n[%0t] Testing task4, test #2", $time);
        @(posedge clk);

        // hold reset for 5 cycles
        KEY[3] = 1'b0;
        $display("[%0t] Resetting", $time);
        repeat (5) @(posedge clk);
        KEY[3] = 1'b1;

        // wait until rdy asserted
        wait (LEDR[0] == 1'b1);
        @(posedge clk);
        $display("[%0t] Resetting done. Checking key.", $time);

        //checking if key is valid (expected key is 0'h000007)
        if (!(HEX5 == 7'b1000000 && // 0
              HEX4 == 7'b1000000 && // 0
              HEX3 == 7'b1000000 && // 0
              HEX2 == 7'b1000000 && // 0
              HEX1 == 7'b1000000 && // 0
              HEX0 == 7'b1111000    // 7
            )) begin
            err = 1'b1;
            $display("[%0t] Error: key is wrong.", $time);
            $display("Key is %0h %0h %0h %0h %0h %0h, expected %0h %0h %0h %0h %0h %0h",
                HEX5, HEX4, HEX3, HEX2, HEX1, HEX0, 7'b1000000, 7'b1000000, 7'b1000000, 7'b1000000, 7'b1000000, 7'b1111000);
        end else begin
            $display("[%0t] Test 2 passed", $time);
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

endmodule: tb_syn_task5
